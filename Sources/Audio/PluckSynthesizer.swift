import Accelerate
import AVFoundation
import Foundation
import os

/// Zero-asset plucked guitar reference tone & subtle crystalline in-tune chime synthesizer.
///
/// Runs inside a single `AVAudioSourceNode` with pre-allocated Karplus-Strong delay memory
/// (ZERO heap allocations on the real-time audio render thread).
final class PluckSynthesizer: @unchecked Sendable {
    private struct SynthCommand: Sendable {
        var generation: UInt64 = 0
        var frequency: Double = 440.0
        var isChime: Bool = false
    }

    private let maxDelayLength = 4096
    private let sampleRate: Double
    private let commandLock = OSAllocatedUnfairLock(initialState: SynthCommand())

    // Audio-thread-only DSP state (pre-allocated once, mutated exclusively inside render callback)
    private let delayLine: UnsafeMutableBufferPointer<Float>
    private var lastHandledGeneration: UInt64 = 0

    // Karplus-Strong pluck state
    private var pluckActive = false
    private var delayLength: Int = 256
    private var delayIndex: Int = 0
    private var previousSample: Float = 0
    private var pluckDecay: Float = 0.996
    private var pluckEnergy: Float = 0
    private var pluckSamplesRemaining: Int = 0
    private var bodyPhase: Double = 0
    private var bodyPhaseInc: Double = 0
    private var bodyEnv: Float = 0
    private var rngState: UInt64 = 0x5EED_CAFE_1234_5678

    // Crystalline in-tune chime state (lightweight dual-partial sine ping, zero asset files)
    private var chimeActive = false
    private var chimePhase1: Double = 0
    private var chimePhase2: Double = 0
    private var chimeInc1: Double = 0
    private var chimeInc2: Double = 0
    private var chimeEnv: Float = 0
    private var chimeDecayPerSample: Float = 0.9995

    init(sampleRate: Double = 48_000.0) {
        self.sampleRate = max(sampleRate, 16_000.0)
        self.delayLine = .allocate(capacity: maxDelayLength)
        self.delayLine.initialize(repeating: 0)
    }

    deinit {
        delayLine.deallocate()
    }

    /// Triggers a realistic damped plucked guitar string tone at `frequency` Hz.
    func triggerPluck(frequency: Double) {
        let clamped = min(max(frequency, 55.0), 1400.0)
        commandLock.withLock { cmd in
            cmd.generation &+= 1
            cmd.frequency = clamped
            cmd.isChime = false
        }
    }

    /// Triggers a short, delicate crystalline harmonic ping when a string locks in tune.
    func triggerInTuneChime(frequency: Double) {
        let clamped = min(max(frequency, 80.0), 1200.0)
        commandLock.withLock { cmd in
            cmd.generation &+= 1
            cmd.frequency = clamped
            cmd.isChime = true
        }
    }

