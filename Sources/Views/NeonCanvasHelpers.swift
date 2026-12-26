import SwiftUI

/// Color tokens and dynamic pitch interpolation for Pluckabuck's Holographic Cyber-Acoustic HUD.
enum NeonPalette {
    /// True OLED black (`#000000`) — floats neon strokes seamlessly into iPhone glass bezels.
    static let voidBlack = Color(red: 0.0, green: 0.0, blue: 0.0)
    /// Cyber-obsidian sheet surface (`#090B10`).
    static let obsidianSurface = Color(red: 9.0 / 255.0, green: 11.0 / 255.0, blue: 16.0 / 255.0)
    /// Elevated cyber-obsidian control row (`#0F131D`).
    static let obsidianElevated = Color(red: 15.0 / 255.0, green: 19.0 / 255.0, blue: 29.0 / 255.0)
    /// Electric Cyber Cyan (`#00F0FF`) — base wireframe guitar lines & HUD chrome.
    static let cyberCyan = Color(red: 0.0, green: 240.0 / 255.0, blue: 1.0)
    /// Hot Cyber Magenta (`#FF2A85`) — far out-of-tune flat/sharp accent.
    static let cyberMagenta = Color(red: 1.0, green: 42.0 / 255.0, blue: 133.0 / 255.0)
    /// Electric Violet transition bridge (`#8A5CFF`) between magenta and cyan.
    static let electricViolet = Color(red: 138.0 / 255.0, green: 92.0 / 255.0, blue: 1.0)
    /// Hyper-Neon Mint/Emerald (`#00FF9D`) — locked in tune (`within ±3 cents`).
    static let neonEmerald = Color(red: 0.0, green: 1.0, blue: 157.0 / 255.0)
    /// White-hot filament core (`#FFFFFF`).
    static let whiteCore = Color.white

    /// Smoothly shifts Hot Cyber Magenta (`#FF2A85`) -> Electric Violet -> Cyber Cyan (`#00F0FF`)
    /// -> Hyper-Neon Emerald (`#00FF9D`) as absolute cents error approaches zero.
    static func pitchColor(absCents: Double) -> Color {
        if absCents <= 3.0 {
            return neonEmerald
        } else if absCents <= 12.0 {
            let t = (absCents - 3.0) / 9.0
            return lerpRGB(
                from: (0.0, 1.0, 157.0 / 255.0),
                to: (0.0, 240.0 / 255.0, 1.0),
                t: t
            )
        } else if absCents <= 28.0 {
            let t = (absCents - 12.0) / 16.0
            return lerpRGB(
                from: (0.0, 240.0 / 255.0, 1.0),
                to: (138.0 / 255.0, 92.0 / 255.0, 1.0),
                t: t
            )
        } else {
            let t = min(1.0, (absCents - 28.0) / 22.0)
            return lerpRGB(
                from: (138.0 / 255.0, 92.0 / 255.0, 1.0),
                to: (1.0, 42.0 / 255.0, 133.0 / 255.0),
                t: t
            )
        }
    }

    private static func lerpRGB(
        from a: (Double, Double, Double),
        to b: (Double, Double, Double),
        t: Double
    ) -> Color {
        let k = min(max(t, 0.0), 1.0)
        return Color(
            red: a.0 + (b.0 - a.0) * k,
            green: a.1 + (b.1 - a.1) * k,
            blue: a.2 + (b.2 - a.2) * k
        )
    }
}

/// Zero-Blur Multi-Pass Additive Stroking helpers for 60fps GPU-efficient neon bloom in SwiftUI `Canvas`.
///
/// Strictly avoids `.blur(radius:)` and `.shadow()` on animating layers.
/// Uses `GraphicsContext.blendMode = .plusLighter` across three calibrated passes:
/// 1. Outer Neon Aura (`10–14pt`, `0.12` opacity)
/// 2. Mid Halo (`4–5pt`, `0.38` opacity)
/// 3. White-Hot Filament Core (`1.2–1.5pt`, `#FFFFFF` / high-luminance core at `0.95` opacity)
enum NeonCanvas {
    static func strokeNeon(
        in context: inout GraphicsContext,
        path: Path,
        color: Color,
        coreWidth: CGFloat = 1.4,
        auraIntensity: Double = 1.0,
        surge: Double = 1.0,
        whiteCoreMix: Double = 0.95,
        lineCap: CGLineCap = .round,
        lineJoin: CGLineJoin = .round
    ) {
        let clampedSurge = max(0.05, surge)
        let auraScale = auraIntensity * clampedSurge

        let outerWidth = min(14.5, max(9.5, coreWidth * 8.0)) * CGFloat(0.85 + 0.25 * min(clampedSurge, 1.4))
        let midWidth = min(5.5, max(3.6, coreWidth * 3.1))

        // Value-copied GraphicsContext sets additive blending directly on the main render pass
        // with ZERO offscreen `drawLayer` transparency buffers and true additive neon intersections.
        var additive = context
        additive.blendMode = .plusLighter

        // Pass 1: Outer Neon Aura
        additive.stroke(
            path,
            with: .color(color.opacity(min(0.28, 0.12 * auraScale))),
            style: StrokeStyle(lineWidth: outerWidth, lineCap: lineCap, lineJoin: lineJoin)
        )

        // Pass 2: Mid Halo
        additive.stroke(
            path,
            with: .color(color.opacity(min(0.68, 0.38 * auraScale))),
            style: StrokeStyle(lineWidth: midWidth, lineCap: lineCap, lineJoin: lineJoin)
        )

        // Pass 3: White-Hot Filament Core
        let coreColor = whiteCoreMix >= 0.7
            ? NeonPalette.whiteCore.opacity(min(0.98, whiteCoreMix * min(clampedSurge, 1.1)))
            : color.opacity(min(0.95, (0.55 + whiteCoreMix * 0.4) * min(clampedSurge, 1.15)))

        additive.stroke(
            path,
            with: .color(coreColor),
            style: StrokeStyle(lineWidth: coreWidth, lineCap: lineCap, lineJoin: lineJoin)
        )
    }

