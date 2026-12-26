import SwiftUI

/// Cyber-obsidian native iOS Settings sheet for A4 calibration, Capo, feedback, wireframe geometry, and holo glow.
struct SettingsSheet: View {
    @ObservedObject var viewModel: TunerViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // Calibration & Capo
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("A4 Reference Pitch")
                                .font(.body)
                                .foregroundStyle(NeonPalette.whiteCore)
                            Spacer()
                            Text(String(format: "%.0f HZ", viewModel.a4Reference))
                                .font(.subheadline.monospaced().weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(NeonPalette.cyberCyan)
                        }

                        Slider(
                            value: $viewModel.a4Reference,
                            in: NoteMath.minA4Reference...NoteMath.maxA4Reference,
                            step: 1.0
                        )
                        .tint(NeonPalette.cyberCyan)

                        HStack(spacing: 8) {
                            calibrationChip(hz: 432)
                            calibrationChip(hz: 440)
                            calibrationChip(hz: 442)
                            Spacer()
                        }
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(NeonPalette.obsidianElevated)
                    .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))

                    Stepper(value: $viewModel.capoFret, in: 0...12) {
                        HStack {
                            Text("Capo Fret")
                                .font(.body)
                                .foregroundStyle(NeonPalette.whiteCore)
                            Spacer()
                            Text(viewModel.capoFret == 0 ? "OFF" : "FRET +\(viewModel.capoFret)")
                                .font(.subheadline.monospaced().weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(viewModel.capoFret > 0 ? NeonPalette.neonEmerald : NeonPalette.cyberCyan.opacity(0.65))
                        }
                    }
                    .listRowBackground(NeonPalette.obsidianElevated)
                    .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))
                } header: {
                    sectionHeader("CALIBRATION")
                }

                // Feedback
                Section {
                    Toggle("In-Tune Lock Haptics", isOn: $viewModel.hapticsEnabled)
                        .font(.body)
                        .tint(NeonPalette.cyberCyan)
                        .listRowBackground(NeonPalette.obsidianElevated)
                        .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))

                    Toggle("In-Tune Lock Chime", isOn: $viewModel.inTuneChimeEnabled)
                        .font(.body)
                        .tint(NeonPalette.cyberCyan)
                        .listRowBackground(NeonPalette.obsidianElevated)
                        .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))
                } header: {
                    sectionHeader("FEEDBACK")
                }

                // Holographic Wireframe & Visual Output
                Section {
                    Picker("Headstock Wireframe", selection: $viewModel.headstockStyle) {
                        ForEach(HeadstockStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    .font(.body)
                    .listRowBackground(NeonPalette.obsidianElevated)
                    .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Holo Glow Intensity")
                            .font(.subheadline)
                            .foregroundStyle(NeonPalette.whiteCore)

                        Picker("Holo Glow Intensity", selection: $viewModel.glowIntensity) {
                            ForEach(GlowIntensity.allCases) { level in
                                Text(level.rawValue).tag(level)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(NeonPalette.obsidianElevated)
                    .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))
                } header: {
                    sectionHeader("HOLOGRAPHIC DISPLAY")
                }

                // Session Action
                if !viewModel.sessionLockedStrings.isEmpty {
                    Section {
                        Button {
                            viewModel.resetSessionLocks()
                        } label: {
                            HStack {
                                Image(systemName: "arrow.counterclockwise")
                                Text("Clear Tuned String Halos (\(viewModel.sessionLockedStrings.count)/6)")
                                    .font(.subheadline.monospaced().weight(.semibold))
                            }
                            .frame(minHeight: 44)
                            .foregroundStyle(NeonPalette.cyberMagenta)
                        }
                        .listRowBackground(NeonPalette.obsidianElevated)
                        .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(NeonPalette.obsidianSurface)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(NeonPalette.cyberCyan)
                }
            }
            .toolbarBackground(NeonPalette.obsidianSurface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .tint(NeonPalette.cyberCyan)
    }

    private func calibrationChip(hz: Double) -> some View {
        let isSelected = Int(viewModel.a4Reference.rounded()) == Int(hz)
        return Button {
            viewModel.a4Reference = hz
        } label: {
            Text("\(Int(hz)) HZ")
                .font(.caption.monospaced().weight(.bold))
                .monospacedDigit()
                .foregroundStyle(isSelected ? NeonPalette.voidBlack : NeonPalette.cyberCyan)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(
                    ChamferedPillShape(chamfer: 5)
                        .fill(isSelected ? NeonPalette.cyberCyan : NeonPalette.obsidianSurface)
                )
                .overlay(
                    ChamferedPillShape(chamfer: 5)
                        .stroke(NeonPalette.cyberCyan.opacity(0.45), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption2.monospaced().weight(.bold))
            .tracking(1.3)
            .foregroundStyle(NeonPalette.cyberCyan.opacity(0.72))
    }
}
