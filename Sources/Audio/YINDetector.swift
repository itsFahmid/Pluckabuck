import Accelerate
import Foundation

/// Output produced by `YINDetector` without heap allocation.
struct YINDetectionResult: Sendable {
    /// Detected fundamental frequency in Hz, or `nil` when silent / below confidence threshold.
    let frequency: Double?
    /// RMS amplitude of the raw incoming frame (linear 0.0...1.0+).
    let rms: Float
    /// Periodicity confidence in 0.0...1.0 (`1.0 - cmnd[bestLag]`).
    let confidence: Double
    /// True when YIN ran a fresh pitch evaluation on this call; false when throttled or gated.
    let didEvaluatePitch: Bool

    static func silence(rms: Float) -> YINDetectionResult {
        YINDetectionResult(frequency: nil, rms: rms, confidence: 0.0, didEvaluatePitch: false)
    }

    static func throttled(rms: Float) -> YINDetectionResult {
        YINDetectionResult(frequency: nil, rms: rms, confidence: 0.0, didEvaluatePitch: false)
    }
}

/// Zero-allocation, 4x-downsampled `Accelerate` (`vDSP`) YIN fundamental frequency detector.
///
/// Design discipline:
/// - All buffers are pre-allocated once in `init` and released in `deinit`.
/// - Strictly ZERO heap allocations, Swift Array slicing, or Objective-C bridging occur in `process(samples:count:)`.
/// - Early-exit RMS noise gate skips YIN computation completely during silence.
/// - 2nd-order Butterworth low-pass (~2.5 kHz) + 4x decimation reduces lag search cost by 16x.
/// - Bounded lag search (55 Hz A1 .. 1100 Hz C#6) with parabolic sub-sample interpolation
///   and 2nd/3rd-harmonic octave-error guard for acoustic/classical guitar strings.
/// Thread-safety note: owned and mutated exclusively by the serial audio input tap callback
/// (or sequentially in unit tests). Marked `@unchecked Sendable` for Swift 5.9+ strict concurrency.
final class YINDetector: @unchecked Sendable {
    static let decimationFactor = 4
    static let ringCapacity = 1024 // Power of 2 for bitmask wrap
    static let minGuitarHz: Double = 55.0
    static let maxGuitarHz: Double = 1100.0

    let inputSampleRate: Double
    let decimatedSampleRate: Double
    let noiseGateRMS: Float

    private let minLag: Int
    private let maxLag: Int
    private let integrationWindow: Int
    private let analysisHopSamples: Int
    private let primaryThreshold: Float = 0.12
    private let fallbackThreshold: Float = 0.22
    private let minConfidence: Double = 0.78

    // 2nd-order Butterworth low-pass biquad coefficients & Direct Form II Transposed state
    private let b0: Float
    private let b1: Float
    private let b2: Float
    private let a1: Float
    private let a2: Float
    private var z1: Float = 0
    private var z2: Float = 0

    // Decimation & ring-buffer state
    private var decimationPhase: Int = 0
    private var ringWriteIndex: Int = 0
    private var decimatedSamplesFilled: Int = 0
    private var samplesSinceLastAnalysis: Int = 0
    private var consecutiveSilentBlocks: Int = 0

    // Pre-allocated contiguous scratch buffers (ZERO per-frame heap allocations)
    private let ringBuffer: UnsafeMutableBufferPointer<Float>
    private let analysisWindow: UnsafeMutableBufferPointer<Float>
    private let squaredBuffer: UnsafeMutableBufferPointer<Float>
    private let prefixEnergy: UnsafeMutableBufferPointer<Float>
    private let autocorrBuffer: UnsafeMutableBufferPointer<Float>
    private let diffBuffer: UnsafeMutableBufferPointer<Float>
    private let cmndBuffer: UnsafeMutableBufferPointer<Float>

