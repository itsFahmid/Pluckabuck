---
name: Pluckabuck
description: Holographic Cyber-Acoustic HUD on OLED Glass — native iOS guitar tuner design system extracted from the shipped SwiftUI build.
colors:
  cyber-cyan: "#00F0FF"
  neon-emerald: "#00FF9D"
  cyber-magenta: "#FF2A85"
  electric-violet: "#8A5CFF"
  void-black: "#000000"
  obsidian-surface: "#090B10"
  obsidian-elevated: "#0F131D"
  white-core: "#FFFFFF"
typography:
  display-note:
    fontFamily: "SF Pro Rounded, -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "62px"
    fontWeight: 700
    lineHeight: 1.02
    letterSpacing: "0em"
  peg-note:
    fontFamily: "SF Pro Rounded, -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "14.5px"
    fontWeight: 700
    lineHeight: 1.0
    letterSpacing: "0em"
  telemetry:
    fontFamily: "SF Mono, ui-monospace, Menlo, monospace"
    fontSize: "13.5px"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "1.1px"
    fontFeature: '"tnum" 1'
  hud-label:
    fontFamily: "SF Mono, ui-monospace, Menlo, monospace"
    fontSize: "11px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "1.3px"
    fontFeature: '"tnum" 1'
  sheet-body:
    fontFamily: "SF Pro, -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.3
    letterSpacing: "0em"
  sheet-caption:
    fontFamily: "SF Mono, ui-monospace, Menlo, monospace"
    fontSize: "12px"
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: "0.8px"
    fontFeature: '"tnum" 1'
rounded:
  chamfer-sm: "5px"
  chamfer-md: "6px"
  chamfer-lg: "7px"
  chamfer-card: "10px"
  sheet-card: "8px"
  sheet-group: "10px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
  touch-min: "44px"
  peg-size: "48px"
components:
  hud-tuning-pill:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.white-core}"
    typography: "{typography.sheet-caption}"
    rounded: "{rounded.chamfer-lg}"
    padding: "0px 11px"
    height: "44px"
  hud-mode-chip-auto:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.cyber-cyan}"
    typography: "{typography.hud-label}"
    rounded: "{rounded.chamfer-sm}"
    padding: "0px 9px"
    height: "44px"
  hud-mode-chip-lock:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.cyber-magenta}"
    typography: "{typography.hud-label}"
    rounded: "{rounded.chamfer-sm}"
    padding: "0px 9px"
    height: "44px"
  hud-capo-badge:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.neon-emerald}"
    typography: "{typography.hud-label}"
    rounded: "{rounded.chamfer-sm}"
    padding: "0px 8px"
    height: "44px"
  hud-settings-button:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.cyber-cyan}"
    rounded: "{rounded.chamfer-md}"
    width: "44px"
    height: "44px"
  peg-node-idle:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.white-core}"
    typography: "{typography.peg-note}"
    width: "48px"
    height: "48px"
  peg-node-active:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.white-core}"
    typography: "{typography.peg-note}"
    width: "48px"
    height: "48px"
  peg-node-locked:
    backgroundColor: "{colors.obsidian-surface}"
    textColor: "{colors.neon-emerald}"
    typography: "{typography.peg-note}"
    width: "48px"
    height: "48px"
  sheet-cta-primary:
    backgroundColor: "{colors.cyber-cyan}"
    textColor: "{colors.void-black}"
    typography: "{typography.sheet-caption}"
    rounded: "{rounded.chamfer-md}"
    height: "46px"
  sheet-cta-emerald:
    backgroundColor: "{colors.neon-emerald}"
    textColor: "{colors.void-black}"
    typography: "{typography.sheet-caption}"
    rounded: "{rounded.chamfer-md}"
    height: "46px"
  sheet-row:
    backgroundColor: "{colors.obsidian-elevated}"
    textColor: "{colors.white-core}"
    typography: "{typography.sheet-body}"
    padding: "0px 12px"
    height: "44px"
  sheet-chip-selected:
    backgroundColor: "{colors.cyber-cyan}"
    textColor: "{colors.void-black}"
    typography: "{typography.sheet-caption}"
    rounded: "{rounded.chamfer-sm}"
    padding: "0px 12px"
    height: "44px"
  sheet-input:
    backgroundColor: "{colors.obsidian-elevated}"
    textColor: "{colors.white-core}"
    typography: "{typography.sheet-body}"
    rounded: "{rounded.sheet-card}"
    padding: "0px 12px"
    height: "44px"
---

# Design System: Pluckabuck

## Overview

**Creative North Star: "Holographic Cyber-Acoustic HUD on OLED Glass"**

Pluckabuck is a single-screen, portrait-only native iOS guitar tuner built to read effortlessly at arm's length in dark practice rooms, bedrooms, studios, and live stages. The primary Operate surface turns the entire iPhone OLED display into an unframed optical void (`#000000`) where glowing additive vector geometry—a calibrated vernier pitch horizon and a full-bleed wireframe guitar headstock—floats directly inside the physical screen bezel. Secondary configuration workflows (Presets, Algorithmic Scale Builder, Custom 6-string Editor, and Calibration/Display Settings) step cleanly out of the HUD into native iOS `.dark` cyber-obsidian bottom sheets (`#090B10` / `#0F131D`) with full Dynamic Type support and authentic iOS controls.

