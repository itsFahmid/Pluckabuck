import QuartzCore
import SwiftUI

/// Single proportional coordinate authority shared across:
/// 1. Static cached wireframe Canvas (`HeadstockStaticWireframeLayer`),
/// 2. Dynamic 60fps laser string & surge Canvas (`TimelineView`), and
/// 3. Interactive 48×48pt holographic tuning peg controls.
///
/// Guarantees exact alignment across iPhone SE, standard 6.1", and Pro Max 6.7"/6.9" screens.
struct HeadstockLayoutGeometry {
    let size: CGSize
    let style: HeadstockStyle
    let bottomSafeInset: CGFloat

    /// Usable safe-area height above the home indicator so interactive pegs never crowd the bottom edge.
    var safeHeight: CGFloat {
        max(160, size.height - bottomSafeInset)
    }

    var centerX: CGFloat {
        switch style {
        case .threePlusThree:
            return size.width * 0.5
        case .sixInLine:
            return size.width * 0.58
        }
    }

    var nutY: CGFloat {
        switch style {
        case .threePlusThree:
            return safeHeight * 0.68
        case .sixInLine:
            return safeHeight * 0.78
        }
    }

    var nutHalfWidth: CGFloat {
        min(size.width * 0.145, 64)
    }

    var neckBottomY: CGFloat {
        size.height + 36
    }

    var neckBottomHalfWidth: CGFloat {
        nutHalfWidth * 1.15
    }

    var headstockHalfWidth: CGFloat {
        min(size.width * 0.215, 96)
    }

    var pegButtonSize: CGFloat { 48 }

    /// Exact tuning post centers inside the headstock wireframe.
    /// Ordered String 6 (index 0, lowest) -> String 1 (index 5, highest).
    func postCenter(for stringIndex: Int) -> CGPoint {
        let cx = centerX
        let h = safeHeight

        switch style {
        case .threePlusThree:
            // Left flank bottom -> top: S6 (0), S5 (1), S4 (2)
            // Right flank top -> bottom: S3 (3), S2 (4), S1 (5)
            let rowBottomY = h * 0.515
            let rowMidY = h * 0.355
            let rowTopY = h * 0.195
            let insetOuter = headstockHalfWidth * 0.62
            let insetMid = headstockHalfWidth * 0.67

            switch stringIndex {
            case 0: return CGPoint(x: cx - insetOuter, y: rowBottomY)
            case 1: return CGPoint(x: cx - insetMid, y: rowMidY)
            case 2: return CGPoint(x: cx - insetOuter, y: rowTopY)
            case 3: return CGPoint(x: cx + insetOuter, y: rowTopY)
            case 4: return CGPoint(x: cx + insetMid, y: rowMidY)
            default: return CGPoint(x: cx + insetOuter, y: rowBottomY)
            }

        case .sixInLine:
            // Authentic right-handed 6-in-line layout:
            // S6 (0) sits closest to the nut (bottom-left); S1 (5) climbs toward the headstock tip (top-left).
            // All 6 posts sit cleanly inside both the outer and inner schematic bevel contours.
            let bottomY = h * 0.685
            let topY = h * 0.145
            let t = CGFloat(stringIndex) / 5.0
            let y = bottomY - t * (bottomY - topY)
            let x = centerX - nutHalfWidth * 0.56 + t * (nutHalfWidth * 1.12)
            return CGPoint(x: x, y: y)
        }
    }

    /// Exact interactive 48×48pt holographic peg node center flanking the headstock.
    func pegCenter(for stringIndex: Int) -> CGPoint {
        let post = postCenter(for: stringIndex)
        switch style {
        case .threePlusThree:
            let isLeft = stringIndex < 3
            let marginX = max(pegButtonSize * 0.5 + 14, size.width * 0.125)
            return CGPoint(x: isLeft ? marginX : (size.width - marginX), y: post.y)

        case .sixInLine:
            // Cleanly spaced vertical rail down the left flank (≥48pt center spacing even on compact SE)
            let topY = max(pegButtonSize * 0.5 + 4, safeHeight * 0.085)
            let bottomY = min(safeHeight - pegButtonSize * 0.5 - 10, safeHeight * 0.815)
            let t = CGFloat(stringIndex) / 5.0
            let y = bottomY - t * (bottomY - topY)
            let marginX = max(pegButtonSize * 0.5 + 14, size.width * 0.135)
            return CGPoint(x: marginX, y: y)
        }
    }

