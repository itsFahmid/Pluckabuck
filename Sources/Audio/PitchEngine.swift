import AVFoundation
import Foundation
import os
import QuartzCore

/// Snapshot sent from the audio tap at the throttled (~19 Hz) YIN cadence or on silence transitions.
struct PitchSample: Sendable {
    let frequency: Double?
    let rms: Float
    let confidence: Double
    let timestamp: CFTimeInterval
    let isFreshPitch: Bool
}

/// Single timestamped sample in the 1.5-second vernier oscilloscope pitch-stability trail.
struct PitchTrailPoint: Sendable {
    var timestamp: CFTimeInterval
    var cents: Double
    var isLocked: Bool
}

/// Fixed-size, lock-protected telemetry read directly by 60fps SwiftUI `Canvas` views.
/// Avoids `@Published` 60fps view invalidation completely.
struct RenderTelemetryState: Sendable {
    var targetCents: Double = 0
    var smoothedCents: Double = 0
    var liveRMS: Double = 0
    var smoothedRMS: Double = 0
    var activeStringIndex: Int? = nil
    var isSignalActive: Bool = false
    var isLockedInTune: Bool = false
    var lastSignalTimestamp: CFTimeInterval = 0
    var lastCanvasTickTimestamp: CFTimeInterval = 0

    // Per-string physically damped standing-wave amplitudes & phases (String 6 = .0 .. String 1 = .5)
    var stringAmp0: Double = 0
    var stringAmp1: Double = 0
    var stringAmp2: Double = 0
    var stringAmp3: Double = 0
    var stringAmp4: Double = 0
    var stringAmp5: Double = 0

    var stringPhase0: Double = 0
    var stringPhase1: Double = 0
    var stringPhase2: Double = 0
    var stringPhase3: Double = 0
    var stringPhase4: Double = 0
    var stringPhase5: Double = 0

    // Pre-allocated 96-slot circular buffer for the 1.5s neon oscilloscope stability trail
    var trailPoints: [PitchTrailPoint]
    var trailHead: Int = 0
    var trailCount: Int = 0

    static let trailCapacity = 96
    static let trailWindowSeconds: CFTimeInterval = 1.5

    init() {
        self.trailPoints = Array(
            repeating: PitchTrailPoint(timestamp: 0, cents: 0, isLocked: false),
            count: Self.trailCapacity
        )
    }

    func stringAmplitude(at index: Int) -> Double {
        switch index {
        case 0: return stringAmp0
        case 1: return stringAmp1
        case 2: return stringAmp2
        case 3: return stringAmp3
        case 4: return stringAmp4
        case 5: return stringAmp5
        default: return 0
        }
    }

    mutating func setStringAmplitude(_ value: Double, at index: Int) {
        switch index {
        case 0: stringAmp0 = value
        case 1: stringAmp1 = value
        case 2: stringAmp2 = value
        case 3: stringAmp3 = value
        case 4: stringAmp4 = value
        case 5: stringAmp5 = value
        default: break
        }
    }

    func stringPhase(at index: Int) -> Double {
        switch index {
        case 0: return stringPhase0
        case 1: return stringPhase1
        case 2: return stringPhase2
        case 3: return stringPhase3
        case 4: return stringPhase4
        case 5: return stringPhase5
        default: return 0
        }
    }

    mutating func setStringPhase(_ value: Double, at index: Int) {
        switch index {
        case 0: stringPhase0 = value
        case 1: stringPhase1 = value
        case 2: stringPhase2 = value
        case 3: stringPhase3 = value
        case 4: stringPhase4 = value
        case 5: stringPhase5 = value
        default: break
        }
    }

    mutating func appendTrailPoint(timestamp: CFTimeInterval, cents: Double, isLocked: Bool) {
        trailPoints[trailHead] = PitchTrailPoint(timestamp: timestamp, cents: cents, isLocked: isLocked)
        trailHead = (trailHead + 1) % Self.trailCapacity
        if trailCount < Self.trailCapacity {
            trailCount += 1
        }
    }