    init(sampleRate: Double = 48_000.0, noiseGateRMS: Float = 0.0045) {
        let clampedRate = max(sampleRate, 16_000.0)
        self.inputSampleRate = clampedRate
        self.decimatedSampleRate = clampedRate / Double(Self.decimationFactor)
        self.noiseGateRMS = noiseGateRMS

        // Slight margin outside 55..1100 Hz so boundary notes interpolate cleanly without clamping
        let computedMinLag = max(6, Int(floor(decimatedSampleRate / 1160.0)))
        let computedMaxLag = min(Self.ringCapacity / 2 - 4, Int(ceil(decimatedSampleRate / 52.0)) + 2)
        self.minLag = computedMinLag
        self.maxLag = max(computedMinLag + 4, computedMaxLag)
        self.integrationWindow = min(512, Self.ringCapacity - self.maxLag - 4)

        // Throttle YIN execution to ~19 Hz (~52 ms cadence)
        self.analysisHopSamples = max(512, Int((clampedRate * 0.052).rounded()))

        // 2nd-order Butterworth LPF at ~2.5 kHz (safely below decimated Nyquist)
        let cutoffHz = min(2500.0, decimatedSampleRate * 0.42)
        let k = tan(Double.pi * cutoffHz / clampedRate)
        let k2 = k * k
        let sqrt2K = 1.4142135623730951 * k
        let norm = 1.0 / (1.0 + sqrt2K + k2)
        self.b0 = Float(k2 * norm)
        self.b1 = Float(2.0 * k2 * norm)
        self.b2 = Float(k2 * norm)
        self.a1 = Float(2.0 * (k2 - 1.0) * norm)
        self.a2 = Float((1.0 - sqrt2K + k2) * norm)

        // Pre-allocate all buffers once
        self.ringBuffer = .allocate(capacity: Self.ringCapacity)
        self.analysisWindow = .allocate(capacity: Self.ringCapacity)
        self.squaredBuffer = .allocate(capacity: Self.ringCapacity)
        self.prefixEnergy = .allocate(capacity: Self.ringCapacity + 1)
        let lagCap = self.maxLag + 4
        self.autocorrBuffer = .allocate(capacity: lagCap)
        self.diffBuffer = .allocate(capacity: lagCap)
        self.cmndBuffer = .allocate(capacity: lagCap)

        ringBuffer.initialize(repeating: 0)
        analysisWindow.initialize(repeating: 0)
        squaredBuffer.initialize(repeating: 0)
        prefixEnergy.initialize(repeating: 0)
        autocorrBuffer.initialize(repeating: 0)
        diffBuffer.initialize(repeating: 0)
        cmndBuffer.initialize(repeating: 0)
    }

    deinit {
        ringBuffer.deallocate()
        analysisWindow.deallocate()
        squaredBuffer.deallocate()
        prefixEnergy.deallocate()
        autocorrBuffer.deallocate()
        diffBuffer.deallocate()
        cmndBuffer.deallocate()
    }

    func reset() {
        z1 = 0
        z2 = 0
        decimationPhase = 0
        ringWriteIndex = 0
        decimatedSamplesFilled = 0
        samplesSinceLastAnalysis = 0
        consecutiveSilentBlocks = 0
        vDSP_vclr(ringBuffer.baseAddress!, 1, vDSP_Length(Self.ringCapacity))
    }

