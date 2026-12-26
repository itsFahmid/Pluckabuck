import Foundation

/// Musical scale and chord qualities supported by the algorithmic 6-string voicing generator.
enum ScaleQuality: String, CaseIterable, Identifiable, Codable, Sendable {
    case major = "Major"
    case minor = "Minor"
    case major7 = "Major 7"
    case minor7 = "Minor 7"
    case sus4 = "Sus4"
    case dorian = "Dorian"
    case mixolydian = "Mixolydian"

    var id: String { rawValue }

    var shortHudTag: String {
        switch self {
        case .major: return "MAJ"
        case .minor: return "MIN"
        case .major7: return "MAJ7"
        case .minor7: return "MIN7"
        case .sus4: return "SUS4"
        case .dorian: return "DOR"
        case .mixolydian: return "MIX"
        }
    }

    /// Defining pitch-class intervals (semitones above root) that MUST appear in the 6-string open voicing.
    var requiredIntervals: [Int] {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .major7: return [0, 4, 7, 11]
        case .minor7: return [0, 3, 7, 10]
        case .sus4: return [0, 5, 7]
        case .dorian: return [0, 3, 7, 9, 10]
        case .mixolydian: return [0, 4, 7, 10]
        }
    }

    /// Candidate open-voicing pitch-class intervals above root.
    var allowedIntervals: Set<Int> {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .major7: return [0, 4, 7, 11]
        case .minor7: return [0, 3, 7, 10]
        case .sus4: return [0, 5, 7]
        case .dorian: return [0, 2, 3, 5, 7, 9, 10]
        case .mixolydian: return [0, 2, 4, 7, 10]
        }
    }

    /// Preferred intervals for the highest sounding string (String 1) to reinforce tonal center.
    var preferredTopIntervals: Set<Int> {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .major7: return [0, 4, 11]
        case .minor7: return [0, 3, 10]
        case .sus4: return [0, 5, 7]
        case .dorian: return [0, 9, 3, 7]
        case .mixolydian: return [0, 4, 10, 7]
        }
    }
}

/// Algorithmically builds a balanced, playable 6-string open guitar tuning for any Root + Scale/Chord Quality.
/// Every generated voicing is strictly ascending and constrained within safe guitar string tension (C2..E4).
enum ScaleVoicingGenerator {
    static let minGuitarMidi = 36 // C2
    static let maxGuitarMidi = 64 // E4

    /// Ideal ergonomic MIDI targets for Strings 4, 3, 2, 1 (D3, G3, B3, D#4/E4).
    private static let upperTargets: [Double] = [50.0, 55.0, 59.0, 63.0]

    static func generateVoicing(root: PitchClass, quality: ScaleQuality) -> [Note] {
        let preferFlat = shouldPreferFlats(root: root, quality: quality)

        // Strings 6 & 5 establish an open, non-muddy Root/5th foundation within safe tension (C2..B2).
        // Roots C..E place Root on String 6 (36..40) and 5th on String 5 (43..47).
        // Roots F..B place 5th below on String 6 (36..42) and Root on String 5 (41..47) — matching Open G & Open A.
        let s6Midi: Int
        let s5Midi: Int
        if root.rawValue <= PitchClass.e.rawValue {
            s6Midi = minGuitarMidi + root.rawValue
            s5Midi = s6Midi + 7
        } else {
            let fifthPC = (root.rawValue + 7) % 12
            s6Midi = minGuitarMidi + fifthPC
            s5Midi = s6Midi + 5
        }

        let allowed = quality.allowedIntervals
        let required = quality.requiredIntervals
        let preferredTop = quality.preferredTopIntervals

        // Gather all allowed chord/modal pitches from above String 5 up through E4 (64).
        var candidates: [Int] = []
        let lowerBound = s5Midi + 2
        if lowerBound <= maxGuitarMidi {
            for midi in lowerBound...maxGuitarMidi {
                let rel = ((midi - root.rawValue) % 12 + 12) % 12
                if allowed.contains(rel) {
                    candidates.append(midi)
                }
            }
        }

        var bestUpper: [Int] = []
        var bestScore = -Double.infinity

        let count = candidates.count
        if count >= 4 {
            for i in 0..<(count - 3) {
                let m4 = candidates[i]
                for j in (i + 1)..<(count - 2) {
                    let m3 = candidates[j]
                    for k in (j + 1)..<(count - 1) {
                        let m2 = candidates[k]
                        for l in (k + 1)..<count {
                            let m1 = candidates[l]
                            let score = evaluateVoicing(
                                s6: s6Midi,
                                s5: s5Midi,
                                upper: (m4, m3, m2, m1),
                                rootRaw: root.rawValue,
                                required: required,
                                preferredTop: preferredTop
                            )
                            if score > bestScore {
                                bestScore = score
                                bestUpper = [m4, m3, m2, m1]
                            }
                        }
                    }
                }
            }
        }

        // Defensive fallback (should never trigger for any 3+ pitch class set across 17+ semitones)
        if bestUpper.count != 4 {
            bestUpper = [
                min(max(s5Midi + 5, 48), 61),
                min(max(s5Midi + 9, 52), 62),
                min(max(s5Midi + 12, 56), 63),
                maxGuitarMidi
            ]
        }

        let allMidis = [s6Midi, s5Midi, bestUpper[0], bestUpper[1], bestUpper[2], bestUpper[3]]
        return allMidis.map { midi in
            Note(midiNumber: midi, preferFlat: preferFlat)
        }
    }

