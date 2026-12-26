/*
 DIRECTION CONTRACT — PLUCKABUCK (iOS Native Operate Surface)
 THESIS: Holographic cyber-acoustic HUD on pure OLED black (#000000) turning a guitar headstock into a luminous, zero-blur additive vector instrument; rejects skeuomorphic brown wood, cartoon pegs, ad banners, and bottom tab bars.
 OWN-WORLD: #000000 OLED canvas, #00F0FF static wireframe headstock/HUD brackets, #FF2A85 -> #00F0FF -> #00FF9D dynamic pitch spectrum with #FFFFFF core via .plusLighter multi-pass stroking, monospaced numeric telemetry, #090B10 cyber-obsidian native sheets.
 STORY: Open in a dark room, pluck any string hands-free, watch that exact laser string oscillate while a 1.5s oscilloscope stability ribbon settles into the emerald zero-diamond and locks a double-ring halo onto its peg with a haptic tick.
 FIRST VIEWPORT: Single-screen zero-scroll portrait composition: 10% tactical HUD header (tuning pill, AUTO/LOCK, CAPO +N, Settings), 34% bracketed vernier pitch horizon + oversized note readout, 56% neon wireframe headstock (3+3 / 6-in-line) bleeding seamlessly into the bottom OLED edge.
 FORM: Binding user-pinned Holographic Cyber-Acoustic HUD (position 1, brief-locked over concept seed f79cefa4, code-first).
 FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance.
 */

import SwiftUI
import UIKit

/// Single-screen zero-scroll portrait OLED cyberpunk HUD for Pluckabuck.
struct TunerMainView: View {
    @StateObject private var viewModel = TunerViewModel()
    @Environment(\.scenePhase) private var scenePhase

    @State private var isShowingTuningSheet = false
    @State private var isShowingSettingsSheet = false

    var body: some View {
        ZStack {
            // True OLED Black Void Canvas
            NeonPalette.voidBlack
                .ignoresSafeArea()

            // Ultra-subtle static holo-scanlines & tactical corner registration marks (cached once)
            HologramBackdropView()

            // Proportional Zero-Scroll Single-Screen Portrait Composition (10% / 34% / 56%).
            // GeometryReader stays inside the safe area so `geo.safeAreaInsets.bottom` reports the real
            // Face ID home-indicator height (~34pt), while HeadstockView's lower neck bleeds past it.
            GeometryReader { geo in
                let safeH = max(480, geo.size.height)
                let bottomInset = geo.safeAreaInsets.bottom
                let headerHeight = min(64, max(50, safeH * 0.10))
                let vernierHeight = safeH * 0.34
                let headstockHeight = max(220, safeH - headerHeight - vernierHeight)

                VStack(spacing: 0) {
                    // 1. Tactical HUD Header (~10%)
                    tacticalHeader
                        .frame(height: headerHeight)
                        .padding(.horizontal, 16)

                    // 2. Holographic Vernier Pitch Horizon (~34%)
                    VernierMeterCanvas(viewModel: viewModel)
                        .frame(height: vernierHeight)
                        .padding(.horizontal, 4)

                    // 3. Neon Wireframe Guitar Headstock & Sympathetic Laser Strings (~56%, bleeds to bottom glass)
                    HeadstockView(viewModel: viewModel, bottomSafeInset: bottomInset)
                        .frame(height: headstockHeight + bottomInset, alignment: .top)
                }
                .frame(width: geo.size.width, height: safeH, alignment: .top)
            }

            // Operate-mode recovery banner when microphone permission is denied or audio engine errors
            if case .denied = viewModel.permissionState {
                permissionOverlay(
                    title: "MICROPHONE ACCESS REQUIRED",
                    detail: "Pluckabuck measures live string pitch on-device through the microphone. Enable access in iOS Settings to begin tuning.",
                    actionTitle: "OPEN SETTINGS",
                    action: openSystemSettings
                )
            } else if case .audioError(let message) = viewModel.permissionState {
                permissionOverlay(
                    title: "AUDIO INPUT UNAVAILABLE",
                    detail: message,
                    actionTitle: "RETRY AUDIO",
                    action: { viewModel.startAudioIfAuthorized() }
                )
            }
        }
        .statusBarHidden(false)
        .onAppear {
            viewModel.handleScenePhase(scenePhase)
        }
        .onChange(of: scenePhase) { _, newPhase in
            viewModel.handleScenePhase(newPhase)
        }
        .sheet(isPresented: $isShowingTuningSheet) {
            TuningPickerSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(NeonPalette.obsidianSurface)
        }
        .sheet(isPresented: $isShowingSettingsSheet) {
            SettingsSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(NeonPalette.obsidianSurface)
        }
    }

    // MARK: - Tactical HUD Header (~10%)

