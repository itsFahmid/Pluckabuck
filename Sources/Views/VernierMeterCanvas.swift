import QuartzCore
import SwiftUI

/// Holographic Vernier Pitch Horizon (~34% viewport height):
/// - Framed inside subtle cybernetic HUD corner brackets `[   ]`.
/// - Oversized glowing holographic note display with superscript accidental and subscript octave.
/// - Zero-jitter monospaced Hz // cents telemetry and restrained directional HUD cue.
/// - Demand-driven 60fps `TimelineView` rendering a micro-tick vernier scale (`-50` to `+50` cents),
///   a center emerald zero-reticle diamond, a smoothly damped laser needle, and a 1.5-second fading
///   neon oscilloscope pitch-stability trail.
struct VernierMeterCanvas: View {
    @ObservedObject var viewModel: TunerViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 210
            let accentColor = activeHeaderColor

            ZStack {
                // Static HUD bracket frame (cached once per size)
                VernierFrameBrackets(isLocked: viewModel.isInTuneVisual)
                    .drawingGroup()

                VStack(spacing: compact ? 4 : 8) {
                    // Upper Band: Oversized Note Readout + Monospaced Telemetry + HUD Cue
                    noteReadoutHeader(accentColor: accentColor, compact: compact)
                        .frame(maxWidth: .infinity)
                        .padding(.top, compact ? 8 : 12)

                    // Lower Band: Demand-Driven Vernier Scale + Laser Needle + 1.5s Oscilloscope Trail
                    ZStack {
                        // Static vernier tick marks & calibrated scale labels (cached)
                        VernierStaticScaleLayer(auraIntensity: viewModel.glowIntensity.auraMultiplier)
                            .drawingGroup()

                        // Dynamic 60fps needle + oscilloscope stability trail (0% GPU when paused!)
                        TimelineView(.animation(paused: !viewModel.isAnimating)) { _ in
                            Canvas { context, size in
                                let now = CACurrentMediaTime()
                                let (state, _) = viewModel.telemetry.stepAndSnapshot(now: now)
                                drawDynamicVernier(
                                    context: &context,
                                    size: size,
                                    state: state,
                                    now: now,
                                    auraIntensity: viewModel.glowIntensity.auraMultiplier,
                                    reduceMotion: reduceMotion
                                )
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 14)
                    .padding(.bottom, compact ? 6 : 10)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    // MARK: - Note Display & Telemetry Header

    @ViewBuilder
    private func noteReadoutHeader(accentColor: Color, compact: Bool) -> some View {
        let noteSize: CGFloat = compact ? 50 : 62
        let activeOpacity: Double = viewModel.isSignalActive ? 1.0 : 0.42

        VStack(spacing: compact ? 2 : 5) {
            // Oversized holographic note + superscript #/b + subscript octave
            HStack(alignment: .center, spacing: 2) {
                Text(viewModel.displayNoteLetter)
                    .font(.system(size: noteSize, weight: .bold, design: .rounded))
                    .foregroundStyle(viewModel.isSignalActive ? NeonPalette.whiteCore : NeonPalette.cyberCyan.opacity(0.45))

                if !viewModel.displayAccidental.isEmpty || !viewModel.displayOctave.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(viewModel.displayAccidental.isEmpty ? " " : viewModel.displayAccidental)
                            .font(.system(size: noteSize * 0.38, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                            .frame(height: noteSize * 0.42, alignment: .bottomLeading)

                        Text(viewModel.displayOctave)
                            .font(.system(size: noteSize * 0.34, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(accentColor.opacity(0.88))
                            .frame(height: noteSize * 0.42, alignment: .topLeading)
                    }
                    .padding(.leading, 1)
                }
            }
            .frame(height: noteSize * 1.02)
            .opacity(activeOpacity)

            // Monospaced Hz // Cents telemetry (strictly zero horizontal jitter)
            HStack(spacing: 10) {
                Text(viewModel.displayFrequencyText)
                Text("//")
                    .foregroundStyle(NeonPalette.cyberCyan.opacity(0.38))
                Text(viewModel.displayCentsText)
                    .foregroundStyle(viewModel.isSignalActive ? accentColor : NeonPalette.cyberCyan.opacity(0.42))
            }
            .font(.system(size: compact ? 12 : 13.5, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(NeonPalette.cyberCyan.opacity(viewModel.isSignalActive ? 0.90 : 0.42))
            .tracking(1.1)

            // Restrained directional HUD cue
            HStack(spacing: 6) {
                cueIcon
                Text(viewModel.tuningCue.label)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(1.8)
                if let sub = viewModel.tuningCue.subtitle {
                    Text("·")
                        .foregroundStyle(NeonPalette.cyberCyan.opacity(0.35))
                    Text(sub)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .tracking(1.3)
                        .foregroundStyle(NeonPalette.cyberCyan.opacity(0.58))
                }
            }
            .foregroundStyle(cueTextColor)
            .padding(.top, 1)
        }
    }

    @ViewBuilder
    private var cueIcon: some View {
        switch viewModel.tuningCue {
        case .tuneUp:
            Image(systemName: "chevron.right.2")
                .font(.system(size: 10, weight: .bold))
        case .tuneDown:
            Image(systemName: "chevron.left.2")
                .font(.system(size: 10, weight: .bold))
        case .locked:
            Image(systemName: "diamond.fill")
                .font(.system(size: 8, weight: .bold))
        case .referenceTone:
            Image(systemName: "waveform")
                .font(.system(size: 10, weight: .bold))
        case .idle:
            EmptyView()
        }
    }

    private var activeHeaderColor: Color {
        guard viewModel.isSignalActive else { return NeonPalette.cyberCyan }
        if viewModel.isInTuneVisual { return NeonPalette.neonEmerald }
        return viewModel.telemetry.read { NeonPalette.pitchColor(absCents: abs($0.smoothedCents)) }
    }

    private var cueTextColor: Color {
        switch viewModel.tuningCue {
        case .idle:
            return NeonPalette.cyberCyan.opacity(0.52)
        case .locked:
            return NeonPalette.neonEmerald
        case .referenceTone:
            return NeonPalette.cyberCyan
        case .tuneUp, .tuneDown:
            return activeHeaderColor
        }
    }

    private var accessibilitySummary: String {
        if !viewModel.isSignalActive {
            return "Awaiting guitar signal. Pluck a string."
        }
        let note = "\(viewModel.displayNoteLetter)\(viewModel.displayAccidental)\(viewModel.displayOctave)"
        return "\(note), \(viewModel.displayFrequencyText), \(viewModel.displayCentsText), \(viewModel.tuningCue.label)"
    }

    // MARK: - Dynamic Vernier Needle + 1.5s Neon Oscilloscope Trail

    private func drawDynamicVernier(
        context: inout GraphicsContext,
        size: CGSize,
        state: RenderTelemetryState,
        now: CFTimeInterval,
        auraIntensity: Double,
        reduceMotion: Bool
    ) {
        let padX: CGFloat = 14
        let usableW = max(1, size.width - padX * 2)
        let centerX = size.width * 0.5
        let scaleY = max(25, size.height * 0.28)
        let trailTopY = scaleY + 9
        let trailHeight = max(18, size.height - trailTopY - 6)

        func xForCents(_ cents: Double) -> CGFloat {
            let clamped = min(max(cents, -50.0), 50.0)
            return centerX + CGFloat(clamped / 50.0) * (usableW * 0.5)
        }

        let liveColor = state.isSignalActive
            ? NeonPalette.pitchColor(absCents: abs(state.smoothedCents))
            : NeonPalette.cyberCyan

        // 1. Center Diamond Zero-Reticle (flares Hyper-Neon Emerald when locked within ±3c)
        let dR: CGFloat = state.isLockedInTune ? 7.5 : 5.5
        var diamond = Path()
        diamond.move(to: CGPoint(x: centerX, y: scaleY - dR))
        diamond.addLine(to: CGPoint(x: centerX + dR * 0.72, y: scaleY))
        diamond.addLine(to: CGPoint(x: centerX, y: scaleY + dR))
        diamond.addLine(to: CGPoint(x: centerX - dR * 0.72, y: scaleY))
        diamond.closeSubpath()

        NeonCanvas.strokeNeon(
            in: &context,
            path: diamond,
            color: state.isLockedInTune ? NeonPalette.neonEmerald : NeonPalette.cyberCyan,
            coreWidth: state.isLockedInTune ? 1.5 : 1.15,
            auraIntensity: auraIntensity,
            surge: state.isLockedInTune ? 1.35 : 0.72,
            whiteCoreMix: state.isLockedInTune ? 0.96 : 0.65
        )

        // 2. 1.5-second Fading Neon Oscilloscope Pitch-Stability Trail
        if !reduceMotion && state.trailCount > 1 {
            let cap = RenderTelemetryState.trailCapacity
            let window = RenderTelemetryState.trailWindowSeconds
            let count = state.trailCount
            let oldestIndex = (state.trailHead - count + cap) % cap

            var prevPoint: CGPoint?
            var prevAge: Double = 0

            for i in 0..<count {
                let pt = state.trailPoints[(oldestIndex + i) % cap]
                let age = now - pt.timestamp
                guard age >= 0 && age <= window else {
                    prevPoint = nil
                    continue
                }

                let normAge = age / window // 0.0 (newest at vernier bar) -> 1.0 (1.5s old at bottom)
                let x = xForCents(pt.cents)
                let y = trailTopY + CGFloat(normAge) * trailHeight
                let currentPoint = CGPoint(x: x, y: y)

                if let prev = prevPoint, abs(prevAge - age) < 0.22 {
                    let fade = pow(1.0 - normAge, 1.55)
                    let segColor = pt.isLocked
                        ? NeonPalette.neonEmerald
                        : NeonPalette.pitchColor(absCents: abs(pt.cents))

                    var seg = Path()
                    seg.move(to: prev)
                    seg.addLine(to: currentPoint)

                    var additive = context
                    additive.blendMode = .plusLighter
                    additive.stroke(
                        seg,
                        with: .color(segColor.opacity(0.24 * fade * auraIntensity)),
                        style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
                    )
                    additive.stroke(
                        seg,
                        with: .color(segColor.opacity(0.58 * fade * auraIntensity)),
                        style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
                    )
                    additive.stroke(
                        seg,
                        with: .color(NeonPalette.whiteCore.opacity(0.82 * fade)),
                        style: StrokeStyle(lineWidth: 1.15, lineCap: .round)
                    )
                }

                prevPoint = currentPoint
                prevAge = age
            }
        }

        // 3. Smoothly Damped Luminous Laser Needle
        let needleVisible = state.isSignalActive || abs(state.smoothedCents) > 0.2
        guard needleVisible else { return }

        let needleX = xForCents(state.smoothedCents)
        let needleSurge = state.isSignalActive ? (state.isLockedInTune ? 1.35 : 1.12) : 0.45

        var beam = Path()
        beam.move(to: CGPoint(x: needleX, y: scaleY - 14))
        beam.addLine(to: CGPoint(x: needleX, y: scaleY + 14))

        NeonCanvas.strokeNeon(
            in: &context,
            path: beam,
            color: liveColor,
            coreWidth: 1.6,
            auraIntensity: auraIntensity,
            surge: needleSurge,
            whiteCoreMix: 0.96
        )

        // Crisp upward pointer triangle anchored right under the scale bar
        var pointer = Path()
        pointer.move(to: CGPoint(x: needleX, y: scaleY + 5))
        pointer.addLine(to: CGPoint(x: needleX - 4.5, y: scaleY + 11.5))
        pointer.addLine(to: CGPoint(x: needleX + 4.5, y: scaleY + 11.5))
        pointer.closeSubpath()
        context.fill(pointer, with: .color(NeonPalette.whiteCore.opacity(state.isSignalActive ? 0.92 : 0.45)))

        // Subtle connecting progress filament from center zero-reticle to live needle
        if abs(needleX - centerX) > 3 {
            var span = Path()
            span.move(to: CGPoint(x: centerX, y: scaleY))
            span.addLine(to: CGPoint(x: needleX, y: scaleY))
            NeonCanvas.strokeNeon(
                in: &context,
                path: span,
                color: liveColor,
                coreWidth: 1.2,
                auraIntensity: auraIntensity,
                surge: needleSurge * 0.72,
                whiteCoreMix: 0.75
            )
        }
    }
}

/// Static cybernetic micro-tick vernier scale (`-50` to `+50` cents) cached via `.drawingGroup()`.
private struct VernierStaticScaleLayer: View {
    let auraIntensity: Double

    var body: some View {
        Canvas { context, size in
            let padX: CGFloat = 14
            let usableW = max(1, size.width - padX * 2)
            let centerX = size.width * 0.5
            let scaleY = max(25, size.height * 0.28)
            let trailTopY = scaleY + 9
            let trailBottomY = size.height - 6

            // Horizontal primary vernier datum rail
            var baseline = Path()
            baseline.move(to: CGPoint(x: padX, y: scaleY))
            baseline.addLine(to: CGPoint(x: size.width - padX, y: scaleY))
            context.stroke(baseline, with: .color(NeonPalette.cyberCyan.opacity(0.28)), lineWidth: 1.0)

            // Center vertical oscilloscope target axis inside the stability trail well
            var zeroWellAxis = Path()
            zeroWellAxis.move(to: CGPoint(x: centerX, y: trailTopY))
            zeroWellAxis.addLine(to: CGPoint(x: centerX, y: trailBottomY))
            context.stroke(
                zeroWellAxis,
                with: .color(NeonPalette.neonEmerald.opacity(0.16)),
                style: StrokeStyle(lineWidth: 0.8, dash: [2, 4])
            )

            // Subtle ±3c emerald lock-band corridor ticks
            let lockHalfPx = CGFloat(3.0 / 50.0) * (usableW * 0.5)
            var lockBand = Path()
            lockBand.move(to: CGPoint(x: centerX - lockHalfPx, y: scaleY - 3))
            lockBand.addLine(to: CGPoint(x: centerX - lockHalfPx, y: scaleY + 3))
            lockBand.move(to: CGPoint(x: centerX + lockHalfPx, y: scaleY - 3))
            lockBand.addLine(to: CGPoint(x: centerX + lockHalfPx, y: scaleY + 3))
            context.stroke(lockBand, with: .color(NeonPalette.neonEmerald.opacity(0.45)), lineWidth: 1.0)

            // Micro-tick vernier scale every 2 cents (-50 ... +50)
            var minorTicks = Path()
            var majorTicks = Path()
            for cent in stride(from: -50, through: 50, by: 2) {
                guard cent != 0 else { continue }
                let x = centerX + CGFloat(Double(cent) / 50.0) * (usableW * 0.5)
                if cent % 25 == 0 {
                    majorTicks.move(to: CGPoint(x: x, y: scaleY - 10))
                    majorTicks.addLine(to: CGPoint(x: x, y: scaleY + 5))
                } else if cent % 10 == 0 {
                    majorTicks.move(to: CGPoint(x: x, y: scaleY - 7))
                    majorTicks.addLine(to: CGPoint(x: x, y: scaleY + 3))
                } else {
                    minorTicks.move(to: CGPoint(x: x, y: scaleY - 3.5))
                    minorTicks.addLine(to: CGPoint(x: x, y: scaleY + 1.5))
                }
            }

            context.stroke(minorTicks, with: .color(NeonPalette.cyberCyan.opacity(0.24)), lineWidth: 0.75)
            context.stroke(majorTicks, with: .color(NeonPalette.cyberCyan.opacity(0.62)), lineWidth: 1.1)

            // Calibrated scale labels (-50, -25, +25, +50) safely positioned above scale bar
            let labelMarks: [(Int, String)] = [(-50, "-50"), (-25, "-25"), (25, "+25"), (50, "+50")]
            for (cent, text) in labelMarks {
                let x = centerX + CGFloat(Double(cent) / 50.0) * (usableW * 0.5)
                let resolved = context.resolve(
                    Text(text)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(NeonPalette.cyberCyan.opacity(0.52))
                )
                context.draw(resolved, at: CGPoint(x: x, y: max(8, scaleY - 16)), anchor: .center)
            }
        }
    }
}

/// Subtle `[   ]` HUD corner brackets framing the Vernier Pitch Horizon.
private struct VernierFrameBrackets: View {
    let isLocked: Bool

    var body: some View {
        Canvas { context, size in
            let padX: CGFloat = 12
            let padY: CGFloat = 4
            let armX: CGFloat = 16
            let armY: CGFloat = 18

            var p = Path()
            // Top-left `[`
            p.move(to: CGPoint(x: padX + armX, y: padY))
            p.addLine(to: CGPoint(x: padX, y: padY))
            p.addLine(to: CGPoint(x: padX, y: padY + armY))
            // Bottom-left `[`
            p.move(to: CGPoint(x: padX, y: size.height - padY - armY))
            p.addLine(to: CGPoint(x: padX, y: size.height - padY))
            p.addLine(to: CGPoint(x: padX + armX, y: size.height - padY))
            // Top-right `]`
            p.move(to: CGPoint(x: size.width - padX - armX, y: padY))
            p.addLine(to: CGPoint(x: size.width - padX, y: padY))
            p.addLine(to: CGPoint(x: size.width - padX, y: padY + armY))
            // Bottom-right `]`
            p.move(to: CGPoint(x: size.width - padX, y: size.height - padY - armY))
            p.addLine(to: CGPoint(x: size.width - padX, y: size.height - padY))
            p.addLine(to: CGPoint(x: size.width - padX - armX, y: size.height - padY))

            let col = isLocked ? NeonPalette.neonEmerald : NeonPalette.cyberCyan
            context.stroke(p, with: .color(col.opacity(isLocked ? 0.58 : 0.28)), lineWidth: 1.2)
        }
    }
}