Every luminous pixel obeys physical signal truth and strict runtime hygiene. Rather than heavy Gaussian blurs, drop shadows, brown woodgrain, chrome skeuomorphism, tab bars, or canned idle animations, Pluckabuck synthesizes neon bloom with zero-blur three-pass `.plusLighter` additive stroking in SwiftUI `Canvas`, caches all static wireframes once via `.drawingGroup()`, and drives live motion from an `OSAllocatedUnfairLock`-backed telemetry buffer inside a demand-driven `TimelineView` that pauses completely to 0% GPU draw the moment acoustic energy settles.

**Key Characteristics:**
- Pure `#000000` OLED void primary instrument canvas paired with `#090B10` / `#0F131D` cyber-obsidian native iOS sheets.
- Continuous live pitch color spectrum shifting from Hot Cyber Magenta (`#FF2A85`) through Electric Violet (`#8A5CFF`) and Electric Cyber Cyan (`#00F0FF`) to Hyper-Neon Emerald (`#00FF9D`) with a White-Hot Core (`#FFFFFF`) inside `±3 cents`.
- Zero-blur, zero-shadow three-pass `.plusLighter` additive neon stroking on SwiftUI `Canvas` with user-selectable `Full` (`1.0×`) and `Subtle` (`0.52×`) aura intensity.
- Proportional zero-scroll `10%` / `34%` / `56%` portrait layout anchored by a single coordinate struct (`HeadstockLayoutGeometry`) across iPhone SE, standard 6.1", and Pro Max screens.
- Demand-driven 60fps physics (damped vernier needle, 1.5-second oscilloscope trail, RMS-driven sympathetic laser strings) that automatically sleeps to 0% GPU when silent and stops audio immediately when backgrounded.
- Native iOS HIG discipline: `48×48pt` octagonal tuning pegs, `≥44×44pt` touch targets on every button/row/chip, color-independent directional cues, VoiceOver rotor actions and lock announcements, and full Reduce Motion fallback.

## Colors

A dark-only emissive palette anchored on true OLED black (`#000000`), pairing Electric Cyber Cyan structural chrome with a continuous three-stop pitch-accuracy spectrum and two cool-tinted obsidian surfaces for native sheets. All hex values are defined normatively in the frontmatter and in `NeonPalette` (`Sources/Views/NeonCanvasHelpers.swift`).

### Primary
- **Electric Cyber Cyan** (`#00F0FF`): Structural HUD chrome, outer and inner headstock wireframes, horizontal nut bar, vernier ticks and datum rail, resting guitar strings, `AUTO` mode chip, interactive sheet `.tint` (`PluckabuckApp`, `TuningPickerSheet`, `SettingsSheet`), primary custom-save and permission recovery CTAs, and ultra-faint static backdrop telemetry (`0.032` scanlines, `0.045` center axis, `0.09` outer frame brackets).

### Secondary
- **Hyper-Neon Emerald** (`#00FF9D`): In-tune pitch lock (`|cents| <= 3.0`), session-tuned octagonal double-ring peg halos (`|cents| <= 2.0` held for `250ms`), active `CAPO +N` badge, vernier `±3c` lock corridor ticks and center zero-reticle lock flare, selected preset row text and `checkmark.diamond.fill`, Scale Builder selected quality chips, and the `APPLY` voicing CTA.

### Tertiary
- **Hot Cyber Magenta** (`#FF2A85`): Far out-of-tune pitch pole (`|cents| >= 50.0`), active manual `LOCK` mode chip in the header, destructive sheet actions (swipe-to-delete custom tunings, "Clear Tuned String Halos"), and microphone-denied / audio-error recovery overlay border and icon.
- **Electric Violet** (`#8A5CFF`): Intermediate pitch-spectrum bridge between cyan and magenta (`12c < |cents| <= 28c` cyan -> violet; `> 28c` violet -> magenta) and the status indicator dot inside the tuning selector pill when Chromatic mode is active.

### Neutral
- **OLED Void Black** (`#000000`): Root instrument background (`TunerMainView`) so wireframe strokes float directly into OLED bezels; also used as dark high-contrast text on solid filled `cyber-cyan` and `neon-emerald` CTA buttons and selected chips, and at `0.76` opacity as the hit-blocking scrim behind the permission recovery dialog.
- **Obsidian Surface** (`#090B10`): Native iOS bottom sheet canvas (`presentationBackground`, `toolbarBackground`, `List` background), tactical header pill fill (`0.90` opacity), Settings icon tile fill (`0.85` opacity), inactive octagonal peg interior (`0.92` opacity) keeping note glyphs razor-sharp above background scanlines, and recovery overlay card fill (`0.98` opacity).
- **Obsidian Elevated** (`#0F131D`): Grouped list rows (`listRowBackground`), Scale Builder root/quality chips and voicing preview tiles, custom tuning `TextField`, custom 6-string grouped editor container, and bookmark secondary button.
- **White-Hot Core** (`#FFFFFF`): Inner filament stroke in Pass 3 of `NeonCanvas.strokeNeon` (`0.92–0.98` opacity), vernier needle pointer triangle, active oversized note letter, peg note text (`1.0` active, `0.88` resting), and primary readable titles/labels inside sheets.