    private var tacticalHeader: some View {
        HStack(spacing: 8) {
            // Left: Chamfered neon-bordered tuning selector pill
            Button {
                isShowingTuningSheet = true
            } label: {
                HStack(spacing: 7) {
                    Circle()
                        .fill(viewModel.isChromaticMode ? NeonPalette.electricViolet : NeonPalette.cyberCyan)
                        .frame(width: 5.5, height: 5.5)

                    Text(viewModel.activeTuning.shortLabel)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(NeonPalette.whiteCore)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(NeonPalette.cyberCyan)
                }
                .padding(.horizontal, 11)
                .frame(minHeight: 36)
                .background(
                    ChamferedPillShape(chamfer: 7)
                        .fill(NeonPalette.obsidianSurface.opacity(0.9))
                )
                .overlay(
                    ChamferedPillShape(chamfer: 7)
                        .stroke(NeonPalette.cyberCyan.opacity(0.65), lineWidth: 1.1)
                )
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityLabel("Tuning: \(viewModel.activeTuning.name)")
            .accessibilityHint("Opens tuning presets, scale builder, and custom string editor.")

            Spacer(minLength: 4)

            // Right: CAPO +N badge (shown only when Capo > 0)
            if viewModel.capoFret > 0 {
                Button {
                    isShowingSettingsSheet = true
                } label: {
                    Text("CAPO +\(viewModel.capoFret)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .tracking(0.6)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(NeonPalette.neonEmerald)
                        .padding(.horizontal, 8)
                        .frame(minHeight: 34)
                        .background(
                            ChamferedPillShape(chamfer: 5)
                                .fill(NeonPalette.neonEmerald.opacity(0.10))
                        )
                        .overlay(
                            ChamferedPillShape(chamfer: 5)
                                .stroke(NeonPalette.neonEmerald.opacity(0.55), lineWidth: 1.0)
                        )
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityLabel("Capo on fret \(viewModel.capoFret)")
            }

            // Compact AUTO / LOCK mode chip
            Button {
                if viewModel.detectionMode.isLocked {
                    viewModel.setAutoMode()
                } else if !viewModel.isChromaticMode, let active = viewModel.activeStringIndex {
                    viewModel.togglePegLock(active)
                } else if !viewModel.isChromaticMode {
                    viewModel.togglePegLock(0)
                }
            } label: {
                let locked = viewModel.detectionMode.isLocked
                HStack(spacing: 4) {
                    Image(systemName: locked ? "lock.fill" : "dot.radiowaves.left.and.right")
                        .font(.system(size: 10, weight: .bold))
                    Text(locked ? "LOCK" : "AUTO")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(locked ? NeonPalette.cyberMagenta : NeonPalette.cyberCyan)
                .padding(.horizontal, 9)
                .frame(minHeight: 34)
                .background(
                    ChamferedPillShape(chamfer: 5)
                        .fill((locked ? NeonPalette.cyberMagenta : NeonPalette.cyberCyan).opacity(0.10))
                )
                .overlay(
                    ChamferedPillShape(chamfer: 5)
                        .stroke((locked ? NeonPalette.cyberMagenta : NeonPalette.cyberCyan).opacity(0.55), lineWidth: 1.0)
                )
            }
            .disabled(viewModel.isChromaticMode)
            .opacity(viewModel.isChromaticMode ? 0.35 : 1.0)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityLabel(viewModel.detectionMode.isLocked ? "Manual string lock active" : "Automatic string detection")
            .accessibilityHint(viewModel.detectionMode.isLocked ? "Tap to return to automatic string switching." : "Tap to lock onto the current string.")

            // Minimalist wireframe Settings button (44×44pt hit target)
            Button {
                isShowingSettingsSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(NeonPalette.cyberCyan)
                    .frame(width: 36, height: 36)
                    .background(
                        ChamferedPillShape(chamfer: 6)
                            .fill(NeonPalette.obsidianSurface.opacity(0.85))
                    )
                    .overlay(
                        ChamferedPillShape(chamfer: 6)
                            .stroke(NeonPalette.cyberCyan.opacity(0.45), lineWidth: 1.0)
                    )
            }
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .accessibilityLabel("Settings")
            .accessibilityHint("Configure A4 calibration, Capo, haptics, headstock wireframe, and glow intensity.")
        }
    }

    // MARK: - Permission / Audio Recovery Overlay

    private func permissionOverlay(
        title: String,
        detail: String,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        ZStack {
            // Hit-blocking obsidian scrim prevents background peg/header taps while recovery dialog is visible
            NeonPalette.voidBlack.opacity(0.76)
                .ignoresSafeArea()
                .contentShape(Rectangle())

            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "mic.slash")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(NeonPalette.cyberMagenta)
                    Text(title)
                        .font(.caption.monospaced().weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(NeonPalette.whiteCore)
                }

                Text(detail)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(NeonPalette.cyberCyan.opacity(0.78))

                Button(action: action) {
                    Text(actionTitle)
                        .font(.caption.monospaced().weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(NeonPalette.voidBlack)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .background(
                            ChamferedPillShape(chamfer: 6)
                                .fill(NeonPalette.cyberCyan)
                        )
                }
                .padding(.top, 2)
            }
            .padding(20)
            .frame(maxWidth: 340)
            .background(
                ChamferedPillShape(chamfer: 10)
                    .fill(NeonPalette.obsidianSurface.opacity(0.98))
            )
            .overlay(
                ChamferedPillShape(chamfer: 10)
                    .stroke(NeonPalette.cyberMagenta.opacity(0.72), lineWidth: 1.2)
            )
            .padding(.horizontal, 24)
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
