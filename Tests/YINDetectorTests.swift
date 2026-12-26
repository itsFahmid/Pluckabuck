import CoreGraphics
import Foundation
import XCTest
@testable import Pluckabuck

final class YINDetectorTests: XCTestCase {
    private let sampleRate: Double = 48_000.0
    private let maxAllowedErrorCents: Double = 1.5

    // MARK: - Helpers

    private func synthesizeWave(
        frequency: Double,
        harmonics: [(multiple: Double, amplitude: Double)],
        sampleRate: Double = 48_000.0,
        durationSeconds: Double = 0.25
    ) -> [Float] {
        let count = Int(sampleRate * durationSeconds)
        var samples = [Float](repeating: 0, count: count)
        let twoPi = Double.pi * 2.0
        var maxAmp = 0.0

        for i in 0..<count {
            let t = Double(i) / sampleRate
            var val = 0.0
            for h in harmonics {
                val += h.amplitude * sin(twoPi * frequency * h.multiple * t)
            }
            samples[i] = Float(val)
            let absVal = abs(val)
            if absVal > maxAmp { maxAmp = absVal }
        }

        if maxAmp > 0 {
            let gain = Float(0.6 / maxAmp)
            for i in 0..<count {
                samples[i] *= gain
            }
        }
        return samples
    }

    private func detectFrequency(
        samples: [Float],
        sampleRate: Double = 48_000.0
    ) -> YINDetectionResult {
        let detector = YINDetector(sampleRate: sampleRate)
        return samples.withUnsafeBufferPointer { ptr in
            guard let base = ptr.baseAddress else { return .silence(rms: 0) }
            return detector.processAndAnalyzeImmediately(samples: base, count: ptr.count)
        }
    }

    private func assertPitchAccuracy(
        detected: Double?,
        expected: Double,
        toleranceCents: Double = 1.5,
        label: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let detected else {
            XCTFail("\(label): expected \(expected) Hz, got nil", file: file, line: line)
            return
        }
        let errorCents = abs(NoteMath.centsOffset(detectedFrequency: detected, targetFrequency: expected))
        XCTAssertLessThanOrEqual(
            errorCents,
            toleranceCents,
            "\(label): detected \(String(format: "%.3f", detected)) Hz vs expected \(String(format: "%.3f", expected)) Hz (error \(String(format: "%.2f", errorCents))c > \(toleranceCents)c)",
            file: file,
            line: line
        )
    }

    // MARK: - Pure Sine Accuracy Across Guitar Spectrum

    func testPureSineAccuracyAcrossStandardGuitarStrings() {
        let targets: [(String, Double)] = [
            ("E2", 82.41),
            ("A2", 110.00),
            ("D3", 146.83),
            ("G3", 196.00),
            ("B3", 246.94),
            ("E4", 329.63)
        ]

        for (name, hz) in targets {
            let wave = synthesizeWave(frequency: hz, harmonics: [(1.0, 1.0)], sampleRate: sampleRate)
            let result = detectFrequency(samples: wave, sampleRate: sampleRate)
            assertPitchAccuracy(detected: result.frequency, expected: hz, toleranceCents: maxAllowedErrorCents, label: "Pure Sine \(name)")
            XCTAssertGreaterThan(result.confidence, 0.90, "\(name) confidence should exceed 0.90")
        }
    }

    func testPureSineAccuracyAt44100HzSampleRate() {
        let rate44k = 44_100.0
        let targets: [(String, Double)] = [
            ("E2 @44.1k", 82.41),
            ("A2 @44.1k", 110.00),
            ("G3 @44.1k", 196.00),
            ("E4 @44.1k", 329.63)
        ]

        for (name, hz) in targets {
            let wave = synthesizeWave(frequency: hz, harmonics: [(1.0, 1.0)], sampleRate: rate44k)
            let result = detectFrequency(samples: wave, sampleRate: rate44k)
            assertPitchAccuracy(detected: result.frequency, expected: hz, toleranceCents: maxAllowedErrorCents, label: name)
        }
    }

    func testGuitarRangeBoundaries() {
        let boundaries: [(String, Double)] = [
            ("A1 Low Bound", 55.00),
            ("Drop C (C2)", 65.41),
            ("High Fret A5", 880.00)
        ]

        for (name, hz) in boundaries {
            let wave = synthesizeWave(frequency: hz, harmonics: [(1.0, 1.0)], sampleRate: sampleRate)
            let result = detectFrequency(samples: wave, sampleRate: sampleRate)
            assertPitchAccuracy(detected: result.frequency, expected: hz, toleranceCents: maxAllowedErrorCents, label: name)
        }
    }