    /// Angled cybernetic circuit-trace leader path linking peg node edge to inner tuning post.
    func circuitLeaderPath(for stringIndex: Int) -> Path {
        let peg = pegCenter(for: stringIndex)
        let post = postCenter(for: stringIndex)
        let pegHalf = pegButtonSize * 0.5
        let postRadius: CGFloat = 7.5
        let isLeft = (style == .sixInLine) || (stringIndex < 3)

        let startX = isLeft ? (peg.x + pegHalf + 1) : (peg.x - pegHalf - 1)
        let endX = isLeft ? (post.x - postRadius) : (post.x + postRadius)
        let midX = startX + (endX - startX) * 0.52

        var p = Path()
        p.move(to: CGPoint(x: startX, y: peg.y))
        if abs(peg.y - post.y) < 1.5 {
            p.addLine(to: CGPoint(x: endX, y: post.y))
        } else {
            // Crisp 45-degree PCB circuit dogleg
            let dy = post.y - peg.y
            let diag = min(abs(endX - startX) * 0.35, abs(dy))
            let bend1X = midX - (isLeft ? diag * 0.5 : -diag * 0.5)
            let bend2X = midX + (isLeft ? diag * 0.5 : -diag * 0.5)
            p.addLine(to: CGPoint(x: bend1X, y: peg.y))
            p.addLine(to: CGPoint(x: bend2X, y: post.y))
            p.addLine(to: CGPoint(x: endX, y: post.y))
        }
        return p
    }

    /// Exact slot on the glowing horizontal nut bar for string `0...5` (left = S6, right = S1).
    func nutSlot(for stringIndex: Int) -> CGPoint {
        let frac = (CGFloat(stringIndex) - 2.5) / 2.5 // -1.0 ... +1.0
        let span = nutHalfWidth * 0.80
        return CGPoint(x: centerX + frac * span, y: nutY)
    }

    /// Exact bottom edge anchor off the lower viewport edge for string `0...5`.
    func neckBottomAnchor(for stringIndex: Int) -> CGPoint {
        let frac = (CGFloat(stringIndex) - 2.5) / 2.5
        let span = neckBottomHalfWidth * 0.80
        return CGPoint(x: centerX + frac * span, y: neckBottomY)
    }

