# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Stack

Swift 5.9+, SwiftUI, Accelerate (`vDSP`), AVFoundation (`AVAudioEngine`, `AVAudioSourceNode`, `AVAudioSession`), XcodeGen (`project.yml`), targeting iOS 17.0+ portrait-only iPhone, compiled and tested via GitHub Actions on `macos-latest` into an unsigned sideloadable `.ipa` (`Pluckabuck.ipa`).

## Users

Acoustic and electric guitarists tuning in dim practice rooms, bedrooms, studios, and live stages who sideload an unsigned iOS `.ipa` for a fast, distraction-free personal tuning instrument.

## Product Purpose

Deliver a flagship, ultra-lightweight native iOS guitar tuner that combines studio-grade sub-cent pitch accuracy with near-zero idle CPU/RAM/battery drain and immediate visual feedback on an interactive on-screen guitar headstock. Success means a guitarist can open Pluckabuck in a dark room, pluck any string hands-free, see the exact string illuminate and settle within ±2–3 cents, and verify all 6 strings tuned at a glance without ads, tabs, or visual lag.

## Positioning

Pairs real-time zero-allocation `vDSP` YIN pitch detection (with 4x decimation and harmonic octave-error immunity) and synthesized zero-asset Karplus-Strong reference plucks with an OLED-native holographic wireframe headstock whose live sympathetic laser strings oscillate with physical amplitude and lock session-tuned halos per peg—rejecting skeuomorphic brown wood, cluttered tab bars, and ad-supported tuner bloat.

## Operating Context

- Used hands-free while holding an acoustic or electric guitar, often at arm's length on a music stand, lap, or dark stage floor.
- High ambient darkness (OLED phones), requiring luminous contrast without eye-blinding white backgrounds.
- Acoustic guitars produce strong 2nd/3rd harmonics that trip naive pitch detectors; electric guitars may be tuned unplugged at low amplitude or through an amp.
- Single-screen portrait posture with occasional one-thumb taps to lock a string, long-press/double-tap to hear a reference pluck, or open a native bottom sheet for alternate tunings, scale voicings, or calibration.
- Built on Windows and compiled/tested automatically via GitHub Actions (`macos-latest`) producing a downloadable unsigned `.ipa` artifact.

## Capabilities and Constraints

- **Audio & DSP:** `AVAudioSession` (`.playAndRecord`, `.measurement`, `[.defaultToSpeaker, .mixWithOthers]`), zero-allocation pre-allocated buffers in the real-time audio tap, 2nd-order Butterworth low-pass (~2.5 kHz) + 4x decimation into a 1024-sample ring buffer, early-exit RMS noise gate, bounded YIN (55 Hz A1–1100 Hz C#6) with parabolic interpolation and octave guard, throttled to ~18–20 Hz, plus zero-asset `AVAudioSourceNode` Karplus-Strong / damped harmonic reference pluck synthesis.
- **Tuning & Music Theory:** Autonomous closest-string detection with hysteresis (~100 ms / >40 cents advantage), Chromatic mode, built-in presets (Standard & Drop, Open Major, Open Minor, Alternate/Modal), algorithmic 6-string any-scale open voicing generator (`C`–`B` × `Major`, `Minor`, `Major 7`, `Minor 7`, `Sus4`, `Dorian`, `Mixolydian`), custom 6-string editor persisted via `UserDefaults` (`Codable`), Capo (0–12 frets), A4 calibration (415–465 Hz, default 440 Hz).
- **Performance & Battery:** Strict separation of cached static wireframe layer (`.drawingGroup()`) and demand-driven 60fps `TimelineView` dynamic `Canvas` (paused at 0% GPU when silent/damped); lock-protected (`OSAllocatedUnfairLock`) high-frequency telemetry read directly by `Canvas` so `@Published` mutates only on discrete state transitions; immediate `AVAudioEngine` stop and idle timer restore on `.background`/`.inactive`.
- **Device Scope:** iPhone portrait-only (iOS 17.0+), responsive across iPhone SE, standard 6.1", and Pro Max 6.7"/6.9" via proportional `GeometryReader` coordinates.
- **Verification Constraint:** Local authoring runs on Windows (no macOS/Xcode/Simulator locally); compilation, unit test verification (`YINDetectorTests` within ±1.5 cents including harmonic-rich waves), and `.ipa` packaging execute in GitHub Actions `macos-latest`.
- **Open/Undecided:** Custom Apple signing team / App Store distribution (intentionally unsigned `.ipa` for sideloading).

## Brand Commitments

- **Product Name:** Pluckabuck (bundle ID `com.pluckabuck.tuner`, executable/artifact `Pluckabuck.ipa`).
- **Binding Visual Brief:** "Holographic Cyber-Acoustic HUD on OLED Glass" — true OLED black (`#000000`), faint cyan tactical HUD backdrop, electric cyber cyan (`#00F0FF`) glowing wireframe guitar headstock (3+3 Classic default + 6-In-Line Modern option) drawn exclusively with GPU-efficient zero-blur multi-pass additive neon stroking in SwiftUI `Canvas`, dynamic pitch color shifting from hot cyber magenta (`#FF2A85`) through cyan (`#00F0FF`) to hyper-neon emerald (`#00FF9D`) with white-hot core when locked (±3 cents), monospaced digits for Hz/cents telemetry, and cyber-obsidian (`#090B10`) native iOS bottom sheets. No woodgrain, skeuomorphic chrome, cartoon UI, tab bars, ad banners, glitch text, or live `.blur()`/`.shadow()` inside 60fps `Canvas`.

## Product Principles

1. **Zero-Lag Signal Truth:** Sub-cent DSP precision and octave-error immunity come first; visual motion reflects real acoustic physics (amplitude, pitch settling, lock duration), never canned loops.
2. **Dark-Room Legibility at Arm's Length:** Note identity, sharp/flat direction, and locked string halos must read instantaneously from a music stand in total darkness.
3. **Zero-Waste Runtime Hygiene:** Zero allocations on the audio thread, zero live blur/shadow shaders on 60fps canvases, and 0% GPU draw + engine shutdown when silent or backgrounded.
4. **Native iOS Discipline Where It Counts:** Keep the primary instrument screen a pure distraction-free HUD, and use authentic iOS sheets, haptics, Dynamic Type awareness, and 44–48pt touch targets for all controls and secondary tasks.

## Accessibility & Inclusion

- Minimum 48×48pt interactive touch targets for all 6 tuning pegs and ≥44×44pt for all header/sheet controls.
- VoiceOver accessibility labels and live announcements for active string, target pitch, cents offset, and in-tune lock status; Reduce Motion support (calm non-oscillating glow fallback for strings and simplified needle settling); color-independent directional cues (`TUNE UP` / `LOCKED` / `TUNE DOWN` + directional micro-arc chevrons) so colorblind players never rely on magenta vs. emerald alone.