    // MARK: - Harmonic-Rich & Octave-Error Immunity Tests

    func testHarmonicRichWavesResistOctaveErrors() {
        let harmonicCases: [(String, Double, [(Double, Double)])] = [
            // Strong 2nd & 3rd harmonics typical of acoustic dreadnought low strings
            ("E2 Acoustic Strong 2nd+3rd", 82.41, [(1.0, 0.65), (2.0, 1.0), (3.0, 0.55)]),
            // Extreme 2nd-harmonic dominance (fundamental 4.5x weaker than 2nd harmonic)
            ("E2 Extreme 2nd Harmonic", 82.41, [(1.0, 0.22), (2.0, 1.0)]),
            ("A2 Acoustic Strong 2nd+3rd", 110.00, [(1.0, 0.55), (2.0, 1.0), (3.0, 0.70)]),
            ("G3 Harmonic Rich", 196.00, [(1.0, 0.80), (2.0, 1.0), (3.0, 0.50), (4.0, 0.25)]),
            ("E4 Harmonic Rich", 329.63, [(1.0, 0.85), (2.0, 0.90), (3.0, 0.45)])
        ]

        for (label, hz, harmonics) in harmonicCases {
            let wave = synthesizeWave(frequency: hz, harmonics: harmonics, sampleRate: sampleRate)
            let result = detectFrequency(samples: wave, sampleRate: sampleRate)
            assertPitchAccuracy(detected: result.frequency, expected: hz, toleranceCents: maxAllowedErrorCents, label: label)
        }
    }

    func testPureFundamentalsDoNotDropToSubharmonicOctave() {
        let targets: [(String, Double, Double)] = [
            ("E3 Pure @48k", 164.81, 48_000.0),
            ("A3 Pure @48k", 220.00, 48_000.0),
            ("E4 Pure @48k", 329.63, 48_000.0),
            ("A5 Pure @44.1k", 880.00, 44_100.0),
            ("C6 Pure @48k", 1046.50, 48_000.0)
        ]

        for (label, hz, rate) in targets {
            let wave = synthesizeWave(frequency: hz, harmonics: [(1.0, 1.0)], sampleRate: rate)
            let result = detectFrequency(samples: wave, sampleRate: rate)
            assertPitchAccuracy(detected: result.frequency, expected: hz, toleranceCents: maxAllowedErrorCents, label: label)
        }
    }

    // MARK: - Early-Exit Noise Gate & Throttled Streaming Cadence

    func testSilenceTriggersEarlyExitNoiseGate() {
        let detector = YINDetector(sampleRate: sampleRate)
        let silence = [Float](repeating: 0, count: 1024)
        let whisper = (0..<1024).map { Float(sin(Double($0) * 0.1)) * 0.0004 }

        silence.withUnsafeBufferPointer { ptr in
            let r = detector.process(samples: ptr.baseAddress!, count: ptr.count)
            XCTAssertNil(r.frequency)
            XCTAssertFalse(r.didEvaluatePitch)
        }

        whisper.withUnsafeBufferPointer { ptr in
            let r = detector.process(samples: ptr.baseAddress!, count: ptr.count)
            XCTAssertNil(r.frequency)
            XCTAssertFalse(r.didEvaluatePitch)
        }
    }

    func testRealTimeChunkedStreamThrottlesExecutionAndLocksAccurately() {
        let detector = YINDetector(sampleRate: sampleRate)
        let wave = synthesizeWave(
            frequency: 82.41,
            harmonics: [(1.0, 0.7), (2.0, 1.0), (3.0, 0.45)],
            sampleRate: sampleRate,
            durationSeconds: 0.40
        )

        let blockSize = 1024
        var evaluations = 0
        var lastDetectedHz: Double?

        wave.withUnsafeBufferPointer { ptr in
            guard let base = ptr.baseAddress else { return }
            var offset = 0
            while offset + blockSize <= ptr.count {
                let res = detector.process(samples: base.advanced(by: offset), count: blockSize)
                if res.didEvaluatePitch {
                    evaluations += 1
                    lastDetectedHz = res.frequency
                }
                offset += blockSize
            }
        }

        // At 18-20 Hz over 0.40s (after ~0.06s initial ring fill), expect roughly 4..8 evaluations, NOT 18+
        XCTAssertGreaterThanOrEqual(evaluations, 2)
        XCTAssertLessThanOrEqual(evaluations, 9)
        assertPitchAccuracy(detected: lastDetectedHz, expected: 82.41, toleranceCents: maxAllowedErrorCents, label: "Streamed E2")
    }

