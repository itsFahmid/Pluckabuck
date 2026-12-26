import Combine
import Foundation
import os
import QuartzCore
import SwiftUI
import UIKit

/// Detection routing mode displayed in the tactical HUD header.
enum DetectionMode: Equatable, Sendable {
    case auto
    case locked(Int) // 0...5 (String 6 lowest -> String 1 highest)

    var isLocked: Bool {
        if case .locked = self { return true }
        return false
    }

    var lockedStringIndex: Int? {
        if case .locked(let idx) = self { return idx }
        return nil
    }
}

/// Restrained HUD pitch cue shown beneath the oversized holographic note display.
enum TuningCue: Equatable, Sendable {
    case idle
    case tuneUp
    case locked
    case tuneDown
    case referenceTone(String)

    var label: String {
        switch self {
        case .idle: return "AWAITING SIGNAL"
        case .tuneUp: return "TUNE UP"
        case .locked: return "LOCKED"
        case .tuneDown: return "TUNE DOWN"
        case .referenceTone(let note): return "REF TONE // \(note)"
        }
    }

    var subtitle: String? {
        switch self {
        case .idle: return "PLUCK A STRING"
        default: return nil
        }
    }
}

/// Microphone & audio engine availability status for Operate-mode recovery.
enum MicPermissionState: Equatable, Sendable {
    case unknown
    case granted
    case denied
    case audioError(String)
}

/// Main-actor coordinator managing tuning selection, autonomous string hysteresis,
/// session-lock halos, haptics, reference plucks, and demand-driven GPU idle sleep.
///
/// Performance contract:
/// - High-frequency cents/RMS/oscillation live inside `telemetry` (`TunerTelemetryBuffer`).
/// - `@Published` mutations occur ONLY on discrete state transitions (string index, note name,
///   lock state, quantized readout changes, or active/idle transitions).
@MainActor
final class TunerViewModel: ObservableObject {
    // MARK: - User Preferences & Tuning State (Persisted)

    @Published var activeTuning: GuitarTuning {
        didSet {
            guard activeTuning != oldValue else { return }
            resetSessionTracking()
            persistPreferences()
        }
    }

    @Published private(set) var customTunings: [GuitarTuning]

    @Published var capoFret: Int {
        didSet {
            let clamped = min(max(capoFret, 0), 12)
            if capoFret != clamped {
                capoFret = clamped
                return
            }
            guard capoFret != oldValue else { return }
            resetSessionTracking()
            persistPreferences()
        }
    }

    @Published var a4Reference: Double {
        didSet {
            let clamped = min(max(a4Reference, NoteMath.minA4Reference), NoteMath.maxA4Reference)
            if abs(a4Reference - clamped) > 0.001 {
                a4Reference = clamped
                return
            }
            guard abs(a4Reference - oldValue) > 0.001 else { return }
            persistPreferences()
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            guard hapticsEnabled != oldValue else { return }
            persistPreferences()
        }
    }

    @Published var inTuneChimeEnabled: Bool {
        didSet {
            guard inTuneChimeEnabled != oldValue else { return }
            persistPreferences()
        }
    }

    @Published var headstockStyle: HeadstockStyle {
        didSet {
            guard headstockStyle != oldValue else { return }
            persistPreferences()
        }
    }

    @Published var glowIntensity: GlowIntensity {
        didSet {
            guard glowIntensity != oldValue else { return }
            persistPreferences()
        }
    }

    // MARK: - Discrete Live Tuner State

    @Published var detectionMode: DetectionMode = .auto
    @Published private(set) var activeStringIndex: Int? = nil
    @Published private(set) var displayNoteLetter: String = "—"
    @Published private(set) var displayAccidental: String = ""
    @Published private(set) var displayOctave: String = ""
    @Published private(set) var displayFrequencyText: String = "---.- HZ"
    @Published private(set) var displayCentsText: String = " --c"
    @Published private(set) var tuningCue: TuningCue = .idle
    @Published private(set) var isSignalActive: Bool = false
    @Published private(set) var isInTuneVisual: Bool = false
    @Published private(set) var sessionLockedStrings: Set<Int> = []
    @Published private(set) var isAnimating: Bool = false
    @Published private(set) var permissionState: MicPermissionState = .unknown