    /// Outer headstock + neck wireframe silhouette path.
    func outerWireframePath() -> Path {
        let cx = centerX
        let h = safeHeight
        let hw = headstockHalfWidth
        var p = Path()

        switch style {
        case .threePlusThree:
            let topY = h * 0.045
            let notchY = h * 0.092
            let shoulderY = h * 0.145
            let cheekBotY = h * 0.565
            let neckJoinY = h * 0.635

            p.move(to: CGPoint(x: cx - neckBottomHalfWidth, y: neckBottomY))
            p.addLine(to: CGPoint(x: cx - nutHalfWidth, y: nutY))
            p.addLine(to: CGPoint(x: cx - nutHalfWidth * 1.12, y: neckJoinY))
            p.addLine(to: CGPoint(x: cx - hw * 0.94, y: cheekBotY))
            p.addLine(to: CGPoint(x: cx - hw, y: shoulderY))
            p.addLine(to: CGPoint(x: cx - hw * 0.62, y: topY))
            p.addLine(to: CGPoint(x: cx - hw * 0.18, y: topY + 11))
            p.addLine(to: CGPoint(x: cx, y: notchY))
            p.addLine(to: CGPoint(x: cx + hw * 0.18, y: topY + 11))
            p.addLine(to: CGPoint(x: cx + hw * 0.62, y: topY))
            p.addLine(to: CGPoint(x: cx + hw, y: shoulderY))
            p.addLine(to: CGPoint(x: cx + hw * 0.94, y: cheekBotY))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 1.12, y: neckJoinY))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth, y: nutY))
            p.addLine(to: CGPoint(x: cx + neckBottomHalfWidth, y: neckBottomY))

        case .sixInLine:
            // Sleek swept cyber-blade 6-in-line headstock framing all 6 posts cleanly inside bevels
            let tipY = h * 0.055
            let upperRightY = h * 0.135
            let lowerRightY = h * 0.695
            let leftBotY = h * 0.725
            let leftTopY = h * 0.105

            p.move(to: CGPoint(x: cx - neckBottomHalfWidth, y: neckBottomY))
            p.addLine(to: CGPoint(x: cx - nutHalfWidth, y: nutY))
            p.addLine(to: CGPoint(x: cx - nutHalfWidth * 1.32, y: leftBotY))
            p.addLine(to: CGPoint(x: cx - nutHalfWidth * 1.15, y: leftTopY))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 0.42, y: tipY))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 1.32, y: upperRightY))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 1.02, y: h * 0.44))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 1.08, y: lowerRightY))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth, y: nutY))
            p.addLine(to: CGPoint(x: cx + neckBottomHalfWidth, y: neckBottomY))
        }

        return p
    }

    /// Secondary inner beveled wireframe contour lines (`#00F0FF` at `0.25` opacity).
    func innerSchematicPath() -> Path {
        let cx = centerX
        let h = safeHeight
        let hw = headstockHalfWidth * 0.82
        var p = Path()

        switch style {
        case .threePlusThree:
            let topY = h * 0.088
            let notchY = h * 0.132
            let shoulderY = h * 0.172
            let cheekBotY = h * 0.545
            let baseY = nutY - 10

            p.move(to: CGPoint(x: cx - nutHalfWidth * 0.78, y: baseY))
            p.addLine(to: CGPoint(x: cx - hw * 0.92, y: cheekBotY))
            p.addLine(to: CGPoint(x: cx - hw, y: shoulderY))
            p.addLine(to: CGPoint(x: cx - hw * 0.60, y: topY))
            p.addLine(to: CGPoint(x: cx, y: notchY))
            p.addLine(to: CGPoint(x: cx + hw * 0.60, y: topY))
            p.addLine(to: CGPoint(x: cx + hw, y: shoulderY))
            p.addLine(to: CGPoint(x: cx + hw * 0.92, y: cheekBotY))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 0.78, y: baseY))

        case .sixInLine:
            p.move(to: CGPoint(x: cx - nutHalfWidth * 0.80, y: nutY - 12))
            p.addLine(to: CGPoint(x: cx - nutHalfWidth * 1.06, y: h * 0.70))
            p.addLine(to: CGPoint(x: cx - nutHalfWidth * 0.90, y: h * 0.135))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 0.40, y: h * 0.09))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 1.06, y: h * 0.155))
            p.addLine(to: CGPoint(x: cx + nutHalfWidth * 0.82, y: nutY - 12))
        }

        return p
    }

    /// Geometric truss-rod cutout emblem centered above the nut.
    func trussRodCutoutPath() -> Path {
        let cx = centerX
        let topY = nutY - (style == .threePlusThree ? safeHeight * 0.145 : safeHeight * 0.12)
        let botY = nutY - 14
        let halfW: CGFloat = 10

        var p = Path()
        p.move(to: CGPoint(x: cx, y: topY))
        p.addLine(to: CGPoint(x: cx + halfW, y: topY + (botY - topY) * 0.34))
        p.addLine(to: CGPoint(x: cx + halfW * 0.65, y: botY))
        p.addLine(to: CGPoint(x: cx - halfW * 0.65, y: botY))
        p.addLine(to: CGPoint(x: cx - halfW, y: topY + (botY - topY) * 0.34))
        p.closeSubpath()
        return p
    }

    /// Fret Y positions below the glowing nut bar.
    var fretYs: [CGFloat] {
        let span = max(40, size.height - nutY)
        switch style {
        case .threePlusThree:
            return [nutY + span * 0.34, nutY + span * 0.68, nutY + span * 0.98]
        case .sixInLine:
            return [nutY + span * 0.48, nutY + span * 0.94]
        }
    }

    func neckHalfWidth(at y: CGFloat) -> CGFloat {
        let progress = max(0, min(1.2, (y - nutY) / max(1, neckBottomY - nutY)))
        return nutHalfWidth + (neckBottomHalfWidth - nutHalfWidth) * progress
    }
}

/// Interactive Neon Wireframe Guitar Headstock & Sympathetic Laser Strings (~56% viewport height).
struct HeadstockView: View {
    /// Pre-allocated string core thicknesses (bass strings 6-4 heavier, treble strings 3-1 finer).
    private static let stringCoreWidths: [CGFloat] = [1.75, 1.60, 1.45, 1.30, 1.18, 1.05]