### Pitch-Interpolation Spectrum (`NeonPalette.pitchColor(absCents:)`)
Live pitch color interpolates continuously in linear RGB across four error bands:
- `0.0c ... 3.0c`: Solid Hyper-Neon Emerald (`#00FF9D`).
- `3.0c ... 12.0c`: Linear RGB lerp from Hyper-Neon Emerald (`#00FF9D`) to Electric Cyber Cyan (`#00F0FF`).
- `12.0c ... 28.0c`: Linear RGB lerp from Electric Cyber Cyan (`#00F0FF`) to Electric Violet (`#8A5CFF`).
- `28.0c ... 50.0c+`: Linear RGB lerp from Electric Violet (`#8A5CFF`) to Hot Cyber Magenta (`#FF2A85`), clamped at `50.0c`.

### Named Rules
**The Pitch-Means-Color Rule.** Dynamic HUD hue is strictly semantic, never decorative: Electric Cyber Cyan owns structural wireframes and resting states, while Hyper-Neon Emerald (`<= 3c`), Electric Violet (`12–28c`), and Hot Cyber Magenta (`> 28c` or manual `LOCK`/destructive state) communicate live pitch error and lock status alone.

**The Color-Plus-Signal Rule.** Never rely on magenta-versus-emerald hue alone to communicate tuning direction or lock status; every live pitch state pairs color with signed monospaced cents, an explicit uppercase directional cue (`TUNE UP` + `chevron.right.2`, `LOCKED` + `diamond.fill`, `TUNE DOWN` + `chevron.left.2`), and an active-peg directional micro-arc chevron.

**The True-Black OLED Rule.** The main tuner screen background stays `#000000` with zero ambient gradient wash or opaque card boxes around the headstock; dark-cool `#090B10` and `#0F131D` fills are reserved for interactive pill interiors, pegs, recovery dialogs, and native bottom sheets.

## Typography

**Display Font:** SF Pro Rounded (`.system(..., design: .rounded)`, zero bundled font assets)
**Body Font:** SF Pro (iOS semantic Dynamic Type `.body`, `.subheadline`, `.footnote`)
**Label/Mono Font:** SF Mono (`.system(..., design: .monospaced)` and `.monospaced()` paired with `.monospacedDigit()`)

**Character:** Musical note letters use friendly, high-aperture geometric rounded numerals and letterforms (`SF Pro Rounded`) for instant dark-room silhouette recognition at arm's length, while every frequency, cents offset, tuning tag, and technical HUD cue uses tabular `SF Mono` (`tnum`) so rapidly changing numbers never jitter horizontally. Native bottom sheets transition to standard iOS Dynamic Type (`SF Pro` + monospaced numeric accents) so accessibility text sizing scales naturally without clipping.

### Hierarchy
- **Display Note (`display-note`)** (Bold `700`, `62pt` standard / `50pt` when vernier band height `< 210pt`, `1.02` height factor, `SF Pro Rounded`): Primary pitch letter in `VernierMeterCanvas`. Paired with a `0.38×` Bold `.rounded` superscript accidental (`#`/`b`) and a `0.34×` Semibold `.monospaced` `.monospacedDigit()` subscript octave; dims to `0.42` opacity when idle.
- **Peg Note (`peg-note`)** (Bold `700`, `14.5pt`, `SF Pro Rounded`): Note letter inside each `48×48pt` octagonal headstock peg (`HeadstockView`), paired with a `10pt` Bold `.rounded` accidental (`baselineOffset: 3`) and `10.5pt` Semibold `.monospaced` `.monospacedDigit()` octave at `0.78` opacity.
- **Telemetry Readout (`telemetry`)** (Semibold `600`, `13.5pt` standard / `12pt` compact, `+1.1pt` tracking, `SF Mono` + `.monospacedDigit()`): Live `Hz // cents` strip (`e.g. 082.4 HZ // -04c`, idle `---.- HZ //  --c`) directly beneath the oversized note.
- **HUD Control & Cue Labels (`hud-label`)** (Bold `700`, `11pt`–`12pt`, uppercase, `SF Mono` + `.monospacedDigit()`):
  - Tuning selector pill: `12pt` Bold, `+0.9pt` tracking, `lineLimit(1)`, `minimumScaleFactor(0.82)`.
  - Directional HUD cue (`TUNE UP`, `LOCKED`, `TUNE DOWN`, `AWAITING SIGNAL`): `11pt` Bold, `+1.8pt` tracking (idle subtitle `PLUCK A STRING`: `11pt` Medium, `+1.3pt` tracking).
  - Compact header chips (`CAPO +N`, `AUTO`, `LOCK`): `11pt` Bold, `+0.6pt`–`+0.8pt` tracking, `fixedSize(horizontal: true, vertical: false)`.
  - Chromatic ambient status: `11pt` Semibold, `+1.8pt` tracking at `0.48` cyan opacity.
