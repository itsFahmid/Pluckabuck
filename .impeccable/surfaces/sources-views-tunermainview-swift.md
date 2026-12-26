---
version: 1
slug: "sources-views-tunermainview-swift"
primary_target: "Sources/Views/TunerMainView.swift"
related_targets: ["Sources/Views/VernierMeterCanvas.swift","Sources/Views/HeadstockView.swift","Sources/Views/TuningPickerSheet.swift","Sources/Views/SettingsSheet.swift"]
---

# Surface Brief: Pluckabuck Tuner HUD

- **Scope & Mode:** Single-screen portrait native iOS guitar tuner HUD (`Sources/Views/TunerMainView.swift`) + native iOS bottom sheets (`TuningPickerSheet.swift`, `SettingsSheet.swift`). Mode: **Operate**.
- **Audience & Job:** Acoustic and electric guitarists in dim practice rooms, studios, or dark stages needing rapid, hands-free sub-cent pitch tuning and full-guitar session lock tracking.
- **Primary Task & Constraints:** Pluck any string -> autonomous detection with hysteresis -> immediate vernier + headstock peg + sympathetic laser string illumination -> session lock halo (`±2c` for `250ms` + haptic). Single-screen zero-scroll portrait layout (`10%` HUD header / `34%` vernier horizon / `56%` wireframe headstock), iPhone SE through Pro Max proportional alignment, zero `.blur()`/`.shadow()` inside 60fps `Canvas`, 0% idle GPU via paused `TimelineView`.
- **Chosen Direction (Binding Brief, seed key `f79cefa4`, code-first):** Holographic Cyber-Acoustic HUD on OLED Glass — `#000000` void canvas, static cached `#00F0FF` cyber-cyan wireframe headstock & subtle tactical reticle/scanlines, zero-blur multi-pass `.plusLighter` additive neon strokes, pitch-reactive `#FF2A85` -> `#00F0FF` -> `#00FF9D` + `#FFFFFF` core, monospaced numeric telemetry, `#090B10` cyber-obsidian native sheets.
- **Memorable Moment:** Plucking a string sends a real-time RMS-driven standing-wave laser oscillation down that exact vector string from nut to neck edge while a 1.5-second oscilloscope pitch-stability ribbon settles onto the vernier zero-diamond and snaps a double-ring emerald HUD lock reticle onto its peg with a crisp haptic tick.
- **Unresolved Decisions:** None for v1; unsigned `.ipa` verified via GitHub Actions `macos-latest`.