    /// Creates an `AVAudioSourceNode` wired directly to this pre-allocated synthesizer.
    func makeSourceNode(format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            self.render(frameCount: Int(frameCount), audioBufferList: audioBufferList)
            return noErr
        }
    }

    // MARK: - Real-Time Audio Render (Zero Allocations)

    private func render(frameCount: Int, audioBufferList: UnsafeMutablePointer<AudioBufferList>) {
        let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
        guard frameCount > 0, !abl.isEmpty else { return }

        // Non-blocking lock check on real-time audio render thread
        if let pending = commandLock.withLockIfAvailable({ $0 }),
           pending.generation != lastHandledGeneration {
            lastHandledGeneration = pending.generation
            if pending.isChime {
                startChime(frequency: pending.frequency)
            } else {
                startPluck(frequency: pending.frequency)
            }
        }

        // Fast idle exit: zero buffers with vDSP when silent
        if !pluckActive && !chimeActive {
            for buffer in abl {
                if let ptr = buffer.mData?.assumingMemoryBound(to: Float.self) {
                    vDSP_vclr(ptr, 1, vDSP_Length(frameCount))
                }
            }
            return
        }

        guard let delayBase = delayLine.baseAddress,
              let firstChannel = abl[0].mData?.assumingMemoryBound(to: Float.self) else {
            return
        }

        let twoPi = Double.pi * 2.0

        for i in 0..<frameCount {
            var sample: Float = 0

            if pluckActive {
                let current = delayBase[delayIndex]
                // Classic Karplus-Strong two-point low-pass damping filter
                let filtered = 0.5 * (current + previousSample) * pluckDecay
                previousSample = current
                delayBase[delayIndex] = filtered
                delayIndex += 1
                if delayIndex >= delayLength {
                    delayIndex = 0
                }

                // Subtle fundamental body reinforcement during initial transient
                let body = Float(sin(bodyPhase)) * bodyEnv * 0.22
                bodyPhase += bodyPhaseInc
                if bodyPhase >= twoPi { bodyPhase -= twoPi }
                bodyEnv *= 0.99975

                // Smooth tail ramp over final 80 ms so pluck terminates cleanly before mic unsuppresses
                let tailFadeSamples = Int(sampleRate * 0.08)
                let tailGain: Float = pluckSamplesRemaining < tailFadeSamples
                    ? max(0.0, Float(pluckSamplesRemaining) / Float(max(1, tailFadeSamples)))
                    : 1.0

                sample += (current * 0.62 + body) * tailGain
                pluckEnergy = pluckEnergy * 0.999 + abs(current) * 0.001
                pluckSamplesRemaining -= 1
                if pluckSamplesRemaining <= 0 || pluckEnergy < 1e-5 {
                    pluckActive = false
                }
            }

            if chimeActive {
                let c1 = Float(sin(chimePhase1))
                let c2 = Float(sin(chimePhase2)) * 0.35
                chimePhase1 += chimeInc1
                chimePhase2 += chimeInc2
                if chimePhase1 >= twoPi { chimePhase1 -= twoPi }
                if chimePhase2 >= twoPi { chimePhase2 -= twoPi }

                sample += (c1 + c2) * chimeEnv * 0.16
                chimeEnv *= chimeDecayPerSample
                if chimeEnv < 1e-4 {
                    chimeActive = false
                }
            }

            // Soft clip protection
            if sample > 0.92 { sample = 0.92 }
            else if sample < -0.92 { sample = -0.92 }

            firstChannel[i] = sample
        }

        // Mirror mono synthesis across stereo/multi-channel output buffers
        if abl.count > 1 {
            let byteCount = frameCount * MemoryLayout<Float>.stride
            for ch in 1..<abl.count {
                if let dst = abl[ch].mData {
                    memcpy(dst, firstChannel, byteCount)
                }
            }
        }
    }

    private func startPluck(frequency: Double) {
        // Compensate for the 0.5-sample phase delay of the 2-point KS averaging filter
        let exactPeriod = max(16.0, (sampleRate / frequency) - 0.5)
        let length = min(maxDelayLength - 1, max(16, Int(exactPeriod.rounded())))

        guard let delayBase = delayLine.baseAddress else { return }

        // Seed delay line with 65% mellow filtered noise + 35% fundamental sine cycle
        // to produce a warm acoustic guitar pluck with instant pitch clarity
        var prevNoise: Float = 0
        let twoPi = Double.pi * 2.0
        for i in 0..<length {
            let white = nextUniformNoise()
            let warmNoise = 0.55 * white + 0.45 * prevNoise
            prevNoise = warmNoise
            let sine = Float(sin(twoPi * Double(i) / Double(length)))
            delayBase[i] = (0.65 * warmNoise + 0.35 * sine) * 0.85
        }

        // Remove DC offset from the initial excitation burst
        var mean: Float = 0
        vDSP_meanv(delayBase, 1, &mean, vDSP_Length(length))
        var negMean = -mean
        vDSP_vsadd(delayBase, 1, &negMean, delayBase, 1, vDSP_Length(length))

        delayLength = length
        delayIndex = 0
        previousSample = delayBase[length - 1]
        // Frequency-calibrated decay finishing crisply inside 1.55s (aligned with mic feedback guard)
        let targetDecaySeconds = frequency < 180.0 ? 1.38 : 1.15
        let cycles = max(1.0, frequency * targetDecaySeconds)
        pluckDecay = min(0.9982, max(0.985, Float(pow(0.003, 1.0 / cycles))))
        pluckEnergy = 0.5
        pluckSamplesRemaining = Int(sampleRate * 1.55)

        bodyPhase = 0
        bodyPhaseInc = twoPi * frequency / sampleRate
        bodyEnv = 0.55
        pluckActive = true
    }

    private func startChime(frequency: Double) {
        // Octave-lifted crystalline ping (kept pleasant in ~660..1600 Hz band)
        var baseFreq = frequency
        while baseFreq < 520.0 {
            baseFreq *= 2.0
        }
        while baseFreq > 1320.0 {
            baseFreq *= 0.5
        }
        let twoPi = Double.pi * 2.0
        chimePhase1 = 0
        chimePhase2 = 0
        chimeInc1 = twoPi * baseFreq / sampleRate
        chimeInc2 = twoPi * (baseFreq * 1.5) / sampleRate // Perfect fifth harmonic shimmer
        chimeEnv = 1.0
        chimeDecayPerSample = Float(exp(-1.0 / (sampleRate * 0.085)))
        chimeActive = true
    }

    @inline(__always)
    private func nextUniformNoise() -> Float {
        // Xorshift64* PRNG (deterministic, allocation-free, real-time safe)
        var x = rngState
        x ^= x >> 12
        x ^= x << 25
        x ^= x >> 27
        rngState = x
        let mixed = x &* 2685821657736338717
        let normalized = Float(mixed >> 40) / Float(1 << 24)
        return normalized * 2.0 - 1.0
    }
}