- **Sheet Body (`sheet-body`)** (Regular `400` / Semibold `600`, iOS Dynamic Type `.body` `17pt` base, `SF Pro`): Tuning preset names (`.body.weight(.semibold)`), Settings control labels (`.body`), Toggle rows, and Custom Tuning Name `TextField`.
- **Sheet Numeric & Section Labels (`sheet-caption`)** (Medium `500`–Bold `700`, iOS Dynamic Type `.headline` / `.subheadline` / `.footnote` / `.caption` / `.caption2` with `.monospaced()` + `.monospacedDigit()`):
  - Custom 6-string pitch readout: `.headline.monospaced().weight(.bold)`.
  - Calibration values (`440 HZ`, `FRET +2`), Scale Builder roots, voicing notes: `.subheadline.monospaced().weight(.bold)`.
  - Sheet primary CTAs and Scale Builder quality chips: `.footnote.monospaced().weight(.bold/.semibold)`, `+1.0pt` tracking on CTAs.
  - Preset string summaries (`E2  A2  D3  G3  B3  E4`), A4 quick chips, `STR 6` row tags, permission overlay title: `.caption.monospaced().weight(.medium/.bold)`.
  - Grouped sheet section headers (`CALIBRATION`, `FEEDBACK`, `STANDARD & DROP`, etc.): `.caption2.monospaced().weight(.bold)`, `+1.3pt` tracking, `cyber-cyan` at `0.72` opacity.

### Named Rules
**The Zero-Jitter Telemetry Rule.** Every numeric readout that updates at audio cadence—Hz frequency, signed cents, octave numbers, A4 Hz calibration, Capo fret, and string summaries—must apply `.monospaced()` and `.monospacedDigit()` (`"tnum" 1`) so live digits never shift horizontally during tuning.

**The Dual-Domain Type Rule.** The zero-scroll primary HUD uses calibrated fixed-point proportions (`62pt`/`50pt` display note, `14.5pt` pegs, `11–13.5pt` telemetry) to guarantee exact vector alignment across iPhone SE through Pro Max, while every sheet and recovery dialog uses native iOS Dynamic Type styles (`.body` through `.caption2`) so user accessibility font sizes always reflow cleanly.

## Layout

Pluckabuck enforces a single-screen, zero-scroll portrait-only composition inside `TunerMainView`, wrapped in a safe-area `GeometryReader` (`safeH = max(480, geo.size.height)`) that reads the real `bottomSafeInset` (`geo.safeAreaInsets.bottom`, `~34pt` on Face ID iPhones, `0pt` on iPhone SE) so interactive controls stay clear of the home indicator while the lower guitar neck bleeds seamlessly off the bottom OLED glass.

### Portrait Viewport Split (`10%` / `34%` / `56%`)
1. **Band 1 — Tactical HUD Header (`10%`, clamped `50pt ... 64pt`)**: `min(64, max(50, safeH * 0.10))`, `16pt` horizontal padding, `8pt` inter-item spacing. Left-aligned tuning selector pill, flexible spacer (`minLength: 4`), right-aligned conditional `CAPO +N` badge (`capoFret > 0`), `AUTO`/`LOCK` mode chip, and `44×44pt` Settings button.
2. **Band 2 — Holographic Vernier Pitch Horizon (`34%`)**: `safeH * 0.34`, `4pt` outer horizontal padding, `14pt` inner canvas horizontal padding. Switches to compact density when band height `< 210pt` (iPhone SE): note size `62pt -> 50pt`, telemetry `13.5pt -> 12pt`, vertical stack spacing `8pt -> 4pt`, top inset `12pt -> 8pt`, bottom inset `10pt -> 6pt`.
3. **Band 3 — Wireframe Headstock & Laser Strings (`56%` + bottom bleed)**: `max(220, safeH - headerHeight - vernierHeight)` plus `bottomInset` frame height aligned `.top`, with `neckBottomY = size.height + 36` extending all 6 laser strings and neck rails below the screen edge.

### Shared Proportional Headstock Authority (`HeadstockLayoutGeometry`)
A single geometry struct computes every coordinate for the static wireframe `Canvas`, the dynamic 60fps laser `Canvas`, and the SwiftUI interactive peg layer using `safeHeight = max(160, size.height - bottomSafeInset)`:
- **`3+3 Classic` (default)**: Centered (`centerX = 0.50w`), `nutY = 0.68 * safeHeight`, `nutHalfWidth = min(0.145w, 64pt)`, `headstockHalfWidth = min(0.215w, 96pt)`. Three mirrored peg rows (`y = 0.515 / 0.355 / 0.195 * safeHeight`), flanking at `x = max(38pt, 0.125w)` left and `w - marginX` right.
- **`6-In-Line Modern`**: Shifted right (`centerX = 0.58w`), `nutY = 0.78 * safeHeight`, 6 posts climbing diagonally from `0.685` to `0.145 * safeHeight`. Interactive pegs form a clean left-flank rail at `x = max(38pt, 0.135w)` from `max(28pt, 0.085 * safeHeight)` to `min(safeHeight - 34pt, 0.815 * safeHeight)` so center-to-center spacing stays `>= 48pt` even on compact iPhone SE viewports.