    /// Real-time audio callback entry point. Zero allocations.
    /// Returns a pitch estimate at ~19 Hz when signal exceeds the noise gate, or early-exits on silence.
    func process(samples: UnsafePointer<Float>, count: Int) -> YINDetectionResult {
        guard count > 0 else { return .silence(rms: 0) }

        // 1. Compute RMS first via Accelerate for early-exit noise gating
        var rms: Float = 0
        vDSP_rmsqv(samples, 1, &rms, vDSP_Length(count))

        if rms < noiseGateRMS {
            consecutiveSilentBlocks += 1
            // Allow 3 trailing quiet blocks into the filter/ring buffer so decay tracks smoothly,
            // then bypass filtering and YIN entirely to keep idle CPU near 0%.
            if consecutiveSilentBlocks <= 3 {
                pushFilteredDecimated(samples: samples, count: count)
            } else {
                samplesSinceLastAnalysis = analysisHopSamples
            }
            return .silence(rms: rms)
        }

        consecutiveSilentBlocks = 0

        // 2. Anti-alias Butterworth LPF + 4x decimation into 1024-sample ring buffer
        pushFilteredDecimated(samples: samples, count: count)

        samplesSinceLastAnalysis += count
        let requiredSamples = integrationWindow + maxLag + 2
        guard decimatedSamplesFilled >= requiredSamples else {
            return .throttled(rms: rms)
        }
        guard samplesSinceLastAnalysis >= analysisHopSamples else {
            return .throttled(rms: rms)
        }

        samplesSinceLastAnalysis = 0
        return evaluateYIN(rms: rms)
    }

    /// Feeds samples into the decimator and immediately evaluates YIN without hop throttling.
    /// Useful for deterministic unit tests and one-shot offline buffer analysis.
    func processAndAnalyzeImmediately(samples: UnsafePointer<Float>, count: Int) -> YINDetectionResult {
        guard count > 0 else { return .silence(rms: 0) }
        var rms: Float = 0
        vDSP_rmsqv(samples, 1, &rms, vDSP_Length(count))
        pushFilteredDecimated(samples: samples, count: count)
        guard rms >= noiseGateRMS else { return .silence(rms: rms) }
        let requiredSamples = integrationWindow + maxLag + 2
        guard decimatedSamplesFilled >= requiredSamples else { return .throttled(rms: rms) }
        return evaluateYIN(rms: rms)
    }

    // MARK: - Private DSP Stages

    @inline(__always)
    private func pushFilteredDecimated(samples: UnsafePointer<Float>, count: Int) {
        let mask = Self.ringCapacity - 1
        guard let ringBase = ringBuffer.baseAddress else { return }

        var localZ1 = z1
        var localZ2 = z2
        var phase = decimationPhase
        var writeIdx = ringWriteIndex
        var filled = decimatedSamplesFilled

        let lb0 = b0
        let lb1 = b1
        let lb2 = b2
        let la1 = a1
        let la2 = a2

        for i in 0..<count {
            let x = samples[i]
            let y = lb0 * x + localZ1
            localZ1 = lb1 * x - la1 * y + localZ2
            localZ2 = lb2 * x - la2 * y

            if phase == 0 {
                ringBase[writeIdx] = y
                writeIdx = (writeIdx + 1) & mask
                if filled < Self.ringCapacity {
                    filled += 1
                }
            }
            phase = (phase + 1) & 3 // Decimation factor 4
        }

        z1 = localZ1
        z2 = localZ2
        decimationPhase = phase
        ringWriteIndex = writeIdx
        decimatedSamplesFilled = filled
    }

