import Foundation

/// Categorization for the Tuning Picker bottom sheet.
enum TuningCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case standardAndDrop = "Standard & Drop"
    case openMajor = "Open Major"
    case openMinor = "Open Minor"
    case alternateModal = "Alternate & Modal"
    case chromatic = "Chromatic"
    case custom = "Custom"

    var id: String { rawValue }
}

/// Wireframe headstock geometry option.
enum HeadstockStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case threePlusThree = "3+3 Classic"
    case sixInLine = "6-In-Line Modern"

    var id: String { rawValue }
}

/// Additive neon aura intensity preset.
enum GlowIntensity: String, CaseIterable, Identifiable, Codable, Sendable {
    case subtle = "Subtle"
    case full = "Full"

    var id: String { rawValue }

    var auraMultiplier: Double {
        switch self {
        case .subtle: return 0.52
        case .full: return 1.0
        }
    }
}

/// Complete guitar tuning definition (6 strings ordered low-to-high: String 6 -> String 1, or empty for Chromatic).
struct GuitarTuning: Identifiable, Equatable, Hashable, Codable, Sendable {
    let id: UUID
    let name: String
    let shortLabel: String
    let category: TuningCategory
    let strings: [Note]
    let isChromatic: Bool
    let isCustom: Bool

    /// String notes summary (e.g. "E2 · A2 · D3 · G3 · B3 · E4").
    var noteSummary: String {
        if isChromatic {
            return "All 12 chromatic pitches"
        }
        return strings.map(\.shortName).joined(separator: "  ")
    }

    func effectiveStrings(capoFret: Int) -> [Note] {
        guard capoFret > 0 else { return strings }
        return strings.map { $0.transposed(semitones: capoFret) }
    }
}

/// Deterministic built-in tuning library + `UserDefaults` persistence for custom tunings and preferences.
enum TuningLibrary {
    // Stable deterministic UUIDs so saved active tuning persists across launches.
    private static func stableID(_ suffix: String) -> UUID {
        UUID(uuidString: "B10C4B00-0000-4000-8000-\(suffix)") ?? UUID()
    }