### Spacing Rhythm & Touch Targets
- **Spacing tokens**: `4pt` (`xs`: compact gaps, vernier outer padding, custom row vertical padding), `8pt` (`sm`: header item spacing, grid gutters, chip spacing), `12pt` (`md`: inner horizontal padding, permission stack gaps, divider insets), `16pt` (`lg`: HUD header margins, sheet outer padding), `20pt` (`xl`: permission overlay padding and CTA horizontal inset).
- **Touch targets**: `48×48pt` on all 6 octagonal headstock tuning pegs; `>= 44×44pt` on every header pill/button, preset row, root/quality chip, calibration quick chip, custom stepper/preview button, and permission recovery CTA (`46pt` height on full-width sheet CTAs; `54pt` min height on custom 6-string editor rows; `56pt` min height on voicing preview tiles).
- **Bottom Sheet Detents**: Both `TuningPickerSheet` and `SettingsSheet` use native `.presentationDetents([.medium, .large])` with `.presentationDragIndicator(.visible)`.

### Named Rules
**The Single-Authority Geometry Rule.** Static wireframe canvases, dynamic 60fps laser canvases, and interactive SwiftUI peg overlays must consume the same `HeadstockLayoutGeometry` struct—never parallel magic numbers—so strings, posts, circuit leaders, halos, and touch targets align to sub-point precision across every iPhone aspect ratio.

**The Safe-Interactive, Full-Bleed-Wireframe Rule.** Interactive controls and tuning pegs calculate vertical bounds strictly inside `safeHeight` (above the home indicator), while decorative neck rails and lower laser strings deliberately extend past `bottomSafeInset` into the OLED screen edge.

## Elevation & Depth

Pluckabuck uses **zero Gaussian blurs (`.blur`) and zero drop shadows (`.shadow`)** anywhere in the app. On the OLED HUD, depth and visual hierarchy emerge purely from emissive additive luminance (`GraphicsContext.blendMode = .plusLighter`) layered over `#000000` void black, where overlapping strokes brighten naturally like real oscilloscope phosphor and laser optics. Inside native bottom sheets, depth uses flat two-step tonal layering (`#090B10` sheet canvas -> `#0F131D` elevated rows/cards) separated by `0.75pt` cyan hairlines (`0.18` opacity) and crisp `1.0pt` colored borders.

### Multi-Pass Additive Neon Stroking (`NeonCanvas`, Zero-Blur)
All glowing strokes inside SwiftUI `Canvas` value-copy `GraphicsContext`, set `blendMode = .plusLighter` directly on the main render pass (zero offscreen `drawLayer` transparency buffers), and execute three calibrated passes modulated by `GlowIntensity.auraMultiplier` (`Full = 1.0`, `Subtle = 0.52`) and live `surge`:
- **Pass 1 — Outer Neon Aura**: `lineWidth = min(14.5, max(9.5, coreWidth * 8.0)) * (0.85 + 0.25 * min(surge, 1.4))` (`~10–14pt`), hue `color` at `min(0.28, 0.12 * auraIntensity * surge)` opacity.
- **Pass 2 — Mid Halo**: `lineWidth = min(5.5, max(3.6, coreWidth * 3.1))` (`~4–5pt`), hue `color` at `min(0.68, 0.38 * auraIntensity * surge)` opacity.
- **Pass 3 — White-Hot Filament Core**: `lineWidth = coreWidth` (`1.05–2.0pt`; default `1.4pt`), `#FFFFFF` at `min(0.98, whiteCoreMix * min(surge, 1.1))` when `whiteCoreMix >= 0.7`, else tinted core.
- **Active Post Neon Dot (`NeonCanvas.fillNeonDot`, `radius: 2.8pt`)**: Concentric `.plusLighter` fills at `3.4×` radius (`0.13 * scale`, cap `0.24`), `1.9×` radius (`0.38 * scale`, cap `0.55`), and `1.0×` radius (`#FFFFFF`, `0.92 * surge`, cap `0.96`).
- **Oscilloscope Pitch-Stability Trail (`VernierMeterCanvas`)**: Dedicated lightweight three-pass `.plusLighter` segments (`6.5pt` at `0.24 * fade * aura`, `2.6pt` at `0.58 * fade * aura`, `1.15pt` `#FFFFFF` at `0.82 * fade`) fading along `pow(1 - normAge, 1.55)` over `1.5s`.

### Layer Stack & Demand-Driven 0% Idle GPU Contract
- **Static Cached Layer (0% per-frame cost)**: `HologramBackdropView`, `VernierFrameBrackets`, `VernierStaticScaleLayer`, and `HeadstockStaticWireframeLayer` are rasterized once via `.drawingGroup()`.
- **Dynamic 60fps Layer (Demand-Driven)**: Both live `Canvas` surfaces run inside `TimelineView(.animation(paused: !viewModel.isAnimating))` reading `TunerTelemetryBuffer` (`OSAllocatedUnfairLock`) directly without `@Published` churn. Physics updates deduplicate per vsync (`< 4ms` guard). When silent, `TunerViewModel`'s `260ms` idle monitor waits until `maxStringAmp <= 0.004`, trail age exceeds `1.65s`, and `|smoothedCents| <= 0.2`, then sets `isAnimating = false` for **0% idle GPU**. Backgrounding/inactivity immediately stops `AVAudioEngine`, zeroes telemetry, clears the trail, pauses `TimelineView`, and restores `UIApplication.shared.isIdleTimerDisabled = false`.