    private func evaluateYIN(rms: Float) -> YINDetectionResult {
        let W = integrationWindow
        let needed = W + maxLag + 1
        let mask = Self.ringCapacity - 1

        guard let ringBase = ringBuffer.baseAddress,
              let winBase = analysisWindow.baseAddress,
              let sqBase = squaredBuffer.baseAddress,
              let prefBase = prefixEnergy.baseAddress,
              let autoBase = autocorrBuffer.baseAddress,
              let diffBase = diffBuffer.baseAddress,
              let cmndBase = cmndBuffer.baseAddress else {
            return .silence(rms: rms)
        }

        // 1. Copy newest `needed` samples from circular ring buffer into contiguous `analysisWindow`
        let startIdx = (ringWriteIndex - needed) & mask
        let firstPart = min(needed, Self.ringCapacity - startIdx)
        memcpy(winBase, ringBase.advanced(by: startIdx), firstPart * MemoryLayout<Float>.stride)
        let secondPart = needed - firstPart
        if secondPart > 0 {
            memcpy(winBase.advanced(by: firstPart), ringBase, secondPart * MemoryLayout<Float>.stride)
        }

        // 2. Remove DC offset so MEMS mic bias never distorts difference energy
        var mean: Float = 0
        vDSP_meanv(winBase, 1, &mean, vDSP_Length(needed))
        var negMean = -mean
        vDSP_vsadd(winBase, 1, &negMean, winBase, 1, vDSP_Length(needed))

        // 3. Squared energy prefix sum via Accelerate (`vDSP_vsq`)
        vDSP_vsq(winBase, 1, sqBase, 1, vDSP_Length(needed))
        prefBase[0] = 0
        var acc: Float = 0
        for i in 0..<needed {
            acc += sqBase[i]
            prefBase[i + 1] = acc
        }
        let energy0 = prefBase[W]
        guard energy0 > 1e-10 else {
            return YINDetectionResult(frequency: nil, rms: rms, confidence: 0, didEvaluatePitch: true)
        }

        // 4. Autocorrelation across all lags 0...maxLag in ONE SIMD-accelerated vDSP_conv call:
        //    autoBase[tau] = sum_{j=0}^{W-1} winBase[tau + j] * winBase[j]
        vDSP_conv(
            winBase, 1,
            winBase, 1,
            autoBase, 1,
            vDSP_Length(maxLag + 1),
            vDSP_Length(W)
        )

        // 5. Difference function d(tau) and Cumulative Mean Normalized Difference (CMND)
        diffBase[0] = 0
        cmndBase[0] = 1.0
        var runningSum: Float = 0
        for tau in 1...maxLag {
            let energyTau = prefBase[tau + W] - prefBase[tau]
            let rawDiff = energy0 + energyTau - 2.0 * autoBase[tau]
            let clampedDiff = rawDiff > 0 ? rawDiff : 0
            diffBase[tau] = clampedDiff
            runningSum += clampedDiff
            cmndBase[tau] = runningSum > 1e-12 ? (clampedDiff * Float(tau) / runningSum) : 1.0
        }

        // 6. Bounded trough search [minLag ... searchMaxLag] with lowest-lag priority
        let searchMaxLag = maxLag - 1
        var bestTau = -1

        var tau = minLag
        while tau <= searchMaxLag {
            if cmndBase[tau] < primaryThreshold {
                while tau + 1 <= searchMaxLag && cmndBase[tau + 1] < cmndBase[tau] {
                    tau += 1
                }
                bestTau = tau
                break
            }
            tau += 1
        }

        if bestTau == -1 {
            var minVal: Float = fallbackThreshold
            for candidate in minLag...searchMaxLag {
                let v = cmndBase[candidate]
                if v < minVal {
                    minVal = v
                    bestTau = candidate
                }
            }
        }

        guard bestTau >= minLag, bestTau <= searchMaxLag else {
            return YINDetectionResult(frequency: nil, rms: rms, confidence: 0, didEvaluatePitch: true)
        }

        // 7. Octave-Error Guard:
        //    Acoustic guitar low strings frequently exhibit a 2nd or 3rd harmonic stronger than the fundamental.
        //    Check the *interpolated* trough depth at `bestTau` so lag-quantization on pure high pitches
        //    (e.g. C6 @ 48 kHz or A5 @ 44.1 kHz) never triggers a false subharmonic drop.
        bestTau = applyOctaveErrorGuard(initialTau: bestTau, searchMaxLag: searchMaxLag, cmndBase: cmndBase)

        let bestCMND = Double(cmndBase[bestTau])
        let confidence = max(0.0, min(1.0, 1.0 - bestCMND))
        guard confidence >= minConfidence else {
            return YINDetectionResult(frequency: nil, rms: rms, confidence: confidence, didEvaluatePitch: true)
        }

        // 8. Parabolic interpolation on raw `diffBase` (per de Cheveigne & Kawahara 2002 Sec. II.E)
        //    rather than `cmndBase` so cumulative normalization never introduces sharp bias at high pitches.
        var interpTau = bestTau
        if interpTau > minLag && diffBase[interpTau - 1] < diffBase[interpTau] {
            interpTau -= 1
        } else if interpTau < searchMaxLag && diffBase[interpTau + 1] < diffBase[interpTau] {
            interpTau += 1
        }

        let refinedTau = parabolicInterpolate(tau: interpTau, values: diffBase, maxIndex: maxLag)
        guard refinedTau > 0 else {
            return YINDetectionResult(frequency: nil, rms: rms, confidence: 0, didEvaluatePitch: true)
        }

        let frequency = decimatedSampleRate / refinedTau
        guard frequency >= Self.minGuitarHz && frequency <= Self.maxGuitarHz else {
            return YINDetectionResult(frequency: nil, rms: rms, confidence: confidence, didEvaluatePitch: true)
        }

        return YINDetectionResult(
            frequency: frequency,
            rms: rms,
            confidence: confidence,
            didEvaluatePitch: true
        )
    }