    mutating func clearTrail() {
        trailHead = 0
        trailCount = 0
    }
}

/// Thread-safe telemetry box shared between `TunerViewModel` (updates at ~19 Hz / RMS updates)
/// and SwiftUI `Canvas` render passes (60fps reads + physical spring/wave stepping).
final class TunerTelemetryBuffer: @unchecked Sendable {
    private let lock = OSAllocatedUnfairLock(initialState: RenderTelemetryState())

    func read<T>(_ body: (RenderTelemetryState) -> T) -> T {
        lock.withLock(body)
    }

    func mutate<T>(_ body: (inout RenderTelemetryState) -> T) -> T {
        lock.withLock(body)
    }

    /// Advances needle damping and per-string sympathetic oscillation smoothly on each `TimelineView` tick.
    /// Returns a snapshot for direct `Canvas` rendering and `true` if any visible energy remains active.
    func stepAndSnapshot(now: CFTimeInterval) -> (state: RenderTelemetryState, hasActiveEnergy: Bool) {
        lock.withLock { state in
            // Multiple Canvas views on the same display frame share one physics step per vsync
            if state.lastCanvasTickTimestamp > 0 && (now - state.lastCanvasTickTimestamp) < 0.004 {
                let timeSinceSignal = state.lastSignalTimestamp > 0 ? (now - state.lastSignalTimestamp) : 999.0
                let trailAlive = state.trailCount > 0 && timeSinceSignal < (RenderTelemetryState.trailWindowSeconds + 0.12)
                let maxAmp = max(
                    max(state.stringAmp0, state.stringAmp1),
                    max(max(state.stringAmp2, state.stringAmp3), max(state.stringAmp4, state.stringAmp5))
                )
                let hasEnergy = state.isSignalActive || maxAmp > 0.004 || trailAlive || abs(state.smoothedCents) > 0.15
                return (state, hasEnergy)
            }

            let dt: Double
            if state.lastCanvasTickTimestamp > 0 {
                dt = min(max(now - state.lastCanvasTickTimestamp, 0.001), 0.05)
            } else {
                dt = 1.0 / 60.0
            }
            state.lastCanvasTickTimestamp = now

            // Exponential critically-damped needle smoothing
            let needleAlpha = 1.0 - exp(-dt * 15.0)
            let desiredCents = state.isSignalActive ? state.targetCents : 0.0
            state.smoothedCents += (desiredCents - state.smoothedCents) * needleAlpha

            // Smooth RMS envelope
            let rmsAlpha = 1.0 - exp(-dt * (state.liveRMS > state.smoothedRMS ? 24.0 : 8.5))
            state.smoothedRMS += (state.liveRMS - state.smoothedRMS) * rmsAlpha

            // Per-string sympathetic laser wave physics:
            // Active string tracks normalized RMS; inactive strings damp smoothly to stillness.
            let targetWaveAmp = state.isSignalActive
                ? min(1.0, pow(min(1.0, state.smoothedRMS * 8.5), 0.65))
                : 0.0

            // Subtle distinct harmonic visual frequencies per string (bass slower, treble faster)
            let waveSpeeds: (Double, Double, Double, Double, Double, Double) = (26.0, 31.0, 36.0, 42.0, 48.0, 54.0)
            var maxStringEnergy = 0.0

            for idx in 0..<6 {
                let currentAmp = state.stringAmplitude(at: idx)
                let goal = (state.activeStringIndex == idx && state.isSignalActive) ? targetWaveAmp : 0.0
                let rate = goal > currentAmp ? 22.0 : 4.2
                let nextAmp = currentAmp + (goal - currentAmp) * (1.0 - exp(-dt * rate))
                let clampedAmp = nextAmp < 0.003 ? 0.0 : nextAmp
                state.setStringAmplitude(clampedAmp, at: idx)
                if clampedAmp > maxStringEnergy {
                    maxStringEnergy = clampedAmp
                }

                if clampedAmp > 0 {
                    let speed: Double
                    switch idx {
                    case 0: speed = waveSpeeds.0
                    case 1: speed = waveSpeeds.1
                    case 2: speed = waveSpeeds.2
                    case 3: speed = waveSpeeds.3
                    case 4: speed = waveSpeeds.4
                    default: speed = waveSpeeds.5
                    }
                    var phase = state.stringPhase(at: idx) + dt * speed
                    if phase > Double.pi * 200.0 {
                        phase.formTruncatingRemainder(dividingBy: Double.pi * 2.0)
                    }
                    state.setStringPhase(phase, at: idx)
                }
            }

            let timeSinceSignal = state.lastSignalTimestamp > 0 ? (now - state.lastSignalTimestamp) : 999.0
            let trailAlive = state.trailCount > 0 && timeSinceSignal < (RenderTelemetryState.trailWindowSeconds + 0.12)
            let needleMoving = abs(state.smoothedCents) > 0.15
            let hasEnergy = state.isSignalActive || maxStringEnergy > 0.004 || trailAlive || needleMoving

            if !trailAlive && !state.isSignalActive && state.trailCount > 0 {
                state.clearTrail()
            }

            return (state, hasEnergy)
        }
    }
}