### Named Rules
**The Zero-Blur Additive Rule.** Never apply `.blur(radius:)` or `.shadow()` inside any 60fps SwiftUI `Canvas` or live tuner surface; achieve neon bloom exclusively through three-pass `.plusLighter` additive stroking on a value-copied `GraphicsContext`.

**The Static-vs-Dynamic Split Rule.** Every unchanging geometric line (scanlines, brackets, vernier ticks, headstock outline, nut bar, resting posts) belongs in a `.drawingGroup()`-cached static layer, leaving the `TimelineView` `Canvas` strictly for energy-bearing telemetry that sleeps to 0% GPU on silence.

## Shapes

The HUD form language is **chamfered, angular, and optical**—45-degree beveled pills, regular octagons, corner reticle brackets, and diamond lock targets that echo avionics and oscilloscope instrumentation without cartoon curves. Native bottom sheets bridge this angular HUD identity (chamfered selection chips and primary CTAs) with authentic iOS `.continuous` rounded containers (`8pt` / `10pt` and `.insetGrouped` lists).

- **45-Degree Chamfered Pills (`ChamferedPillShape`, clamped `chamfer <= 0.35 * min(w, h)`)**:
  - `5pt` chamfer (`chamfer-sm`): Compact HUD badges (`CAPO +N`, `AUTO`/`LOCK`), Scale Builder root and quality chips, Settings A4 calibration quick chips (`432 / 440 / 442 HZ`).
  - `6pt` chamfer (`chamfer-md`): Tactical header Settings icon tile, sheet primary CTAs (`APPLY ...`, `SAVE & ACTIVATE ...`), Scale Builder bookmark icon button, Permission recovery CTA.
  - `7pt` chamfer (`chamfer-lg`): Primary tactical header Tuning Selector pill.
  - `10pt` chamfer (`chamfer-card`): Permission / Audio error recovery overlay card (`maxWidth: 340pt`).
- **Regular Octagon (`OctagonShape`, `cutFraction: 0.28`)**: Used for all six `48×48pt` holographic tuning peg buttons and for the outer session-lock double-ring halo (`pegHalf + 5.5pt` in `3+3 Classic`; `pegHalf + 2.8pt` in `6-In-Line Modern` to prevent vertical overlap on iPhone SE).
- **Instrument & Reticle Geometry**: Corner `[   ]` brackets (`16×18pt` arms on vernier, `18×18pt` arms on outer backdrop), center zero-reticle diamond (`5.5pt` radius idle / `7.5pt` locked, `0.72` width ratio), 45-degree PCB circuit-trace dogleg leaders linking each peg edge to its inner `7.5pt`-radius post socket, pentagon truss-rod cutout emblem, and diamond fretboard inlay between frets 1 and 2.
- **Native Sheet Containers**: `.continuous` `RoundedRectangle` at `8pt` (`sheet-card`) for voicing preview tiles and the Custom Tuning Name `TextField`, `10pt` (`sheet-group`) for the Custom 6-string grouped editor container, plus native SwiftUI `.insetGrouped` list cards.

### Named Rules
**The Chamfered-Action, Continuous-Container Rule.** Interactive HUD controls, selection chips, and primary sheet CTAs wear 45-degree chamfered or octagonal silhouettes (`ChamferedPillShape` / `OctagonShape`), while grouped data containers inside native bottom sheets use iOS `.continuous` rounded corners (`8–10pt` / `.insetGrouped`) so sheets feel unmistakably native to iOS.

## Components

### Tactical HUD Header & Navigation (`TunerMainView`)
*Compact, one-thumb instrumentation strip framed across the top 10% (`50–64pt`) with zero tab bars.*
- **Tuning Selector Pill**: `ChamferedPillShape(chamfer: 7)`, `#090B10` at `0.90` opacity, `1.1pt` `#00F0FF` (`0.65` opacity) stroke, `5.5pt` status dot (`#00F0FF` standard, `#8A5CFF` Chromatic), uppercase `12pt` monospaced label, `10pt` `chevron.down`, `36pt` visual height inside a `44pt` hit frame. Opens `TuningPickerSheet`.
- **CAPO +N Badge**: Conditionally rendered only when `capoFret > 0`. `ChamferedPillShape(chamfer: 5)`, `#00FF9D` at `0.10` fill and `0.55` `1.0pt` stroke, `11pt` Bold monospaced `#00FF9D` label, `34pt` visual height in `44pt` hit frame. Opens `SettingsSheet`.
- **AUTO / LOCK Mode Chip**: `ChamferedPillShape(chamfer: 5)`, `34pt` visual height in `44pt` hit frame. `AUTO` uses `dot.radiowaves.left.and.right` + `#00F0FF` (`0.10` fill / `0.55` stroke); `LOCK` switches to `lock.fill` + `#FF2A85` (`0.10` fill / `0.55` stroke). Disabled at `0.35` opacity in Chromatic mode.
- **Settings Wireframe Button**: `slider.horizontal.3` (`16pt` Medium `#00F0FF`) in a `36×36pt` `ChamferedPillShape(chamfer: 6)` (`#090B10` at `0.85`, `#00F0FF` at `0.45` `1.0pt` stroke) centered in a `44×44pt` hit frame. Opens `SettingsSheet`.