    static let standard = GuitarTuning(
        id: stableID("000000000001"),
        name: "Standard",
        shortLabel: "STANDARD",
        category: .standardAndDrop,
        strings: [
            Note(.e, octave: 2),
            Note(.a, octave: 2),
            Note(.d, octave: 3),
            Note(.g, octave: 3),
            Note(.b, octave: 3),
            Note(.e, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let halfStepDown = GuitarTuning(
        id: stableID("000000000002"),
        name: "Half-Step Down (Eb)",
        shortLabel: "EB STANDARD",
        category: .standardAndDrop,
        strings: [
            Note(.eFlat, octave: 2, preferFlat: true),
            Note(.aFlat, octave: 2, preferFlat: true),
            Note(.cSharp, octave: 3, preferFlat: true),
            Note(.fSharp, octave: 3, preferFlat: true),
            Note(.bFlat, octave: 3, preferFlat: true),
            Note(.eFlat, octave: 4, preferFlat: true)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let dStandard = GuitarTuning(
        id: stableID("000000000003"),
        name: "D Standard",
        shortLabel: "D STANDARD",
        category: .standardAndDrop,
        strings: [
            Note(.d, octave: 2),
            Note(.g, octave: 2),
            Note(.c, octave: 3),
            Note(.f, octave: 3),
            Note(.a, octave: 3),
            Note(.d, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let dropD = GuitarTuning(
        id: stableID("000000000004"),
        name: "Drop D",
        shortLabel: "DROP D",
        category: .standardAndDrop,
        strings: [
            Note(.d, octave: 2),
            Note(.a, octave: 2),
            Note(.d, octave: 3),
            Note(.g, octave: 3),
            Note(.b, octave: 3),
            Note(.e, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let dropC = GuitarTuning(
        id: stableID("000000000005"),
        name: "Drop C",
        shortLabel: "DROP C",
        category: .standardAndDrop,
        strings: [
            Note(.c, octave: 2),
            Note(.g, octave: 2),
            Note(.c, octave: 3),
            Note(.f, octave: 3),
            Note(.a, octave: 3),
            Note(.d, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let openG = GuitarTuning(
        id: stableID("000000000006"),
        name: "Open G",
        shortLabel: "OPEN G",
        category: .openMajor,
        strings: [
            Note(.d, octave: 2),
            Note(.g, octave: 2),
            Note(.d, octave: 3),
            Note(.g, octave: 3),
            Note(.b, octave: 3),
            Note(.d, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let openD = GuitarTuning(
        id: stableID("000000000007"),
        name: "Open D",
        shortLabel: "OPEN D",
        category: .openMajor,
        strings: [
            Note(.d, octave: 2),
            Note(.a, octave: 2),
            Note(.d, octave: 3),
            Note(.fSharp, octave: 3, preferFlat: false),
            Note(.a, octave: 3),
            Note(.d, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let openE = GuitarTuning(
        id: stableID("000000000008"),
        name: "Open E",
        shortLabel: "OPEN E",
        category: .openMajor,
        strings: [
            Note(.e, octave: 2),
            Note(.b, octave: 2),
            Note(.e, octave: 3),
            Note(.aFlat, octave: 3, preferFlat: false), // G#3
            Note(.b, octave: 3),
            Note(.e, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let openC = GuitarTuning(
        id: stableID("000000000009"),
        name: "Open C",
        shortLabel: "OPEN C",
        category: .openMajor,
        strings: [
            Note(.c, octave: 2),
            Note(.g, octave: 2),
            Note(.c, octave: 3),
            Note(.g, octave: 3),
            Note(.c, octave: 4),
            Note(.e, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let openEm = GuitarTuning(
        id: stableID("00000000000A"),
        name: "Open Em",
        shortLabel: "OPEN EM",
        category: .openMinor,
        strings: [
            Note(.e, octave: 2),
            Note(.b, octave: 2),
            Note(.e, octave: 3),
            Note(.g, octave: 3),
            Note(.b, octave: 3),
            Note(.e, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let openDm = GuitarTuning(
        id: stableID("00000000000B"),
        name: "Open Dm",
        shortLabel: "OPEN DM",
        category: .openMinor,
        strings: [
            Note(.d, octave: 2),
            Note(.a, octave: 2),
            Note(.d, octave: 3),
            Note(.f, octave: 3),
            Note(.a, octave: 3),
            Note(.d, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let openCm = GuitarTuning(
        id: stableID("00000000000C"),
        name: "Open Cm",
        shortLabel: "OPEN CM",
        category: .openMinor,
        strings: [
            Note(.c, octave: 2),
            Note(.g, octave: 2),
            Note(.c, octave: 3),
            Note(.g, octave: 3),
            Note(.c, octave: 4),
            Note(.eFlat, octave: 4, preferFlat: true)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let dadgad = GuitarTuning(
        id: stableID("00000000000D"),
        name: "DADGAD",
        shortLabel: "DADGAD",
        category: .alternateModal,
        strings: [
            Note(.d, octave: 2),
            Note(.a, octave: 2),
            Note(.d, octave: 3),
            Note(.g, octave: 3),
            Note(.a, octave: 3),
            Note(.d, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let facgce = GuitarTuning(
        id: stableID("00000000000E"),
        name: "FACGCE",
        shortLabel: "FACGCE",
        category: .alternateModal,
        strings: [
            Note(.f, octave: 2),
            Note(.a, octave: 2),
            Note(.c, octave: 3),
            Note(.g, octave: 3),
            Note(.c, octave: 4),
            Note(.e, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let daeacSharpE = GuitarTuning(
        id: stableID("00000000000F"),
        name: "DAEAC#E",
        shortLabel: "DAEAC#E",
        category: .alternateModal,
        strings: [
            Note(.d, octave: 2),
            Note(.a, octave: 2),
            Note(.e, octave: 3),
            Note(.a, octave: 3),
            Note(.cSharp, octave: 4, preferFlat: false),
            Note(.e, octave: 4)
        ],
        isChromatic: false,
        isCustom: false
    )

    static let chromatic = GuitarTuning(
        id: stableID("000000000010"),
        name: "Chromatic",
        shortLabel: "CHROMATIC",
        category: .chromatic,
        strings: [],
        isChromatic: true,
        isCustom: false
    )

    static let builtInPresets: [GuitarTuning] = [
        standard, halfStepDown, dStandard, dropD, dropC,
        openG, openD, openE, openC,
        openEm, openDm, openCm,
        dadgad, facgce, daeacSharpE,
        chromatic
    ]

    static func presets(in category: TuningCategory) -> [GuitarTuning] {
        builtInPresets.filter { $0.category == category }
    }
}

/// Persisted preferences and custom tuning collection backed by `UserDefaults`.
struct TunerPreferences: Codable, Equatable, Sendable {
    var a4Reference: Double = NoteMath.standardA4
    var capoFret: Int = 0
    var hapticsEnabled: Bool = true
    var inTuneChimeEnabled: Bool = true
    var headstockStyle: HeadstockStyle = .threePlusThree
    var glowIntensity: GlowIntensity = .full
    var activeTuning: GuitarTuning = TuningLibrary.standard
}

final class TuningStore {
    private let defaults: UserDefaults
    private let customTuningsKey = "com.pluckabuck.customTunings.v1"
    private let preferencesKey = "com.pluckabuck.preferences.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadCustomTunings() -> [GuitarTuning] {
        guard let data = defaults.data(forKey: customTuningsKey),
              let decoded = try? JSONDecoder().decode([GuitarTuning].self, from: data) else {
            return []
        }
        return decoded
    }

    func saveCustomTunings(_ tunings: [GuitarTuning]) {
        guard let data = try? JSONEncoder().encode(tunings) else { return }
        defaults.set(data, forKey: customTuningsKey)
    }

    func loadPreferences() -> TunerPreferences {
        guard let data = defaults.data(forKey: preferencesKey),
              var decoded = try? JSONDecoder().decode(TunerPreferences.self, from: data) else {
            return TunerPreferences()
        }
        decoded.a4Reference = min(max(decoded.a4Reference, NoteMath.minA4Reference), NoteMath.maxA4Reference)
        decoded.capoFret = min(max(decoded.capoFret, 0), 12)
        return decoded
    }

    func savePreferences(_ prefs: TunerPreferences) {
        guard let data = try? JSONEncoder().encode(prefs) else { return }
        defaults.set(data, forKey: preferencesKey)
    }
}