    // MARK: - Shared High-Frequency Telemetry (Read Directly by SwiftUI Canvas)

    let telemetry = TunerTelemetryBuffer()

    // MARK: - Dependencies & Private Hysteresis / Lock State

    private struct LifecycleTasks: Sendable {
        var idleSleepTask: Task<Void, Never>?
        var arpeggioTask: Task<Void, Never>?
        var referenceFadeTask: Task<Void, Never>?

        mutating func cancelAll() {
            idleSleepTask?.cancel()
            idleSleepTask = nil
            arpeggioTask?.cancel()
            arpeggioTask = nil
            referenceFadeTask?.cancel()
            referenceFadeTask = nil
        }
    }

    private let store: TuningStore
    private let pitchEngine: PitchEngine
    private let lifecycleTasks = OSAllocatedUnfairLock(initialState: LifecycleTasks())

    private let lockHaptic = UIImpactFeedbackGenerator(style: .light)
    private let selectionHaptic = UISelectionFeedbackGenerator()

    // Autonomous string switching hysteresis
    private var pendingStringIndex: Int? = nil
    private var pendingSwitchStartTime: CFTimeInterval = 0
    private let hysteresisHoldDuration: CFTimeInterval = 0.10 // 100 ms
    private let immediateMarginAdvantageCents: Double = 40.0

    // Session lock tracking (±2 cents held for 250 ms)
    private var inTuneHoldStartTime: CFTimeInterval? = nil
    private var hasTriggeredLockForCurrentPluck: Bool = false
    private var lastSignalTimestamp: CFTimeInterval = 0
    private var referenceToneActiveUntil: CFTimeInterval = 0

    // MARK: - Computed Helpers

    /// Active 6 strings adjusted for Capo (or empty in Chromatic mode).
    var effectiveStrings: [Note] {
        activeTuning.effectiveStrings(capoFret: capoFret)
    }

    var isChromaticMode: Bool {
        activeTuning.isChromatic || effectiveStrings.count != 6
    }

    // MARK: - Initialization

    init(store: TuningStore = TuningStore()) {
        self.store = store
        let prefs = store.loadPreferences()
        self.activeTuning = prefs.activeTuning
        self.capoFret = prefs.capoFret
        self.a4Reference = prefs.a4Reference
        self.hapticsEnabled = prefs.hapticsEnabled
        self.inTuneChimeEnabled = prefs.inTuneChimeEnabled
        self.headstockStyle = prefs.headstockStyle
        self.glowIntensity = prefs.glowIntensity
        self.customTunings = store.loadCustomTunings()
        self.pitchEngine = PitchEngine(telemetry: telemetry)

        self.pitchEngine.setSampleHandler { [weak self] sample in
            Task { @MainActor [weak self] in
                self?.processAudioSample(sample)
            }
        }
    }

    deinit {
        lifecycleTasks.withLock { $0.cancelAll() }
        pitchEngine.stop()
    }