### Holographic Vernier Pitch Horizon (`VernierMeterCanvas`)
*Calibrated optical pitch instrument combining arm's-length note identity, zero-jitter telemetry, and a 1.5-second stability ribbon.*
- **Frame & Static Scale**: Framed by `VernierFrameBrackets` (`1.2pt`, cyan `0.28` idle -> emerald `0.58` locked). Static `VernierStaticScaleLayer` draws a `-50` to `+50` cents datum rail (`0.28` cyan), micro-ticks every `2c` (`0.75pt` at `0.24`), medium ticks every `10c`, major ticks every `25c` (`1.1pt` at `0.62`), `±3c` emerald lock-band marks (`0.45`), and a dashed vertical emerald target axis (`[2, 4]`, `0.16`) down the trail well.
- **Live Readout & Cue**: Oversized `SF Pro Rounded` note + accidental/octave, `Hz // cents` monospaced readout, and directional cue (`TUNE UP` + `chevron.right.2`, `LOCKED` + `diamond.fill`, `TUNE DOWN` + `chevron.left.2`, `REF TONE // <NOTE>` + `waveform`, or `AWAITING SIGNAL · PLUCK A STRING`).
- **Dynamic Needle & 1.5s Oscilloscope Trail**: Center diamond flares `#00FF9D` (`dR: 7.5pt`, `1.5pt` core, `surge: 1.35`) when locked. Laser needle (`1.6pt` core + upward `#FFFFFF` pointer + connecting filament to center) follows critically damped exponential smoothing (`alpha = 1 - exp(-dt * 15.0)`). A `96`-slot ring buffer renders the `1.5s` pitch-stability trail vertically downward (disabled when `accessibilityReduceMotion` is enabled).

### Wireframe Guitar Headstock & Sympathetic Laser Strings (`HeadstockView`)
*Full-bleed holographic vector headstock with live RMS-driven standing-wave strings and zero-asset reference plucks.*
- **Static Wireframe**: Cached `.drawingGroup()` outer contour (`1.5pt` additive cyan core), `0.25`-opacity inner schematic bevel, `0.32`-opacity truss-rod pentagon emblem, `2.0pt` additive glowing horizontal nut bar, upper fret rails fading from `0.28` downward, diamond inlay, `7.5pt`-radius post sockets, and 45-degree circuit-trace leaders.
- **Sympathetic Laser Strings**: Six strings taper in core gauge from bass to treble (`[1.75, 1.60, 1.45, 1.30, 1.18, 1.05]pt`, lower oscillating segment `×1.12`). Resting strings stroke cleanly at `0.34` cyan (`0.56` session-tuned emerald, `0.65` manual-locked cyan). When plucked, the active string ignites with 3-pass additive neon (`surge = 0.85 + amp * 0.95`) and oscillates along `24` segments (`maxDisplacement = 9.5pt * amp`, fundamental + `0.24` 2nd harmonic) at string-specific visual angular speeds (`26` -> `54` rad/s), attacking at rate `22.0` and decaying at `4.2`. Under Reduce Motion, strings illuminate as calm straight laser beams without transverse displacement.
- **Chromatic Mode**: Hides interactive pegs and circuit leaders, keeping the calm wireframe headstock and displaying `CHROMATIC FREE-TRACKING` above the nut.

### Holographic Octagonal Tuning Peg Nodes (`HolographicPegNode`)
*Tactile `48×48pt` octagonal string controls flanking the headstock.*
- **Visual States**:
  - *Resting*: `#090B10` (`0.92` opacity) interior, `1.1pt` `#00F0FF` (`0.55` opacity) stroke, `#FFFFFF` (`0.88`) note text.
  - *Manual Lock*: `1.5pt` solid `#00F0FF` stroke plus micro `lock.fill` indicator below note.
  - *Active Signal*: `activeColor` (`0.14` opacity) tint fill, `1.8pt` solid `activeColor` stroke, `#FFFFFF` text, energized circuit leader + post ring + glowing pin (`radius: 2.8pt`), and—when out of tune (`|cents| > 3.0`)—an additive directional micro-arc chevron (`-128°..-52°` top for `TUNE UP`, `+52°..+128°` bottom for `TUNE DOWN` in `3+3`; outer-left `142°..218°` arc in `6-In-Line`).
  - *Session Locked (`±2c` held `250ms`)*: `#00FF9D` (`0.92`) inner border, `#00FF9D` text, plus an outer additive `#00FF9D` octagonal double-ring reticle halo + `UIImpactFeedbackGenerator(.light)` (`0.9` intensity) + optional chime + VoiceOver announcement.
- **Gestures & Accessibility**: Single tap toggles manual lock (`UISelectionFeedbackGenerator`); double tap or `0.35s` long-press (with `0.93` scale press feedback, `.easeOut(duration: 0.12)`) plays a Karplus-Strong reference pluck (`1.65s` visual excitation). Exposes `.isButton`, string/note/lock/tuned accessibility label, and custom VoiceOver rotor action `"Play Reference Tone"`.