    static func makeTuning(root: PitchClass, quality: ScaleQuality) -> GuitarTuning {
        let notes = generateVoicing(root: root, quality: quality)
        let title = "\(root.displayName) \(quality.rawValue)"
        let hud = "\(root.displayName.uppercased()) \(quality.shortHudTag)"
        return GuitarTuning(
            id: UUID(),
            name: title,
            shortLabel: hud,
            category: .alternateModal,
            strings: notes,
            isChromatic: false,
            isCustom: false
        )
    }

    private static func evaluateVoicing(
        s6: Int,
        s5: Int,
        upper: (Int, Int, Int, Int),
        rootRaw: Int,
        required: [Int],
        preferredTop: Set<Int>
    ) -> Double {
        let all = [s6, s5, upper.0, upper.1, upper.2, upper.3]
        var coveredMask = 0
        for midi in all {
            let rel = ((midi - rootRaw) % 12 + 12) % 12
            coveredMask |= (1 << rel)
        }

        var score = 0.0

        // 1. Strongly reward covering every defining interval of the scale/chord
        for req in required {
            if (coveredMask & (1 << req)) != 0 {
                score += 1000.0
            }
        }

        // 2. Ergonomic string tension alignment toward comfortable upper guitar register
        let upperArr = [upper.0, upper.1, upper.2, upper.3]
        for idx in 0..<4 {
            let diff = Double(upperArr[idx]) - upperTargets[idx]
            score -= diff * diff * 2.2
        }

        // 3. Inter-string harmonic spacing (avoid cramped 1-2 semitone friction on open strings)
        let gaps = [upper.0 - s5, upper.1 - upper.0, upper.2 - upper.1, upper.3 - upper.2]
        for gap in gaps {
            if gap <= 1 {
                score -= 220.0
            } else if gap == 2 {
                score -= 35.0
            } else if gap >= 3 && gap <= 7 {
                score += 18.0
            } else if gap > 9 {
                score -= Double(gap - 9) * 14.0
            }
        }

        // 4. Clean bass clarity: reward Root or 5th on String 4 when possible
        let s4Rel = ((upper.0 - rootRaw) % 12 + 12) % 12
        if s4Rel == 0 || s4Rel == 7 {
            score += 24.0
        }

        // 5. Reward strong top-voice color on String 1
        let s1Rel = ((upper.3 - rootRaw) % 12 + 12) % 12
        if preferredTop.contains(s1Rel) {
            score += 20.0
        }

        // 6. Penalize excessive doubling when a richer spread exists
        let distinctPitchClasses = coveredMask.nonzeroBitCount
        score += Double(distinctPitchClasses) * 28.0

        return score
    }

    private static func shouldPreferFlats(root: PitchClass, quality: ScaleQuality) -> Bool {
        if root.idiomaticPrefersFlat {
            return true
        }
        switch (root, quality) {
        case (.f, _), (.c, .minor), (.c, .minor7), (.c, .dorian),
             (.g, .minor), (.g, .minor7), (.g, .dorian),
             (.d, .minor), (.d, .minor7):
            return true
        default:
            return false
        }
    }
}