    @inline(__always)
    private func applyOctaveErrorGuard(
        initialTau: Int,
        searchMaxLag: Int,
        cmndBase: UnsafeMutablePointer<Float>
    ) -> Int {
        var currentTau = initialTau
        let estimatedCurrentMin = interpolatedMinimumValue(tau: currentTau, values: cmndBase, maxIndex: maxLag)

        // Already a crisp near-zero periodic lock (even accounting for fractional lag quantization)
        // -> do not risk subharmonic doubling on pure high notes like A5/C6.
        guard estimatedCurrentMin > 0.024 else { return currentTau }

        for multiplier in 2...3 {
            let targetCenter = initialTau * multiplier
            guard targetCenter + 1 <= searchMaxLag else { continue }
            let lo = max(minLag, targetCenter - 3)
            let hi = min(searchMaxLag, targetCenter + 3)

            var localBest = lo
            var localMin = cmndBase[lo]
            if lo < hi {
                for candidate in (lo + 1)...hi {
                    let v = cmndBase[candidate]
                    if v < localMin {
                        localMin = v
                        localBest = candidate
                    }
                }
            }

            let estimatedLocalMin = interpolatedMinimumValue(tau: localBest, values: cmndBase, maxIndex: maxLag)
            if estimatedLocalMin < estimatedCurrentMin * 0.42 {
                currentTau = localBest
            }
        }

        return currentTau
    }

    @inline(__always)
    private func interpolatedMinimumValue(
        tau: Int,
        values: UnsafeMutablePointer<Float>,
        maxIndex: Int
    ) -> Double {
        guard tau > 0, tau < maxIndex else { return Double(values[tau]) }
        let s0 = Double(values[tau - 1])
        let s1 = Double(values[tau])
        let s2 = Double(values[tau + 1])
        let denom = 2.0 * (s0 - 2.0 * s1 + s2)
        guard denom > 1e-12 else { return s1 }
        let diff = s0 - s2
        let vertex = s1 - (diff * diff) / (4.0 * denom)
        return max(0.0, min(s1, vertex))
    }

    @inline(__always)
    private func parabolicInterpolate(
        tau: Int,
        values: UnsafeMutablePointer<Float>,
        maxIndex: Int
    ) -> Double {
        guard tau > 0, tau < maxIndex else { return Double(tau) }
        let s0 = Double(values[tau - 1])
        let s1 = Double(values[tau])
        let s2 = Double(values[tau + 1])
        let denominator = 2.0 * (s0 - 2.0 * s1 + s2)
        guard abs(denominator) > 1e-12 else { return Double(tau) }
        let shift = max(-0.5, min(0.5, (s0 - s2) / denominator))
        return Double(tau) + shift
    }
}
