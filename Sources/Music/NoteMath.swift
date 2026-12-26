import Foundation

/// Twelve chromatic pitch classes ordered from C (0) through B (11).
enum PitchClass: Int, CaseIterable, Identifiable, Codable, Sendable {
    case c = 0
    case cSharp = 1
    case d = 2
    case eFlat = 3
    case e = 4
    case f = 5
    case fSharp = 6
    case g = 7
    case aFlat = 8
    case a = 9
    case bFlat = 10
    case b = 11

    var id: Int { rawValue }

    /// Default sharp-friendly letter and accidental (used unless flat spelling is preferred).
    var sharpParts: (letter: String, accidental: String) {
        switch self {
        case .c: return ("C", "")
        case .cSharp: return ("C", "#")
        case .d: return ("D", "")
        case .eFlat: return ("D", "#")
        case .e: return ("E", "")
        case .f: return ("F", "")
        case .fSharp: return ("F", "#")
        case .g: return ("G", "")
        case .aFlat: return ("G", "#")
        case .a: return ("A", "")
        case .bFlat: return ("A", "#")
        case .b: return ("B", "")
        }
    }

    /// Flat-friendly letter and accidental for flat keys (Eb, Ab, Db, Gb, Bb).
    var flatParts: (letter: String, accidental: String) {
        switch self {
        case .c: return ("C", "")
        case .cSharp: return ("D", "b")
        case .d: return ("D", "")
        case .eFlat: return ("E", "b")
        case .e: return ("E", "")
        case .f: return ("F", "")
        case .fSharp: return ("G", "b")
        case .g: return ("G", "")
        case .aFlat: return ("A", "b")
        case .a: return ("A", "")
        case .bFlat: return ("B", "b")
        case .b: return ("B", "")
        }
    }

    /// Idiomatic guitar root spelling (uses flats for Eb, Ab, Bb and sharps for C#, F#).
    var idiomaticPrefersFlat: Bool {
        switch self {
        case .eFlat, .aFlat, .bFlat:
            return true
        default:
            return false
        }
    }

    func displayParts(preferFlat: Bool? = nil) -> (letter: String, accidental: String) {
        let useFlat = preferFlat ?? idiomaticPrefersFlat
        return useFlat ? flatParts : sharpParts
    }

    var displayName: String {
        let parts = displayParts()
        return parts.letter + parts.accidental
    }

    func transposed(by semitones: Int) -> PitchClass {
        let wrapped = ((rawValue + semitones) % 12 + 12) % 12
        return PitchClass(rawValue: wrapped) ?? .c
    }
}

/// Concrete musical pitch represented by MIDI note number (A4 = 69, E2 = 40).
struct Note: Equatable, Hashable, Codable, Sendable {
    static let minPlayableMidi = 24 // C1
    static let maxPlayableMidi = 96 // C7

    let midiNumber: Int
    let preferFlat: Bool

    init(midiNumber: Int, preferFlat: Bool = false) {
        self.midiNumber = min(max(midiNumber, Self.minPlayableMidi), Self.maxPlayableMidi)
        self.preferFlat = preferFlat
    }

    init(_ pitchClass: PitchClass, octave: Int, preferFlat: Bool? = nil) {
        let midi = (octave + 1) * 12 + pitchClass.rawValue
        self.init(midiNumber: midi, preferFlat: preferFlat ?? pitchClass.idiomaticPrefersFlat)
    }

    var pitchClass: PitchClass {
        let index = ((midiNumber % 12) + 12) % 12
        return PitchClass(rawValue: index) ?? .c
    }

    var octave: Int {
        (midiNumber / 12) - 1
    }

    var letter: String {
        pitchClass.displayParts(preferFlat: preferFlat).letter
    }

    var accidental: String {
        pitchClass.displayParts(preferFlat: preferFlat).accidental
    }

    /// Note name without octave, e.g. "E", "F#", "Eb".
    var pitchName: String {
        letter + accidental
    }

    /// Compact note name with octave, e.g. "E2", "F#3", "Eb4".
    var shortName: String {
        "\(letter)\(accidental)\(octave)"
    }

    func frequency(a4Reference: Double = NoteMath.standardA4) -> Double {
        NoteMath.frequency(forMidi: Double(midiNumber), a4Reference: a4Reference)
    }

    func transposed(semitones: Int) -> Note {
        guard semitones != 0 else { return self }
        let targetMidi = min(max(midiNumber + semitones, Self.minPlayableMidi), Self.maxPlayableMidi)
        let targetPC = PitchClass(rawValue: ((targetMidi % 12) + 12) % 12) ?? .c
        return Note(midiNumber: targetMidi, preferFlat: preferFlat ? true : targetPC.idiomaticPrefersFlat)
    }
}

/// Pure frequency <-> MIDI <-> cents calculations and zero-jitter telemetry formatting.
enum NoteMath {
    static let standardA4: Double = 440.0
    static let minA4Reference: Double = 415.0
    static let maxA4Reference: Double = 465.0

    static func frequency(forMidi midi: Double, a4Reference: Double = standardA4) -> Double {
        a4Reference * pow(2.0, (midi - 69.0) / 12.0)
    }

    static func midiFloat(forFrequency frequency: Double, a4Reference: Double = standardA4) -> Double {
        guard frequency > 0, a4Reference > 0 else { return 0 }
        return 69.0 + 12.0 * log2(frequency / a4Reference)
    }

    static func centsOffset(detectedFrequency: Double, targetFrequency: Double) -> Double {
        guard detectedFrequency > 0, targetFrequency > 0 else { return 0 }
        return 1200.0 * log2(detectedFrequency / targetFrequency)
    }

    static func nearestChromaticNote(
        forFrequency frequency: Double,
        a4Reference: Double = standardA4
    ) -> (note: Note, cents: Double) {
        let exactMidi = midiFloat(forFrequency: frequency, a4Reference: a4Reference)
        let roundedMidi = Int(exactMidi.rounded())
        let clampedMidi = min(max(roundedMidi, Note.minPlayableMidi), Note.maxPlayableMidi)
        let pc = PitchClass(rawValue: ((clampedMidi % 12) + 12) % 12) ?? .c
        let note = Note(midiNumber: clampedMidi, preferFlat: pc.idiomaticPrefersFlat)
        let targetHz = note.frequency(a4Reference: a4Reference)
        let cents = centsOffset(detectedFrequency: frequency, targetFrequency: targetHz)
        return (note, cents)
    }

    static func formatFrequency(_ hz: Double) -> String {
        guard hz.isFinite, hz > 0 else { return "---.- HZ" }
        return String(format: "%5.1f HZ", hz)
    }

    /// Fixed-width signed cents string (e.g. "+04c", "-12c", " 00c") to prevent horizontal digit jitter.
    static func formatCents(_ cents: Double) -> String {
        guard cents.isFinite else { return " --c" }
        let rounded = Int(cents.rounded())
        let clamped = min(max(rounded, -99), 99)
        if clamped == 0 {
            return " 00c"
        }
        let sign = clamped > 0 ? "+" : "-"
        return String(format: "%@%02dc", sign, abs(clamped))
    }
}