enum PitchEngineError: Error, LocalizedError, Sendable {
    case permissionDenied
    case invalidInputFormat
    case engineStartFailed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone access is required to listen to your guitar."
        case .invalidInputFormat:
            return "No active audio input channel was detected."
        case .engineStartFailed(let reason):
            return "Audio engine failed to start: \(reason)"
        }
    }
}

/// Real-time audio orchestrator combining `AVAudioSession`, `AVAudioEngine`,
/// zero-allocation `YINDetector`, and zero-asset `PluckSynthesizer`.
final class PitchEngine: @unchecked Sendable {
    private struct EngineState {
        var isRunning = false
        var suppressInputUntil: CFTimeInterval = 0
        var lastWasSignal = false
        var silenceStartedAt: CFTimeInterval = 0
        var emittedSettleSilence = true
    }

    private let stateLock = OSAllocatedUnfairLock(initialState: EngineState())
    private let lifecycleLock = NSRecursiveLock()
    private let lifecycleQueue = DispatchQueue(label: "com.pluckabuck.audio.lifecycle", qos: .userInitiated)
    private let handlerLock = OSAllocatedUnfairLock<(@Sendable (PitchSample) -> Void)?>(initialState: nil)
    private let telemetry: TunerTelemetryBuffer

    private var audioEngine: AVAudioEngine?
    private var yinDetector: YINDetector?
    private var pluckSynth: PluckSynthesizer?
    private var sourceNode: AVAudioSourceNode?
    private var interruptionObserver: NSObjectProtocol?
    private var routeChangeObserver: NSObjectProtocol?

    init(
        telemetry: TunerTelemetryBuffer,
        onPitchSample: (@Sendable (PitchSample) -> Void)? = nil
    ) {
        self.telemetry = telemetry
        self.handlerLock.withLock { $0 = onPitchSample }
    }

    func setSampleHandler(_ handler: @escaping @Sendable (PitchSample) -> Void) {
        handlerLock.withLock { $0 = handler }
    }

    deinit {
        stop()
    }