    @ObservedObject var viewModel: TunerViewModel
    var bottomSafeInset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let layout = HeadstockLayoutGeometry(
                size: geo.size,
                style: viewModel.headstockStyle,
                bottomSafeInset: bottomSafeInset
            )
            let aura = viewModel.glowIntensity.auraMultiplier

            ZStack {
                // LAYER 1: Static Cached Holographic Wireframe (rasterized once via .drawingGroup())
                HeadstockStaticWireframeLayer(
                    layout: layout,
                    auraIntensity: aura,
                    isChromatic: viewModel.isChromaticMode
                )
                .drawingGroup()

                // LAYER 2: Demand-Driven 60fps Sympathetic Laser Strings, Active Circuit Surges & Halos
                TimelineView(.animation(paused: !viewModel.isAnimating)) { _ in
                    Canvas { context, size in
                        let liveLayout = HeadstockLayoutGeometry(
                            size: size,
                            style: viewModel.headstockStyle,
                            bottomSafeInset: bottomSafeInset
                        )
                        let now = CACurrentMediaTime()
                        let (state, _) = viewModel.telemetry.stepAndSnapshot(now: now)
                        drawDynamicHeadstock(
                            context: &context,
                            layout: liveLayout,
                            state: state,
                            sessionLocked: viewModel.sessionLockedStrings,
                            manualLockedIndex: viewModel.detectionMode.lockedStringIndex,
                            isChromatic: viewModel.isChromaticMode,
                            auraIntensity: aura,
                            reduceMotion: reduceMotion
                        )
                    }
                }
                .allowsHitTesting(false)

                // LAYER 3: Interactive 48×48pt Holographic Tuning Peg Nodes (hidden in Chromatic ambient mode)
                if !viewModel.isChromaticMode {
                    let strings = viewModel.effectiveStrings
                    ForEach(0..<min(6, strings.count), id: \.self) { idx in
                        let pegPoint = layout.pegCenter(for: idx)
                        let isActive = viewModel.activeStringIndex == idx && viewModel.isSignalActive
                        let isManualLocked = viewModel.detectionMode.lockedStringIndex == idx
                        let isSessionLocked = viewModel.sessionLockedStrings.contains(idx)

                        HolographicPegNode(
                            stringNumber: 6 - idx,
                            note: strings[idx],
                            isActive: isActive,
                            isInTune: isActive && viewModel.isInTuneVisual,
                            isManualLocked: isManualLocked,
                            isSessionLocked: isSessionLocked,
                            activeColor: livePegColor(for: idx, isActive: isActive, isSessionLocked: isSessionLocked),
                            onTap: { viewModel.togglePegLock(idx) },
                            onPlayReference: { viewModel.playReferenceTone(forStringIndex: idx) }
                        )
                        .position(pegPoint)
                    }
                } else {
                    // Subtle ambient label in Chromatic mode reminding user free 12-tone tracking is active
                    Text("CHROMATIC FREE-TRACKING")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .tracking(1.8)
                        .foregroundStyle(NeonPalette.cyberCyan.opacity(0.48))
                        .position(x: layout.centerX, y: layout.nutY - 42)
                }
            }
        }
    }

    private func livePegColor(for idx: Int, isActive: Bool, isSessionLocked: Bool) -> Color {
        if isActive {
            if viewModel.isInTuneVisual { return NeonPalette.neonEmerald }
            return viewModel.telemetry.read { NeonPalette.pitchColor(absCents: abs($0.smoothedCents)) }
        }
        if isSessionLocked {
            return NeonPalette.neonEmerald
        }
        return NeonPalette.cyberCyan
    }

    // MARK: - Dynamic 60fps Laser Strings & Active Peg Telemetry

    private func drawDynamicHeadstock(
        context: inout GraphicsContext,
        layout: HeadstockLayoutGeometry,
        state: RenderTelemetryState,
        sessionLocked: Set<Int>,
        manualLockedIndex: Int?,
        isChromatic: Bool,
        auraIntensity: Double,
        reduceMotion: Bool
    ) {
        let livePitchColor = state.isSignalActive
            ? NeonPalette.pitchColor(absCents: abs(state.smoothedCents))
            : NeonPalette.cyberCyan

        // 1. Draw all 6 vector guitar strings (thicker bass cores 6-4, finer treble laser 3-1)
        let coreWidths = Self.stringCoreWidths

        for idx in 0..<6 {
            let post = layout.postCenter(for: idx)
            let nut = layout.nutSlot(for: idx)
            let bottom = layout.neckBottomAnchor(for: idx)

            let amp = isChromatic ? 0.0 : state.stringAmplitude(at: idx)
            let phase = state.stringPhase(at: idx)
            let isActive = !isChromatic && state.activeStringIndex == idx && state.isSignalActive
            let isManualLock = !isChromatic && manualLockedIndex == idx
            let isTuned = !isChromatic && sessionLocked.contains(idx)

            let stringColor: Color
            if isActive {
                stringColor = livePitchColor
            } else if amp > 0.01 {
                stringColor = state.isLockedInTune ? NeonPalette.neonEmerald : NeonPalette.cyberCyan
            } else if isTuned {
                stringColor = NeonPalette.neonEmerald
            } else {
                stringColor = NeonPalette.cyberCyan
            }

            // Segment A: Tuning post -> nut slot (subtle shimmer when vibrating)
            var upperPath = Path()
            upperPath.move(to: post)
            if amp > 0.008 && !reduceMotion {
                let mid = CGPoint(x: (post.x + nut.x) * 0.5, y: (post.y + nut.y) * 0.5)
                let shimmer = CGFloat(sin(phase * 1.4) * amp * 1.6)
                upperPath.addQuadCurve(to: nut, control: CGPoint(x: mid.x + shimmer, y: mid.y))
            } else {
                upperPath.addLine(to: nut)
            }

            // Segment B: Nut slot -> bottom edge (physically damped standing-wave transverse oscillation)
            var lowerPath = Path()
            lowerPath.move(to: nut)
            if amp > 0.008 && !reduceMotion {
                let segments = 24
                let maxDisplacement: CGFloat = 9.5 * CGFloat(amp)
                for step in 1...segments {
                    let t = CGFloat(step) / CGFloat(segments)
                    let baseX = nut.x + (bottom.x - nut.x) * t
                    let baseY = nut.y + (bottom.y - nut.y) * t
                    // Standing-wave fundamental + subtle 2nd harmonic envelope anchored tightly at nut (t = 0)
                    let fundamental = sin(Double(t) * Double.pi * 0.92) * sin(phase)
                    let harmonic2 = sin(Double(t) * Double.pi * 1.85) * sin(phase * 2.0 + 0.7) * 0.24
                    let dx = maxDisplacement * CGFloat(fundamental + harmonic2)
                    lowerPath.addLine(to: CGPoint(x: baseX + dx, y: baseY))
                }
            } else {
                lowerPath.addLine(to: bottom)
            }

            if isActive || amp > 0.01 {
                let surge = 0.85 + amp * 0.95
                // Draw upper & lower laser string with white-hot core + neon aura
                NeonCanvas.strokeNeon(
                    in: &context,
                    path: upperPath,
                    color: stringColor,
                    coreWidth: coreWidths[idx],
                    auraIntensity: auraIntensity,
                    surge: surge * 0.9,
                    whiteCoreMix: 0.94
                )
                NeonCanvas.strokeNeon(
                    in: &context,
                    path: lowerPath,
                    color: stringColor,
                    coreWidth: coreWidths[idx] * 1.12,
                    auraIntensity: auraIntensity,
                    surge: surge * 1.25,
                    whiteCoreMix: 0.98
                )
            } else {
                // Calm resting wireframe string
                let restOpacity: Double = isTuned ? 0.56 : (isManualLock ? 0.65 : 0.34)
                context.stroke(upperPath, with: .color(stringColor.opacity(restOpacity)), lineWidth: coreWidths[idx])
                context.stroke(lowerPath, with: .color(stringColor.opacity(restOpacity * 1.15)), lineWidth: coreWidths[idx])
            }

            // 2. Active Circuit-Trace Leader & Tuning Post Surge
            if !isChromatic && (isActive || isTuned || isManualLock) {
                let leader = layout.circuitLeaderPath(for: idx)
                let leaderColor = isActive ? livePitchColor : (isTuned ? NeonPalette.neonEmerald : NeonPalette.cyberCyan)
                let leaderSurge = isActive ? 1.25 : 0.65

                NeonCanvas.strokeNeon(
                    in: &context,
                    path: leader,
                    color: leaderColor,
                    coreWidth: isActive ? 1.45 : 1.1,
                    auraIntensity: auraIntensity,
                    surge: leaderSurge,
                    whiteCoreMix: isActive ? 0.92 : 0.55
                )

                // Illuminated tuning post ring + glowing pin
                let postR: CGFloat = 7.5
                let postRect = CGRect(x: post.x - postR, y: post.y - postR, width: postR * 2, height: postR * 2)
                NeonCanvas.strokeNeon(
                    in: &context,
                    path: Path(ellipseIn: postRect),
                    color: leaderColor,
                    coreWidth: isActive ? 1.5 : 1.1,
                    auraIntensity: auraIntensity,
                    surge: leaderSurge,
                    whiteCoreMix: isActive ? 0.95 : 0.6
                )
                if isActive {
                    NeonCanvas.fillNeonDot(
                        in: &context,
                        center: post,
                        radius: 2.8,
                        color: leaderColor,
                        auraIntensity: auraIntensity,
                        surge: 1.2
                    )
                }
            }

            // 3. Session Lock Halo (steady emerald double-ring reticle around tuned peg;
            //    tighter clearance in 6-in-line mode so adjacent pegs never overlap on iPhone SE)
            if !isChromatic && isTuned {
                let peg = layout.pegCenter(for: idx)
                let haloPad: CGFloat = layout.style == .sixInLine ? 2.8 : 5.5
                let rOuter: CGFloat = layout.pegButtonSize * 0.5 + haloPad
                let outerRect = CGRect(x: peg.x - rOuter, y: peg.y - rOuter, width: rOuter * 2, height: rOuter * 2)
                NeonCanvas.strokeNeon(
                    in: &context,
                    path: OctagonShape().path(in: outerRect),
                    color: NeonPalette.neonEmerald,
                    coreWidth: 1.15,
                    auraIntensity: auraIntensity,
                    surge: isActive ? 1.15 : 0.85,
                    whiteCoreMix: 0.72
                )
            }

            // 4. Directional Micro-Arc Chevron on the Active Peg ONLY when out of tune
            if isActive && !state.isLockedInTune && abs(state.smoothedCents) > 3.0 {
                let peg = layout.pegCenter(for: idx)
                let tuneUp = state.smoothedCents < 0
                drawDirectionalMicroArc(
                    in: &context,
                    center: peg,
                    style: layout.style,
                    pegHalfSize: layout.pegButtonSize * 0.5,
                    tuneUp: tuneUp,
                    color: livePitchColor,
                    auraIntensity: auraIntensity
                )
            }
        }
    }

    private func drawDirectionalMicroArc(
        in context: inout GraphicsContext,
        center: CGPoint,
        style: HeadstockStyle,
        pegHalfSize: CGFloat,
        tuneUp: Bool,
        color: Color,
        auraIntensity: Double
    ) {
        if style == .sixInLine {
            // Compact outer-left directional arc & chevron so vertical neighbors on SE never collide
            let radius = pegHalfSize + 6.5
            let startAngle: Angle = .degrees(142)
            let endAngle: Angle = .degrees(218)
            var arc = Path()
            arc.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)

            let arrowX = center.x - radius - 2.0
            let arrowY = tuneUp ? (center.y - 7.0) : (center.y + 7.0)
            let dir: CGFloat = tuneUp ? 1 : -1
            var chevron = Path()
            chevron.move(to: CGPoint(x: arrowX - 3.5, y: arrowY + 3.5 * dir))
            chevron.addLine(to: CGPoint(x: arrowX, y: arrowY))
            chevron.addLine(to: CGPoint(x: arrowX + 3.5, y: arrowY + 3.5 * dir))

            NeonCanvas.strokeNeon(
                in: &context,
                path: arc,
                color: color,
                coreWidth: 1.2,
                auraIntensity: auraIntensity,
                surge: 1.05,
                whiteCoreMix: 0.85
            )
            NeonCanvas.strokeNeon(
                in: &context,
                path: chevron,
                color: color,
                coreWidth: 1.35,
                auraIntensity: auraIntensity,
                surge: 1.15,
                whiteCoreMix: 0.92
            )
            return
        }

        // 3+3 Classic: upper arc (-128°..-52°) for TUNE UP; lower arc (+52°..+128°) for TUNE DOWN.
        let radius = pegHalfSize + 9.5
        let startAngle: Angle = tuneUp ? .degrees(-128) : .degrees(52)
        let endAngle: Angle = tuneUp ? .degrees(-52) : .degrees(128)

        var arc = Path()
        arc.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)

        let apexY = tuneUp ? (center.y - radius - 3.5) : (center.y + radius + 3.5)
        let dir: CGFloat = tuneUp ? 1 : -1
        var chevron = Path()
        chevron.move(to: CGPoint(x: center.x - 4.5, y: apexY + 3.5 * dir))
        chevron.addLine(to: CGPoint(x: center.x, y: apexY))
        chevron.addLine(to: CGPoint(x: center.x + 4.5, y: apexY + 3.5 * dir))

        NeonCanvas.strokeNeon(
            in: &context,
            path: arc,
            color: color,
            coreWidth: 1.25,
            auraIntensity: auraIntensity,
            surge: 1.05,
            whiteCoreMix: 0.85
        )
        NeonCanvas.strokeNeon(
            in: &context,
            path: chevron,
            color: color,
            coreWidth: 1.35,
            auraIntensity: auraIntensity,
            surge: 1.15,
            whiteCoreMix: 0.92
        )
    }
}

