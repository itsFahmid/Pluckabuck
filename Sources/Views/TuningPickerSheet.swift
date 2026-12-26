import SwiftUI

/// Cyber-obsidian native iOS bottom sheet for Presets, Algorithmic Scale Builder, and Custom 6-string tunings.
struct TuningPickerSheet: View {
    @ObservedObject var viewModel: TunerViewModel
    @Environment(\.dismiss) private var dismiss

    enum Tab: String, CaseIterable, Identifiable {
        case presets = "Presets"
        case scaleBuilder = "Scale Builder"
        case custom = "Custom"

        var id: String { rawValue }
    }

    @State private var selectedTab: Tab = .presets

    // Scale Builder state
    @State private var selectedRoot: PitchClass = .d
    @State private var selectedQuality: ScaleQuality = .major

    // Custom 6-string editor state
    @State private var customName: String = ""
    @State private var draftStrings: [Note] = TuningLibrary.standard.strings

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Native iOS segmented tab bar
                Picker("Tuning Source", selection: $selectedTab) {
                    ForEach(Tab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)

                hairlineDivider

                Group {
                    switch selectedTab {
                    case .presets:
                        presetsTab
                    case .scaleBuilder:
                        scaleBuilderTab
                    case .custom:
                        customTab
                    }
                }
            }
            .background(NeonPalette.obsidianSurface)
            .navigationTitle("Tunings")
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
            .onAppear {
                if viewModel.activeTuning.strings.count == 6 {
                    draftStrings = viewModel.activeTuning.strings
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(NeonPalette.cyberCyan)
    }

    // MARK: - Tab 1: Native Grouped Presets List with Swipe-to-Delete

    private var presetsTab: some View {
        List {
            if !viewModel.customTunings.isEmpty {
                presetSection(title: "SAVED CUSTOM", tunings: viewModel.customTunings, allowDelete: true)
            }

            presetSection(title: "STANDARD & DROP", tunings: TuningLibrary.presets(in: .standardAndDrop))
            presetSection(title: "OPEN MAJOR", tunings: TuningLibrary.presets(in: .openMajor))
            presetSection(title: "OPEN MINOR", tunings: TuningLibrary.presets(in: .openMinor))
            presetSection(title: "ALTERNATE & MODAL", tunings: TuningLibrary.presets(in: .alternateModal))
            presetSection(title: "CHROMATIC", tunings: TuningLibrary.presets(in: .chromatic))
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(NeonPalette.obsidianSurface)
    }

    private func presetSection(
        title: String,
        tunings: [GuitarTuning],
        allowDelete: Bool = false
    ) -> some View {
        Section {
            ForEach(tunings) { tuning in
                let isSelected = viewModel.activeTuning.id == tuning.id

                Button {
                    viewModel.selectTuning(tuning)
                    dismiss()
                } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(tuning.name)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(isSelected ? NeonPalette.neonEmerald : NeonPalette.whiteCore)

                            Text(tuning.noteSummary)
                                .font(.caption.monospaced().weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(NeonPalette.cyberCyan.opacity(0.72))
                        }
                        Spacer()

                        if isSelected {
                            Image(systemName: "checkmark.diamond.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(NeonPalette.neonEmerald)
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(NeonPalette.obsidianElevated)
                .listRowSeparatorTint(NeonPalette.cyberCyan.opacity(0.18))
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    if allowDelete {
                        Button(role: .destructive) {
                            viewModel.deleteCustomTuning(id: tuning.id)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .tint(NeonPalette.cyberMagenta)
                    }
                }
            }
        } header: {
            sectionHeader(title)
        }
    }

    // MARK: - Tab 2: Any-Scale Open Voicing Generator

    private var scaleBuilderTab: some View {
        let generatedNotes = ScaleVoicingGenerator.generateVoicing(root: selectedRoot, quality: selectedQuality)

        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Root Note Grid (C .. B)
                VStack(alignment: .leading, spacing: 8) {
                    sectionHeader("ROOT NOTE")

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(PitchClass.allCases) { pc in
                            let isSelected = pc == selectedRoot
                            Button {
                                selectedRoot = pc
                            } label: {
                                Text(pc.displayName)
                                    .font(.subheadline.monospaced().weight(.bold))
                                    .foregroundStyle(isSelected ? NeonPalette.voidBlack : NeonPalette.whiteCore)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(
                                        ChamferedPillShape(chamfer: 5)
                                            .fill(isSelected ? NeonPalette.cyberCyan : NeonPalette.obsidianElevated)
                                    )
                                    .overlay(
                                        ChamferedPillShape(chamfer: 5)
                                            .stroke(NeonPalette.cyberCyan.opacity(isSelected ? 1.0 : 0.25), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Scale / Chord Quality Selector
                VStack(alignment: .leading, spacing: 8) {
                    sectionHeader("SCALE / CHORD QUALITY")

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 8)], spacing: 8) {
                        ForEach(ScaleQuality.allCases) { quality in
                            let isSelected = quality == selectedQuality
                            Button {
                                selectedQuality = quality
                            } label: {
                                Text(quality.rawValue)
                                    .font(.footnote.monospaced().weight(.semibold))
                                    .foregroundStyle(isSelected ? NeonPalette.voidBlack : NeonPalette.whiteCore)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(
                                        ChamferedPillShape(chamfer: 5)
                                            .fill(isSelected ? NeonPalette.neonEmerald : NeonPalette.obsidianElevated)
                                    )
                                    .overlay(
                                        ChamferedPillShape(chamfer: 5)
                                            .stroke((isSelected ? NeonPalette.neonEmerald : NeonPalette.cyberCyan).opacity(isSelected ? 1.0 : 0.25), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Generated 6-String Playable Voicing Preview
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        sectionHeader("GENERATED 6-STRING VOICING")

                        Spacer()

                        Button {
                            viewModel.previewVoicingArpeggio(generatedNotes)
                        } label: {
                            Label("Strum", systemImage: "speaker.wave.2")
                                .font(.caption.monospaced().weight(.bold))
                                .foregroundStyle(NeonPalette.cyberCyan)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 6) {
                        ForEach(Array(generatedNotes.enumerated()), id: \.offset) { idx, note in
                            Button {
                                viewModel.previewReferenceNote(note)
                            } label: {
                                VStack(spacing: 4) {
                                    Text("S\(6 - idx)")
                                        .font(.caption2.monospaced().weight(.semibold))
                                        .foregroundStyle(NeonPalette.cyberCyan.opacity(0.62))
                                    Text(note.shortName)
                                        .font(.subheadline.monospaced().weight(.bold))
                                        .monospacedDigit()
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                        .foregroundStyle(NeonPalette.whiteCore)
                                }
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .background(NeonPalette.obsidianElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(NeonPalette.cyberCyan.opacity(0.32), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("String \(6 - idx), \(note.shortName), tap to preview tone")
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            let generated = ScaleVoicingGenerator.makeTuning(root: selectedRoot, quality: selectedQuality)
                            viewModel.selectTuning(generated)
                            dismiss()
                        } label: {
                            Text("APPLY \(selectedRoot.displayName.uppercased()) \(selectedQuality.shortHudTag)")
                                .font(.footnote.monospaced().weight(.bold))
                                .tracking(1.0)
                                .foregroundStyle(NeonPalette.voidBlack)
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(
                                    ChamferedPillShape(chamfer: 6)
                                        .fill(NeonPalette.neonEmerald)
                                )
                        }
                        .buttonStyle(.plain)

                        Button {
                            let title = "\(selectedRoot.displayName) \(selectedQuality.rawValue)"
                            viewModel.saveCustomTuning(name: title, strings: generatedNotes)
                            dismiss()
                        } label: {
                            Image(systemName: "bookmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(NeonPalette.cyberCyan)
                                .frame(width: 48, height: 46)
                                .background(
                                    ChamferedPillShape(chamfer: 6)
                                        .fill(NeonPalette.obsidianElevated)
                                )
                                .overlay(
                                    ChamferedPillShape(chamfer: 6)
                                        .stroke(NeonPalette.cyberCyan.opacity(0.5), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Save generated voicing to Custom tunings")
                    }
                    .padding(.top, 4)
                }
            }
            .padding(16)
        }
    }

    // MARK: - Tab 3: Independent 6-String Custom Editor

    private var customTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Custom Tuning Name
                VStack(alignment: .leading, spacing: 6) {
                    sectionHeader("TUNING NAME")

                    TextField("e.g. Nick Drake CGCFCE", text: $customName)
                        .font(.body)
                        .foregroundStyle(NeonPalette.whiteCore)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(NeonPalette.obsidianElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(NeonPalette.cyberCyan.opacity(0.28), lineWidth: 1)
                        )
                }

                // 6-String Independent Pitch & Octave Controls (Low String 6 -> High String 1)
                VStack(spacing: 0) {
                    ForEach(0..<6, id: \.self) { idx in
                        let note = draftStrings[idx]
                        HStack(spacing: 8) {
                            Text("STR \(6 - idx)")
                                .font(.caption.monospaced().weight(.bold))
                                .foregroundStyle(NeonPalette.cyberCyan.opacity(0.78))
                                .frame(minWidth: 46, alignment: .leading)

                            Button {
                                viewModel.previewReferenceNote(note)
                            } label: {
                                Image(systemName: "speaker.wave.2")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(NeonPalette.cyberCyan)
                                    .frame(width: 44, height: 44)
                                    .background(NeonPalette.obsidianSurface)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(NeonPalette.cyberCyan.opacity(0.35), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Preview String \(6 - idx), \(note.shortName)")

                            Spacer()

                            Button {
                                let lowered = note.transposed(semitones: -1)
                                draftStrings[idx] = lowered
                                viewModel.previewReferenceNote(lowered)
                            } label: {
                                Image(systemName: "minus")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(NeonPalette.whiteCore)
                                    .frame(width: 44, height: 44)
                                    .background(NeonPalette.obsidianSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(NeonPalette.cyberCyan.opacity(0.3), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Lower String \(6 - idx) by one semitone")

                            Text(note.shortName)
                                .font(.headline.monospaced().weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(NeonPalette.whiteCore)
                                .frame(minWidth: 46, alignment: .center)

                            Button {
                                let raised = note.transposed(semitones: 1)
                                draftStrings[idx] = raised
                                viewModel.previewReferenceNote(raised)
                            } label: {
                                Image(systemName: "plus")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(NeonPalette.whiteCore)
                                    .frame(width: 44, height: 44)
                                    .background(NeonPalette.obsidianSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(NeonPalette.cyberCyan.opacity(0.3), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Raise String \(6 - idx) by one semitone")
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .frame(minHeight: 54)

                        if idx < 5 {
                            hairlineDivider
                                .padding(.leading, 12)
                        }
                    }
                }
                .background(NeonPalette.obsidianElevated)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(NeonPalette.cyberCyan.opacity(0.18), lineWidth: 1)
                )

                Button {
                    viewModel.saveCustomTuning(name: customName, strings: draftStrings)
                    customName = ""
                    dismiss()
                } label: {
                    Text("SAVE & ACTIVATE CUSTOM TUNING")
                        .font(.footnote.monospaced().weight(.bold))
                        .tracking(1.0)
                        .foregroundStyle(NeonPalette.voidBlack)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(
                            ChamferedPillShape(chamfer: 6)
                                .fill(NeonPalette.cyberCyan)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption2.monospaced().weight(.bold))
            .tracking(1.3)
            .foregroundStyle(NeonPalette.cyberCyan.opacity(0.72))
    }

    private var hairlineDivider: some View {
        Rectangle()
            .fill(NeonPalette.cyberCyan.opacity(0.18))
            .frame(height: 0.75)
    }
}