    /// Requests iOS 17+ microphone permission if needed.
    static func requestMicrophonePermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        case .undetermined:
            return await AVAudioApplication.requestRecordPermission()
        @unknown default:
            return false
        }
    }

    enum MicPermissionStatus: Equatable, Sendable {
        case undetermined
        case denied
        case granted
    }

    static var currentPermissionStatus: MicPermissionStatus {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return .granted
        case .denied:
            return .denied
        case .undetermined:
            return .undetermined
        @unknown default:
            return .undetermined
        }
    }

    /// Configures `AVAudioSession` in `.measurement` mode and starts zero-allocation pitch capture + reference synth.
    func start() throws {
        lifecycleLock.lock()
        defer { lifecycleLock.unlock() }

        let alreadyRunning = stateLock.withLock { $0.isRunning }
        if alreadyRunning { return }

        guard AVAudioApplication.shared.recordPermission == .granted else {
            throw PitchEngineError.permissionDenied
        }

        let session = AVAudioSession.sharedInstance()
        do {
            // Mandatory `.measurement` mode disables voice-processing AGC/high-pass filters
            // that distort or suppress sustained acoustic guitar fundamentals.
            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.defaultToSpeaker, .mixWithOthers]
            )
            try session.setPreferredSampleRate(48_000.0)
            try session.setPreferredIOBufferDuration(1024.0 / 48_000.0)
            try session.setActive(true)
        } catch {
            throw PitchEngineError.engineStartFailed(error.localizedDescription)
        }

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let inputFormat = inputNode.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0, inputFormat.channelCount > 0 else {
            throw PitchEngineError.invalidInputFormat
        }

        // Pre-allocate DSP and synthesizer once for the current hardware sample rate
        let detector = YINDetector(sampleRate: inputFormat.sampleRate)
        let outputFormat = engine.mainMixerNode.outputFormat(forBus: 0)
        let synthRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : inputFormat.sampleRate
        let synthFormat = AVAudioFormat(standardFormatWithSampleRate: synthRate, channels: 1) ?? outputFormat
        let synth = PluckSynthesizer(sampleRate: synthFormat.sampleRate)
        let synthNode = synth.makeSourceNode(format: synthFormat)

        engine.attach(synthNode)
        engine.connect(synthNode, to: engine.mainMixerNode, format: synthFormat)

        let telemetryRef = self.telemetry
        let handlerLockRef = self.handlerLock
        let lockRef = self.stateLock

        // Install 1024-frame real-time input tap: ZERO heap allocations inside callback
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { buffer, _ in
            let frameLength = Int(buffer.frameLength)
            guard frameLength > 0, let channelData = buffer.floatChannelData else { return }

            let now = CACurrentMediaTime()
            let suppressed = lockRef.withLock { now < $0.suppressInputUntil }
            if suppressed {
                return
            }

            let result = detector.process(samples: channelData[0], count: frameLength)

            // Update live RMS directly inside the lock-protected render buffer (no @Published churn)
            telemetryRef.mutate { state in
                state.liveRMS = Double(result.rms)
            }

            if result.didEvaluatePitch {
                let hasPitch = (result.frequency != nil)
                lockRef.withLock { st in
                    st.lastWasSignal = hasPitch
                    if hasPitch {
                        st.silenceStartedAt = 0
                        st.emittedSettleSilence = false
                    } else if st.silenceStartedAt == 0 {
                        st.silenceStartedAt = now
                        st.emittedSettleSilence = false
                    }
                }
                if let callback = handlerLockRef.withLock({ $0 }) {
                    callback(
                        PitchSample(
                            frequency: result.frequency,
                            rms: result.rms,
                            confidence: result.confidence,
                            timestamp: now,
                            isFreshPitch: true
                        )
                    )
                }
            } else if result.rms < detector.noiseGateRMS {
                // Emit AT MOST TWO callbacks on silence:
                // 1) immediate active -> silent edge, and
                // 2) one settle pulse after 0.50s (past ViewModel's 0.45s hold),
                // then STOP waking @MainActor completely while silent so idle CPU & GPU drop to 0%.
                let shouldEmitSilence = lockRef.withLock { st -> Bool in
                    if st.lastWasSignal {
                        st.lastWasSignal = false
                        st.silenceStartedAt = now
                        st.emittedSettleSilence = false
                        return true
                    }
                    if !st.emittedSettleSilence && st.silenceStartedAt > 0 && (now - st.silenceStartedAt) >= 0.50 {
                        st.emittedSettleSilence = true
                        return true
                    }
                    return false
                }
                if shouldEmitSilence, let callback = handlerLockRef.withLock({ $0 }) {
                    callback(
                        PitchSample(
                            frequency: nil,
                            rms: result.rms,
                            confidence: 0,
                            timestamp: now,
                            isFreshPitch: false
                        )
                    )
                }
            }
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            inputNode.removeTap(onBus: 0)
            throw PitchEngineError.engineStartFailed(error.localizedDescription)
        }

        self.audioEngine = engine
        self.yinDetector = detector
        self.pluckSynth = synth
        self.sourceNode = synthNode

        stateLock.withLock {
            $0.isRunning = true
            $0.lastWasSignal = false
            $0.silenceStartedAt = 0
            $0.emittedSettleSilence = true
            $0.suppressInputUntil = 0
        }

        registerSessionObservers()
    }

    /// Immediately stops `AVAudioEngine`, removes the tap, and releases audio hardware for battery hygiene.
    func stop() {
        lifecycleLock.lock()
        defer { lifecycleLock.unlock() }

        unregisterSessionObservers()

        if let engine = audioEngine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            engine.reset()
        }
        audioEngine = nil
        sourceNode = nil
        yinDetector = nil
        pluckSynth = nil

        stateLock.withLock {
            $0.isRunning = false
            $0.lastWasSignal = false
            $0.silenceStartedAt = 0
            $0.emittedSettleSilence = true
        }

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Plays a zero-asset Karplus-Strong plucked reference pitch out the speaker.
    /// Suppresses microphone feedback across the full 1.65s pluck decay so speaker output never self-triggers.
    func playReferencePluck(frequency: Double) {
        let now = CACurrentMediaTime()
        stateLock.withLock {
            $0.suppressInputUntil = now + 1.65
            $0.lastWasSignal = false
            $0.silenceStartedAt = now + 1.65
            $0.emittedSettleSilence = false
        }
        lifecycleLock.lock()
        let synth = pluckSynth
        lifecycleLock.unlock()
        synth?.triggerPluck(frequency: frequency)
    }

    /// Plays a delicate crystalline in-tune lock chime out the speaker.
    func playInTuneChime(frequency: Double) {
        let now = CACurrentMediaTime()
        stateLock.withLock {
            $0.suppressInputUntil = max($0.suppressInputUntil, now + 0.25)
        }
        lifecycleLock.lock()
        let synth = pluckSynth
        lifecycleLock.unlock()
        synth?.triggerInTuneChime(frequency: frequency)
    }

    // MARK: - Audio Session Notifications

    private func registerSessionObservers() {
        unregisterSessionObservers()
        let center = NotificationCenter.default

        interruptionObserver = center.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: nil
        ) { [weak self] notification in
            guard let self,
                  let info = notification.userInfo,
                  let rawType = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: rawType) else {
                return
            }
            let rawOptions = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0

            self.lifecycleQueue.async { [weak self] in
                guard let self else { return }
                self.lifecycleLock.lock()
                defer { self.lifecycleLock.unlock() }
                switch type {
                case .began:
                    self.audioEngine?.pause()
                case .ended:
                    let options = AVAudioSession.InterruptionOptions(rawValue: rawOptions)
                    if options.contains(.shouldResume), self.stateLock.withLock({ $0.isRunning }) {
                        try? AVAudioSession.sharedInstance().setActive(true)
                        try? self.audioEngine?.start()
                    }
                @unknown default:
                    break
                }
            }
        }

        routeChangeObserver = center.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: nil
        ) { [weak self] notification in
            guard let self,
                  let info = notification.userInfo,
                  let rawReason = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let reason = AVAudioSession.RouteChangeReason(rawValue: rawReason) else {
                return
            }

            if reason == .newDeviceAvailable || reason == .oldDeviceUnavailable {
                self.lifecycleQueue.async { [weak self] in
                    guard let self else { return }
                    self.lifecycleLock.lock()
                    defer { self.lifecycleLock.unlock() }
                    let wasRunning = self.stateLock.withLock { $0.isRunning }
                    if wasRunning {
                        self.stop()
                        try? self.start()
                    }
                }
            }
        }
    }

    private func unregisterSessionObservers() {
        let center = NotificationCenter.default
        if let obs = interruptionObserver {
            center.removeObserver(obs)
            interruptionObserver = nil
        }
        if let obs = routeChangeObserver {
            center.removeObserver(obs)
            routeChangeObserver = nil
        }
    }
}