### Native Cyber-Obsidian Sheets (`TuningPickerSheet`, `SettingsSheet`)
*Native SwiftUI `NavigationStack` + `.insetGrouped` lists styled in `#090B10` / `#0F131D` with `#00F0FF` tint.*
- **Primary Chamfered CTAs**: Full-width `ChamferedPillShape(chamfer: 6)`, `minHeight: 46pt`, solid `#00FF9D` (`APPLY ...`) or `#00F0FF` (`SAVE & ACTIVATE ...`) fill with `#000000` Bold uppercase monospaced text (`+1.0pt` tracking).
- **Selection Chips**: `ChamferedPillShape(chamfer: 5)`, `minHeight: 44pt`, `#0F131D` resting (`#00F0FF` at `0.25–0.45` `1.0pt` stroke) -> solid `#00F0FF` (root notes, A4 quick chips) or `#00FF9D` (scale quality) fill with `#000000` ink when selected.
- **Grouped Preset & Settings Rows**: `#0F131D` `listRowBackground`, `minHeight: 44pt`, `0.75pt` `#00F0FF` (`0.18` opacity) separators; selected preset turns title and `checkmark.diamond.fill` `#00FF9D`; saved custom tunings support trailing swipe-to-delete tinted `#FF2A85`.
- **Custom Tuning Name Input (`TextField`)**: `#0F131D` fill, `8pt` continuous corner radius, `1.0pt` `#00F0FF` (`0.28` opacity) border, `12pt` horizontal padding, `minHeight: 44pt`, Dynamic Type `.body` `#FFFFFF` text.
- **Voicing Preview Tiles**: 6 equal-width tiles (`minHeight: 56pt`, `8pt` continuous radius, `#0F131D` fill, `1.0pt` `#00F0FF` at `0.32` stroke) that trigger single-note reference plucks on tap, alongside a `44pt`-high `Strum` arpeggio button (`210ms` inter-string cadence).

### Operate-Mode Recovery Overlay (`TunerMainView.permissionOverlay`)
*Focused error-recovery modal when microphone permission is denied or audio hardware fails.*
- Full-screen `#000000` (`0.76` opacity) hit-blocking scrim prevents stray taps on the headstock beneath.
- Centered `ChamferedPillShape(chamfer: 10)` card (`maxWidth: 340pt`, `20pt` padding, `24pt` outer margin), `#090B10` (`0.98` opacity) fill, `1.2pt` `#FF2A85` (`0.72` opacity) stroke, `mic.slash` icon + uppercase Dynamic Type `.caption` monospaced title, centered `.footnote` cyan (`0.78`) copy, and a `44pt`-high solid `#00F0FF` `ChamferedPillShape(chamfer: 6)` action button (`OPEN SETTINGS` or `RETRY AUDIO`).

## Do's and Don'ts

### Do:
- **Do** render every glowing stroke on the OLED HUD using `NeonCanvas.strokeNeon` / `fillNeonDot` three-pass `.plusLighter` additive stroking on a value-copied `GraphicsContext`, respecting `GlowIntensity.auraMultiplier` (`1.0` Full / `0.52` Subtle).
- **Do** keep static HUD geometry inside `.drawingGroup()`-cached layers and gate all dynamic 60fps `Canvas` updates behind `TimelineView(.animation(paused: !viewModel.isAnimating))` reading `TunerTelemetryBuffer` so idle GPU draw drops to 0%.
- **Do** derive every headstock wireframe, laser string, circuit leader, halo, and peg coordinate from `HeadstockLayoutGeometry` so `3+3 Classic` and `6-In-Line Modern` stay locked across iPhone SE, 6.1", and Pro Max displays.
- **Do** enforce `48×48pt` hit targets for headstock tuning pegs and `>= 44×44pt` hit targets for every header pill, sheet row, chip, stepper, and recovery CTA.
- **Do** pair pitch color with monospaced signed cents, explicit directional cues (`TUNE UP` / `LOCKED` / `TUNE DOWN`), active-peg directional chevrons, VoiceOver labels/announcements, and Reduce Motion calm-filament fallbacks.
- **Do** use `.monospaced()` and `.monospacedDigit()` on all numeric telemetry and semantic Dynamic Type styles inside all native sheets and recovery dialogs.
- **Do** stop `AVAudioEngine`, zero telemetry, pause `TimelineView`, and restore `isIdleTimerDisabled = false` immediately when `scenePhase` leaves `.active`.

### Don't:
- **Don't** apply `.blur(radius:)`, `.shadow()`, or offscreen `drawLayer` transparency buffers inside any 60fps SwiftUI `Canvas`.
- **Don't** mutate `@Published` properties at 60fps for needle motion, RMS amplitude, or string vibration; publish only discrete state transitions (`activeStringIndex`, note changes, quantized text, lock transitions, `isAnimating`).
- **Don't** introduce brown woodgrain textures, skeuomorphic chrome/metallic pegs, bottom tab bars, ad banners, glitch-text distortion, or bright/white backgrounds onto the primary tuner screen.
- **Don't** allow interactive pegs or header buttons to crowd into the Face ID home indicator or overlap vertically on iPhone SE (keep `6-In-Line` peg rail `>= 48pt` center spacing and `2.8pt` compact lock halo padding).
- **Don't** communicate pitch sharp/flat or in-tune state through color alone without directional text, signed cents, and micro-arc geometry.
- **Don't** leave `TimelineView` running idle animations when no acoustic signal or damping energy remains, and don't add decorative non-physical pulse loops.