    static func fillNeonDot(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color,
        auraIntensity: Double = 1.0,
        surge: Double = 1.0
    ) {
        let scale = auraIntensity * max(0.1, surge)
        var additive = context
        additive.blendMode = .plusLighter

        let outerR = radius * 3.4
        let midR = radius * 1.9
        additive.fill(
            Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)),
            with: .color(color.opacity(min(0.24, 0.13 * scale)))
        )
        additive.fill(
            Path(ellipseIn: CGRect(x: center.x - midR, y: center.y - midR, width: midR * 2, height: midR * 2)),
            with: .color(color.opacity(min(0.55, 0.38 * scale)))
        )
        additive.fill(
            Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
            with: .color(NeonPalette.whiteCore.opacity(min(0.96, 0.92 * surge)))
        )
    }
}

/// Crisp 45-degree chamfered tactical HUD badge/pill shape.
struct ChamferedPillShape: Shape {
    var chamfer: CGFloat = 7

    func path(in rect: CGRect) -> Path {
        let c = min(chamfer, min(rect.width, rect.height) * 0.35)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + c))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - c))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + c, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - c))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + c))
        p.closeSubpath()
        return p
    }
}

/// Regular octagonal HUD node contour for holographic tuning peg buttons.
struct OctagonShape: Shape {
    var cutFraction: CGFloat = 0.28

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let cx = w * cutFraction
        let cy = h * cutFraction
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + cx, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - cx, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + cy))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cy))
        p.addLine(to: CGPoint(x: rect.maxX - cx, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + cx, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - cy))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cy))
        p.closeSubpath()
        return p
    }
}

/// Static ultra-subtle OLED tactical HUD backdrop: faint corner brackets, micro-reticle hairlines,
/// and barely visible holo-scanlines (`#00F0FF` at `0.03–0.05` opacity), rasterized once via `.drawingGroup()`.
struct HologramBackdropView: View {
    var body: some View {
        Canvas { context, size in
            // 1. Barely visible horizontal holo-scanlines (0.03 opacity)
            var scanPath = Path()
            let spacing: CGFloat = 6
            var y: CGFloat = 0
            while y < size.height {
                scanPath.move(to: CGPoint(x: 0, y: y))
                scanPath.addLine(to: CGPoint(x: size.width, y: y))
                y += spacing
            }
            context.stroke(scanPath, with: .color(NeonPalette.cyberCyan.opacity(0.032)), lineWidth: 0.5)

            // 2. Vertical center micro-reticle axis hairline
            var axisPath = Path()
            let cx = size.width * 0.5
            axisPath.move(to: CGPoint(x: cx, y: size.height * 0.08))
            axisPath.addLine(to: CGPoint(x: cx, y: size.height * 0.96))
            context.stroke(
                axisPath,
                with: .color(NeonPalette.cyberCyan.opacity(0.045)),
                style: StrokeStyle(lineWidth: 0.6, dash: [3, 9])
            )

            // 3. Outer subtle HUD corner framing brackets
            let insetX: CGFloat = 14
            let topY: CGFloat = 14
            let botY: CGFloat = size.height - 14
            let arm: CGFloat = 18

            var corners = Path()
            // Top-left
            corners.move(to: CGPoint(x: insetX, y: topY + arm))
            corners.addLine(to: CGPoint(x: insetX, y: topY))
            corners.addLine(to: CGPoint(x: insetX + arm, y: topY))
            // Top-right
            corners.move(to: CGPoint(x: size.width - insetX - arm, y: topY))
            corners.addLine(to: CGPoint(x: size.width - insetX, y: topY))
            corners.addLine(to: CGPoint(x: size.width - insetX, y: topY + arm))
            // Bottom-left
            corners.move(to: CGPoint(x: insetX, y: botY - arm))
            corners.addLine(to: CGPoint(x: insetX, y: botY))
            corners.addLine(to: CGPoint(x: insetX + arm, y: botY))
            // Bottom-right
            corners.move(to: CGPoint(x: size.width - insetX - arm, y: botY))
            corners.addLine(to: CGPoint(x: size.width - insetX, y: botY))
            corners.addLine(to: CGPoint(x: size.width - insetX, y: botY - arm))

            context.stroke(corners, with: .color(NeonPalette.cyberCyan.opacity(0.09)), lineWidth: 1.0)
        }
        .drawingGroup()
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