    // MARK: - Music Theory, Scale Voicing Generator & Geometry Alignment

    func testAll84ScaleVoicingsArePlayableAscendingAndHarmonicallyComplete() {
        for root in PitchClass.allCases {
            for quality in ScaleQuality.allCases {
                let notes = ScaleVoicingGenerator.generateVoicing(root: root, quality: quality)
                XCTAssertEqual(notes.count, 6, "\(root.displayName) \(quality.rawValue) must have 6 strings")

                for idx in 0..<6 {
                    XCTAssertGreaterThanOrEqual(
                        notes[idx].midiNumber,
                        ScaleVoicingGenerator.minGuitarMidi,
                        "\(root.displayName) \(quality.rawValue) string \(6 - idx) below C2"
                    )
                    XCTAssertLessThanOrEqual(
                        notes[idx].midiNumber,
                        ScaleVoicingGenerator.maxGuitarMidi,
                        "\(root.displayName) \(quality.rawValue) string \(6 - idx) above E4"
                    )
                    if idx > 0 {
                        XCTAssertGreaterThan(
                            notes[idx].midiNumber,
                            notes[idx - 1].midiNumber,
                            "\(root.displayName) \(quality.rawValue) must be strictly ascending"
                        )
                    }
                }

                let presentIntervals = Set(notes.map { ((($0.midiNumber - root.rawValue) % 12) + 12) % 12 })
                for required in quality.requiredIntervals {
                    XCTAssertTrue(
                        presentIntervals.contains(required),
                        "\(root.displayName) \(quality.rawValue) missing required interval \(required)"
                    )
                }
            }
        }
    }

    func testNoteMathCapoAndA4Calibration() {
        let a4 = Note(.a, octave: 4)
        XCTAssertEqual(a4.frequency(a4Reference: 440.0), 440.0, accuracy: 0.001)
        XCTAssertEqual(a4.frequency(a4Reference: 432.0), 432.0, accuracy: 0.001)

        let capo2Standard = TuningLibrary.standard.effectiveStrings(capoFret: 2)
        XCTAssertEqual(capo2Standard.map(\.shortName), ["F#2", "B2", "E3", "A3", "C#4", "F#4"])
    }

    func testHeadstockProportionalAlignmentAcrossDeviceSizes() {
        let viewports: [(String, CGSize, CGFloat)] = [
            ("iPhone SE", CGSize(width: 375, height: 360), 0),
            ("iPhone 15 6.1\"", CGSize(width: 393, height: 465), 34),
            ("iPhone Pro Max 6.9\"", CGSize(width: 440, height: 525), 34)
        ]

        for style in HeadstockStyle.allCases {
            for (device, size, bottomInset) in viewports {
                let geom = HeadstockLayoutGeometry(size: size, style: style, bottomSafeInset: bottomInset)
                let halfPeg = geom.pegButtonSize * 0.5
                var pegCenters: [CGPoint] = []
                var lastNutX: CGFloat = -.infinity

                for idx in 0..<6 {
                    let peg = geom.pegCenter(for: idx)
                    pegCenters.append(peg)

                    XCTAssertGreaterThanOrEqual(peg.x - halfPeg, 0, "\(device) \(style) peg \(idx) clips left")
                    XCTAssertLessThanOrEqual(peg.x + halfPeg, size.width, "\(device) \(style) peg \(idx) clips right")
                    XCTAssertGreaterThanOrEqual(peg.y - halfPeg, 0, "\(device) \(style) peg \(idx) clips top")
                    XCTAssertLessThanOrEqual(peg.y + halfPeg, geom.safeHeight, "\(device) \(style) peg \(idx) enters home indicator")

                    let nut = geom.nutSlot(for: idx)
                    XCTAssertGreaterThan(nut.x, lastNutX, "\(device) \(style) nut slots must ascend left-to-right")
                    lastNutX = nut.x
                }

                for i in 0..<6 {
                    for j in (i + 1)..<6 {
                        let dist = hypot(pegCenters[i].x - pegCenters[j].x, pegCenters[i].y - pegCenters[j].y)
                        XCTAssertGreaterThanOrEqual(
                            dist,
                            46.0,
                            "\(device) \(style) pegs \(i) and \(j) overlap (dist=\(dist))"
                        )
                    }
                }
            }
        }
    }
}