    // MARK: - Scene Lifecycle & Audio Hygiene

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            UIApplication.shared.isIdleTimerDisabled = true
            startAudioIfAuthorized()
        case .inactive, .background:
            UIApplication.shared.isIdleTimerDisabled = false
            stopAudioAndSleep()
        @unknown default:
            UIApplication.shared.isIdleTimerDisabled = false
            stopAudioAndSleep()
        }
    }

    func startAudioIfAuthorized() {
        Task { [weak self] in
            guard let self else { return }
            let granted = await PitchEngine.requestMicrophonePermission()
            guard granted else {
                self.permissionState = .denied
                self.stopAudioAndSleep()
                return
            }

            self.permissionState = .granted
            self.lockHaptic.prepare()
            self.selectionHaptic.prepare()

            do {
                try self.pitchEngine.start()
            } catch {
                self.permissionState = .audioError(error.localizedDescription)
            }
        }
    }

    func stopAudioAndSleep() {
        lifecycleTasks.withLock { $0.cancelAll() }
        pitchEngine.stop()

        telemetry.mutate { state in
            state.isSignalActive = false
            state.liveRMS = 0
            state.smoothedRMS = 0
            state.targetCents = 0
            state.smoothedCents = 0
            state.isLockedInTune = false
            state.clearTrail()
            for idx in 0..<6 {
                state.setStringAmplitude(0, at: idx)
            }
        }

        if isSignalActive { isSignalActive = false }
        if isInTuneVisual { isInTuneVisual = false }
        if isAnimating { isAnimating = false }
        if tuningCue != .idle { tuningCue = .idle }
    }

    // MARK: - User Interactions

    func selectTuning(_ tuning: GuitarTuning) {
        activeTuning = tuning
        if hapticsEnabled {
            selectionHaptic.selectionChanged()
        }
    }

    func saveCustomTuning(name: String, strings: [Note]) {
        guard strings.count == 6 else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Custom \(customTunings.count + 1)" : trimmed
        let short = finalName.uppercased().prefix(14)

        let tuning = GuitarTuning(
            id: UUID(),
            name: finalName,
            shortLabel: String(short),
            category: .custom,
            strings: strings,
            isChromatic: false,
            isCustom: true
        )
        customTunings.insert(tuning, at: 0)
        store.saveCustomTunings(customTunings)
        selectTuning(tuning)
    }

    func deleteCustomTuning(id: UUID) {
        customTunings.removeAll { $0.id == id }
        store.saveCustomTunings(customTunings)
        if activeTuning.id == id {
            activeTuning = TuningLibrary.standard
        }
    }

    func togglePegLock(_ stringIndex: Int) {
        guard !isChromaticMode, stringIndex >= 0, stringIndex < effectiveStrings.count else { return }

        if case .locked(let current) = detectionMode, current == stringIndex {
            detectionMode = .auto
        } else {
            detectionMode = .locked(stringIndex)
            activeStringIndex = stringIndex
            let note = effectiveStrings[stringIndex]
            updateDisplayedNote(note)
            telemetry.mutate { state in
                state.activeStringIndex = stringIndex
            }
        }

        inTuneHoldStartTime = nil
        hasTriggeredLockForCurrentPluck = false

        if hapticsEnabled {
            selectionHaptic.selectionChanged()
        }
    }

    func setAutoMode() {
        guard detectionMode != .auto else { return }
        detectionMode = .auto
        inTuneHoldStartTime = nil
        hasTriggeredLockForCurrentPluck = false
        if hapticsEnabled {
            selectionHaptic.selectionChanged()
        }
    }

    func resetSessionLocks() {
        sessionLockedStrings.removeAll()
        if hapticsEnabled {
            selectionHaptic.selectionChanged()
        }
    }

    /// Plays a synthesized plucked reference pitch for the requested headstock string and visually excites its laser filament.
    func playReferenceTone(forStringIndex index: Int) {
        guard !isChromaticMode, index >= 0, index < effectiveStrings.count else { return }
        let note = effectiveStrings[index]
        let freq = note.frequency(a4Reference: a4Reference)

        pitchEngine.playReferencePluck(frequency: freq)
        let now = CACurrentMediaTime()
        referenceToneActiveUntil = now + 1.65
        lastSignalTimestamp = now

        activeStringIndex = index
        updateDisplayedNote(note)
        displayFrequencyText = NoteMath.formatFrequency(freq)
        displayCentsText = " 00c"
        tuningCue = .referenceTone(note.shortName)
        isInTuneVisual = true
        isSignalActive = true

        telemetry.mutate { state in
            state.activeStringIndex = index
            state.targetCents = 0
            state.smoothedCents = 0
            state.isLockedInTune = true
            state.isSignalActive = true
            state.liveRMS = 0.14
            state.smoothedRMS = 0.14
            state.lastSignalTimestamp = now
            state.setStringAmplitude(0.88, at: index)
        }

        wakeAnimationLoop()
        scheduleReferenceToneReturnToIdle()

        if hapticsEnabled {
            lockHaptic.impactOccurred(intensity: 0.7)
        }
    }

    /// Plays a standalone note preview (used inside Tuning Picker / Scale Builder / Custom Editor sheets).
    func previewReferenceNote(_ note: Note) {
        let freq = note.frequency(a4Reference: a4Reference)
        referenceToneActiveUntil = CACurrentMediaTime() + 1.65
        pitchEngine.playReferencePluck(frequency: freq)
    }

    /// Gently arpeggiates a 6-string voicing inside the Scale Builder sheet.
    func previewVoicingArpeggio(_ notes: [Note]) {
        let newTask = Task { [weak self] in
            guard let self else { return }
            for note in notes {
                if Task.isCancelled { return }
                self.previewReferenceNote(note)
                try? await Task.sleep(for: .milliseconds(210))
            }
        }
        lifecycleTasks.withLock { tasks in
            tasks.arpeggioTask?.cancel()
            tasks.arpeggioTask = newTask
        }
    }

    // MARK: - Real-Time Pitch Routing (Throttled ~19 Hz)

    private func processAudioSample(_ sample: PitchSample) {
        let now = sample.timestamp

        // While playing our own speaker reference pluck, keep visuals alive without self-triggering
        if now < referenceToneActiveUntil {
            return
        }

        guard let detectedHz = sample.frequency, sample.isFreshPitch else {
            // Signal below noise gate or low confidence: transition calmly to idle after short hold
            if now - lastSignalTimestamp > 0.45 {
                transitionToSilence(now: now)
            }
            return
        }

        lastSignalTimestamp = now

        // Determine target string / note and signed cents offset
        let resolvedNote: Note
        let signedCents: Double
        let resolvedStringIndex: Int?

        if isChromaticMode {
            let chromatic = NoteMath.nearestChromaticNote(forFrequency: detectedHz, a4Reference: a4Reference)
            resolvedNote = chromatic.note
            signedCents = chromatic.cents
            resolvedStringIndex = nil
        } else {
            let strings = effectiveStrings
            let targetIndex: Int

            switch detectionMode {
            case .locked(let lockedIdx) where lockedIdx >= 0 && lockedIdx < strings.count:
                targetIndex = lockedIdx
            default:
                targetIndex = selectAutonomousStringIndex(
                    detectedHz: detectedHz,
                    strings: strings,
                    now: now
                )
            }

            resolvedStringIndex = targetIndex
            resolvedNote = strings[targetIndex]
            let targetHz = resolvedNote.frequency(a4Reference: a4Reference)
            signedCents = NoteMath.centsOffset(detectedFrequency: detectedHz, targetFrequency: targetHz)
        }

        let clampedCents = min(max(signedCents, -50.0), 50.0)
        let absCents = abs(signedCents)
        let inVisualLockBand = absCents <= 3.0

        // Write high-frequency telemetry directly to lock-protected Canvas buffer (zero @Published churn)
        telemetry.mutate { state in
            state.targetCents = clampedCents
            state.activeStringIndex = resolvedStringIndex
            state.isSignalActive = true
            state.isLockedInTune = inVisualLockBand
            state.lastSignalTimestamp = now
            state.appendTrailPoint(timestamp: now, cents: clampedCents, isLocked: inVisualLockBand)
        }

        // Update discrete @Published properties ONLY when their discrete values actually change
        if !isSignalActive { isSignalActive = true }
        if activeStringIndex != resolvedStringIndex {
            activeStringIndex = resolvedStringIndex
            inTuneHoldStartTime = nil
            hasTriggeredLockForCurrentPluck = false
        }
        updateDisplayedNote(resolvedNote)

        let formattedHz = NoteMath.formatFrequency(detectedHz)
        if displayFrequencyText != formattedHz {
            displayFrequencyText = formattedHz
        }
        let formattedCents = NoteMath.formatCents(signedCents)
        if displayCentsText != formattedCents {
            displayCentsText = formattedCents
        }
        if isInTuneVisual != inVisualLockBand {
            isInTuneVisual = inVisualLockBand
        }

        let newCue: TuningCue
        if inVisualLockBand {
            newCue = .locked
        } else if signedCents < 0 {
            newCue = .tuneUp
        } else {
            newCue = .tuneDown
        }
        if tuningCue != newCue {
            tuningCue = newCue
        }

        // Session Lock Halo check: within ±2 cents continuously for 250 ms
        evaluateSessionLock(
            stringIndex: resolvedStringIndex,
            note: resolvedNote,
            absCents: absCents,
            targetFrequency: resolvedNote.frequency(a4Reference: a4Reference),
            now: now
        )

        wakeAnimationLoop()
    }

    private func selectAutonomousStringIndex(
        detectedHz: Double,
        strings: [Note],
        now: CFTimeInterval
    ) -> Int {
        var bestIdx = 0
        var bestAbsCents = Double.infinity

        for (idx, note) in strings.enumerated() {
            let targetHz = note.frequency(a4Reference: a4Reference)
            let dist = abs(NoteMath.centsOffset(detectedFrequency: detectedHz, targetFrequency: targetHz))
            if dist < bestAbsCents {
                bestAbsCents = dist
                bestIdx = idx
            }
        }

        guard let currentIdx = activeStringIndex, currentIdx >= 0, currentIdx < strings.count else {
            pendingStringIndex = nil
            return bestIdx
        }

        if bestIdx == currentIdx {
            pendingStringIndex = nil
            return currentIdx
        }

        let currentHz = strings[currentIdx].frequency(a4Reference: a4Reference)
        let currentAbsCents = abs(NoteMath.centsOffset(detectedFrequency: detectedHz, targetFrequency: currentHz))

        // Immediate switch when candidate has a decisive > 40 cents margin advantage
        if (currentAbsCents - bestAbsCents) > immediateMarginAdvantageCents {
            pendingStringIndex = nil
            return bestIdx
        }

        // Otherwise require ~100 ms continuous candidate preference to eliminate midway flicker
        if pendingStringIndex == bestIdx {
            if (now - pendingSwitchStartTime) >= hysteresisHoldDuration {
                pendingStringIndex = nil
                return bestIdx
            }
        } else {
            pendingStringIndex = bestIdx
            pendingSwitchStartTime = now
        }

        return currentIdx
    }

    private func evaluateSessionLock(
        stringIndex: Int?,
        note: Note,
        absCents: Double,
        targetFrequency: Double,
        now: CFTimeInterval
    ) {
        guard let stringIndex else { return }

        if absCents <= 2.0 {
            if let holdStart = inTuneHoldStartTime {
                if !hasTriggeredLockForCurrentPluck && (now - holdStart) >= 0.25 {
                    hasTriggeredLockForCurrentPluck = true
                    if !sessionLockedStrings.contains(stringIndex) {
                        sessionLockedStrings.insert(stringIndex)
                    }
                    if hapticsEnabled {
                        lockHaptic.impactOccurred(intensity: 0.9)
                    }
                    if inTuneChimeEnabled {
                        pitchEngine.playInTuneChime(frequency: targetFrequency)
                    }
                    if UIAccessibility.isVoiceOverRunning {
                        UIAccessibility.post(
                            notification: .announcement,
                            argument: "String \(6 - stringIndex), \(note.shortName), locked in tune."
                        )
                    }
                }
            } else {
                inTuneHoldStartTime = now
            }
        } else if absCents > 3.5 {
            inTuneHoldStartTime = nil
            hasTriggeredLockForCurrentPluck = false
        }
    }

    private func transitionToSilence(now: CFTimeInterval) {
        let alreadyIdle = !isSignalActive && tuningCue == .idle
        inTuneHoldStartTime = nil
        hasTriggeredLockForCurrentPluck = false
        pendingStringIndex = nil

        if !alreadyIdle {
            telemetry.mutate { state in
                state.isSignalActive = false
                state.isLockedInTune = false
                state.targetCents = 0
                state.liveRMS = 0
            }

            if isSignalActive { isSignalActive = false }
            if isInTuneVisual { isInTuneVisual = false }
            if tuningCue != .idle { tuningCue = .idle }
            if displayFrequencyText != "---.- HZ" { displayFrequencyText = "---.- HZ" }
            if displayCentsText != " --c" { displayCentsText = " --c" }

            if case .locked(let lockedIdx) = detectionMode,
               lockedIdx >= 0, lockedIdx < effectiveStrings.count {
                updateDisplayedNote(effectiveStrings[lockedIdx])
            } else {
                if displayNoteLetter != "—" { displayNoteLetter = "—" }
                if !displayAccidental.isEmpty { displayAccidental = "" }
                if !displayOctave.isEmpty { displayOctave = "" }
                if activeStringIndex != nil { activeStringIndex = nil }
            }
        }

        // Ensure idle GPU sleep monitor is running (never cancel an active monitor!)
        ensureIdleSleepMonitorRunning()
    }

    private func wakeAnimationLoop() {
        if !isAnimating {
            isAnimating = true
        }
        ensureIdleSleepMonitorRunning()
    }

    private func scheduleReferenceToneReturnToIdle() {
        let fadeTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1660))
            guard let self, !Task.isCancelled else { return }
            let now = CACurrentMediaTime()
            if now >= self.referenceToneActiveUntil {
                self.transitionToSilence(now: now)
            }
        }
        lifecycleTasks.withLock { tasks in
            tasks.referenceFadeTask?.cancel()
            tasks.referenceFadeTask = fadeTask
        }
    }

    /// Starts a single lightweight monitor that pauses `TimelineView` (`isAnimating = false`)
    /// as soon as needle damping, laser string oscillation, and the 1.5s oscilloscope trail reach stillness.
    private func ensureIdleSleepMonitorRunning() {
        let alreadyActive = lifecycleTasks.withLock { tasks -> Bool in
            if let existing = tasks.idleSleepTask, !existing.isCancelled {
                return true
            }
            return false
        }
        if alreadyActive { return }

        let monitor = Task { [weak self] in
            defer {
                self?.lifecycleTasks.withLock { $0.idleSleepTask = nil }
            }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(260))
                guard let self, !Task.isCancelled else { return }
                let now = CACurrentMediaTime()

                // Safety net: if a signal vanished without another audio callback, transition cleanly to silence
                if self.isSignalActive && now >= self.referenceToneActiveUntil && (now - self.lastSignalTimestamp) > 0.50 {
                    self.transitionToSilence(now: now)
                }

                let hasEnergy = self.telemetry.read { state -> Bool in
                    let age = state.lastSignalTimestamp > 0 ? (now - state.lastSignalTimestamp) : 999.0
                    let trailAlive = state.trailCount > 0 && age < (RenderTelemetryState.trailWindowSeconds + 0.15)
                    let maxAmp = max(
                        max(state.stringAmp0, state.stringAmp1),
                        max(max(state.stringAmp2, state.stringAmp3), max(state.stringAmp4, state.stringAmp5))
                    )
                    return state.isSignalActive || maxAmp > 0.004 || trailAlive || abs(state.smoothedCents) > 0.2
                }
                if !hasEnergy && now >= self.referenceToneActiveUntil {
                    if self.isAnimating {
                        self.isAnimating = false
                    }
                    return
                }
            }
        }
        lifecycleTasks.withLock { $0.idleSleepTask = monitor }
    }

    private func updateDisplayedNote(_ note: Note) {
        if displayNoteLetter != note.letter { displayNoteLetter = note.letter }
        if displayAccidental != note.accidental { displayAccidental = note.accidental }
        let oct = "\(note.octave)"
        if displayOctave != oct { displayOctave = oct }
    }

    private func resetSessionTracking() {
        sessionLockedStrings.removeAll()
        detectionMode = .auto
        activeStringIndex = nil
        pendingStringIndex = nil
        inTuneHoldStartTime = nil
        hasTriggeredLockForCurrentPluck = false
        telemetry.mutate { state in
            state.activeStringIndex = nil
            state.clearTrail()
        }
    }

    private func persistPreferences() {
        let prefs = TunerPreferences(
            a4Reference: a4Reference,
            capoFret: capoFret,
            hapticsEnabled: hapticsEnabled,
            inTuneChimeEnabled: inTuneChimeEnabled,
            headstockStyle: headstockStyle,
            glowIntensity: glowIntensity,
            activeTuning: activeTuning
        )
        store.savePreferences(prefs)
    }
}