/// Static glowing neon wireframe headstock layer cached once via `.drawingGroup()`.
private struct HeadstockStaticWireframeLayer: View {
    let layout: HeadstockLayoutGeometry
    let auraIntensity: Double
    let isChromatic: Bool

    var body: some View {
        Canvas { context, _ in
            // 1. Secondary inner beveled schematic contour lines (`#00F0FF` at `0.25` opacity)
            let innerPath = layout.innerSchematicPath()
            context.stroke(
                innerPath,
                with: .color(NeonPalette.cyberCyan.opacity(0.25)),
                style: StrokeStyle(lineWidth: 1.0, lineJoin: .round)
            )

            // 2. Geometric truss-rod cutout emblem
            let trussPath = layout.trussRodCutoutPath()
            context.stroke(
                trussPath,
                with: .color(NeonPalette.cyberCyan.opacity(0.32)),
                style: StrokeStyle(lineWidth: 1.0, lineJoin: .round)
            )

            // 3. Primary Electric Cyber Cyan outer headstock + neck contour (zero-blur additive neon)
            let outerPath = layout.outerWireframePath()
            NeonCanvas.strokeNeon(
                in: &context,
                path: outerPath,
                color: NeonPalette.cyberCyan,
                coreWidth: 1.5,
                auraIntensity: auraIntensity,
                surge: 0.95,
                whiteCoreMix: 0.85
            )

            // 4. Glowing horizontal Nut Bar
            var nutPath = Path()
            nutPath.move(to: CGPoint(x: layout.centerX - layout.nutHalfWidth - 3, y: layout.nutY))
            nutPath.addLine(to: CGPoint(x: layout.centerX + layout.nutHalfWidth + 3, y: layout.nutY))
            NeonCanvas.strokeNeon(
                in: &context,
                path: nutPath,
                color: NeonPalette.cyberCyan,
                coreWidth: 2.0,
                auraIntensity: auraIntensity,
                surge: 1.05,
                whiteCoreMix: 0.94
            )

            // 5. Faint upper fret lines + geometric diamond inlay between frets 1 and 2
            let frets = layout.fretYs
            for (idx, fretY) in frets.enumerated() {
                let halfW = layout.neckHalfWidth(at: fretY) - 2
                var fretPath = Path()
                fretPath.move(to: CGPoint(x: layout.centerX - halfW, y: fretY))
                fretPath.addLine(to: CGPoint(x: layout.centerX + halfW, y: fretY))
                context.stroke(
                    fretPath,
                    with: .color(NeonPalette.cyberCyan.opacity(max(0.14, 0.28 - Double(idx) * 0.06))),
                    lineWidth: 1.0
                )
            }

            if frets.count >= 2 {
                let inlayY = (frets[0] + frets[1]) * 0.5
                var inlay = Path()
                inlay.move(to: CGPoint(x: layout.centerX, y: inlayY - 5))
                inlay.addLine(to: CGPoint(x: layout.centerX + 3.8, y: inlayY))
                inlay.addLine(to: CGPoint(x: layout.centerX, y: inlayY + 5))
                inlay.addLine(to: CGPoint(x: layout.centerX - 3.8, y: inlayY))
                inlay.closeSubpath()
                context.stroke(inlay, with: .color(NeonPalette.cyberCyan.opacity(0.24)), lineWidth: 0.9)
            }

            // 6. Base cyan circuit-trace leader lines & tuning post sockets
            for idx in 0..<6 {
                let post = layout.postCenter(for: idx)
                let postR: CGFloat = 7.5
                let postRect = CGRect(x: post.x - postR, y: post.y - postR, width: postR * 2, height: postR * 2)

                if !isChromatic {
                    let leader = layout.circuitLeaderPath(for: idx)
                    context.stroke(
                        leader,
                        with: .color(NeonPalette.cyberCyan.opacity(0.32)),
                        style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round)
                    )
                }

                context.stroke(
                    Path(ellipseIn: postRect),
                    with: .color(NeonPalette.cyberCyan.opacity(0.55)),
                    lineWidth: 1.2
                )
                let innerR: CGFloat = 2.2
                context.fill(
                    Path(ellipseIn: CGRect(x: post.x - innerR, y: post.y - innerR, width: innerR * 2, height: innerR * 2)),
                    with: .color(NeonPalette.cyberCyan.opacity(0.65))
                )
            }
        }
    }
}

/// Interactive 48×48pt octagonal holographic HUD tuning peg node.
/// - Single tap: lock/unlock detection onto this string.
/// - Long press (or double tap): play synthesized reference pluck through the speaker.
private struct HolographicPegNode: View {
    let stringNumber: Int
    let note: Note
    let isActive: Bool
    let isInTune: Bool
    let isManualLocked: Bool
    let isSessionLocked: Bool
    let activeColor: Color
    let onTap: () -> Void
    let onPlayReference: () -> Void

    @GestureState private var isPressing = false

    var body: some View {
        ZStack {
            // Subtle dark obsidian interior so note text remains razor-sharp over background lines
            OctagonShape()
                .fill(isActive ? activeColor.opacity(0.14) : NeonPalette.obsidianSurface.opacity(0.92))

            // Primary neon border
            OctagonShape()
                .stroke(
                    borderColor,
                    lineWidth: isActive ? 1.8 : (isManualLocked || isSessionLocked ? 1.5 : 1.1)
                )

            // Crisp note + octave readout (e.g. "E2", "F#3")
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 0.5) {
                    Text(note.letter)
                        .font(.system(size: 14.5, weight: .bold, design: .rounded))
                    if !note.accidental.isEmpty {
                        Text(note.accidental)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .baselineOffset(3)
                    }
                    Text("\(note.octave)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(textColor.opacity(0.78))
                }
                .foregroundStyle(textColor)

                // Micro status dot when manually locked onto this string
                if isManualLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 7.5, weight: .bold))
                        .foregroundStyle(NeonPalette.cyberCyan)
                        .padding(.top, 1)
                }
            }
        }
        .frame(width: 48, height: 48)
        .scaleEffect(isPressing ? 0.93 : 1.0)
        .animation(.easeOut(duration: 0.12), value: isPressing)
        .contentShape(Rectangle())
        .highPriorityGesture(
            TapGesture(count: 2).onEnded {
                onPlayReference()
            }
        )
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.35)
                .updating($isPressing) { current, state, _ in
                    state = current
                }
                .onEnded { _ in
                    onPlayReference()
                }
        )
        .onTapGesture {
            onTap()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("Activate to lock or unlock tuning on this string. Use rotor Actions to play a reference tone.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Play Reference Tone") {
            onPlayReference()
        }
    }

    private var borderColor: Color {
        if isActive { return activeColor }
        if isSessionLocked { return NeonPalette.neonEmerald.opacity(0.92) }
        if isManualLocked { return NeonPalette.cyberCyan }
        return NeonPalette.cyberCyan.opacity(0.55)
    }

    private var textColor: Color {
        if isActive { return NeonPalette.whiteCore }
        if isSessionLocked { return NeonPalette.neonEmerald }
        return NeonPalette.whiteCore.opacity(0.88)
    }

    private var accessibilityLabel: String {
        var parts = ["String \(stringNumber)", note.shortName]
        if isManualLocked { parts.append("locked") }
        if isSessionLocked { parts.append("in tune") }
        return parts.joined(separator: ", ")
    }
}
