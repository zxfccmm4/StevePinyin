import SwiftUI

struct DuplicateDetectionView: View {
    let showsDismissButton: Bool
    @State private var duplicateManager = DuplicateContactManager()
    @State private var showDeleteConfirmation = false
    @State private var showDetectionSettings = false
    @Environment(\.dismiss) private var dismiss

    init(showsDismissButton: Bool = false) {
        self.showsDismissButton = showsDismissButton
    }

    private var isReadyToScan: Bool {
        !duplicateManager.isDetecting &&
            !duplicateManager.duplicateResult.hasCompleted &&
            duplicateManager.duplicateResult.duplicateGroups.isEmpty
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                if duplicateManager.isDetecting {
                    DetectionProgressView(progress: duplicateManager.detectionProgress)
                        .transition(.opacity)
                } else if duplicateManager.duplicateResult.hasCompleted && duplicateManager.duplicateResult.duplicateGroups.isEmpty {
                    DuplicateEmptyStateCard(
                        systemImage: "checkmark.circle.fill",
                        tint: .green,
                        title: NSLocalizedString("No Duplicates Found", comment: ""),
                        subtitle: NSLocalizedString("Great! Your contacts are clean and organized. No duplicate contacts were found in your address book.", comment: ""),
                        buttonTitle: NSLocalizedString("New Detection", comment: ""),
                        buttonIcon: "arrow.counterclockwise"
                    ) {
                        HapticManager.light()
                        duplicateManager.clearResults()
                    }
                } else if duplicateManager.duplicateResult.duplicateGroups.isEmpty {
                    sunlitScanReadyHero
                    detectionScopeSection
                } else {
                    DuplicateResultsSummaryCard(duplicateManager: duplicateManager)

                    ForEach($duplicateManager.duplicateResult.duplicateGroups) { $group in
                        DuplicateGroupCard(group: $group)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 32)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(NSLocalizedString("Duplicate Detection", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if isReadyToScan {
                startScanFloatingBar
            } else if !duplicateManager.isDetecting, duplicateManager.duplicateResult.selectedCount > 0 {
                selectionActionBar
            }
        }
        .overlay {
            if duplicateManager.isDeleting {
                DuplicateDeletingOverlay(duplicateManager: duplicateManager)
            }
        }
        .toolbar {
            if showsDismissButton {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(NSLocalizedString("Close", comment: ""))
                }
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                if duplicateManager.isDetecting {
                    Button(NSLocalizedString("Cancel", comment: "")) {
                        duplicateManager.cancelDetection()
                    }
                } else {
                    if !duplicateManager.duplicateResult.duplicateGroups.isEmpty {
                        Button {
                            HapticManager.light()
                            duplicateManager.clearResults()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                        }
                    }

                    Button {
                        HapticManager.light()
                        showDetectionSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityLabel(NSLocalizedString("Detection Settings", comment: ""))
                }
            }
        }
        .sheet(isPresented: $showDetectionSettings) {
            DetectionSettingsSheet(duplicateManager: duplicateManager)
        }
        .task {
            if let groups = IntentRouter.shared.consumePendingDuplicateGroups() {
                duplicateManager.applyDetectedGroups(groups)
            }
        }
        .confirmationDialog(
            NSLocalizedString("Delete Selected Duplicates", comment: ""),
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(NSLocalizedString("Delete", comment: ""), role: .destructive) {
                Task {
                    let summary = await duplicateManager.deleteSelectedDuplicates()
                    if summary.failedCount > 0 {
                        HapticManager.error()
                    } else if summary.deletedCount > 0 {
                        HapticManager.success()
                    }
                }
            }
            Button(NSLocalizedString("Cancel", comment: ""), role: .cancel) {}
        } message: {
            Text(NSLocalizedString("This will permanently delete the selected duplicate contacts. This action cannot be undone.", comment: ""))
        }
        .alert(NSLocalizedString("Error", comment: ""), isPresented: $duplicateManager.showingAlert) {
            Button(NSLocalizedString("OK", comment: ""), role: .cancel) {}
        } message: {
            Text(duplicateManager.alertMessage)
        }
    }

    private var sunlitScanReadyHero: some View {
        LuminousHeroCard(cornerRadius: 26, padding: 18, accent: .orange) {
            HStack(spacing: 14) {
                SystemIconBadge(
                    systemImage: "person.2.badge.gearshape.fill",
                    tint: .orange,
                    size: 48,
                    cornerRadius: 14,
                    style: .filled
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(NSLocalizedString("Ready to Scan", comment: ""))
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)

                    Text(String(localized: "duplicate_ready_readonly_note"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
        }
    }

    private var detectionScopeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "duplicate_detection_scope_header")) {
                Text("\(duplicateManager.selectedDuplicateTypes.count) / \(DuplicateType.allCases.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.blue)
            }

            GlassSectionCard(cornerRadius: 24, padding: 14) {
                VStack(spacing: 4) {
                    ForEach(Array(DuplicateType.allCases.enumerated()), id: \.element) { index, type in
                        let isEnabled = duplicateManager.selectedDuplicateTypes.contains(type)
                        let tint = tintColor(for: type)
                        Button {
                            HapticManager.selection()
                            toggleDuplicateType(type)
                        } label: {
                            HStack(spacing: 14) {
                                SystemIconBadge(
                                    systemImage: symbolName(for: type),
                                    tint: tint,
                                    size: 36,
                                    cornerRadius: 10,
                                    style: isEnabled ? .filled : .tinted
                                )

                                Text(type.displayName)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)

                                Spacer(minLength: 8)

                                Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(isEnabled ? tint : Color(.tertiaryLabel))
                            }
                            .padding(.vertical, 6)
                            .contentShape(.rect)
                        }
                        .buttonStyle(TactileRowButtonStyle())

                        if index < DuplicateType.allCases.count - 1 {
                            InsetRowDivider()
                        }
                    }
                }
            }
        }
    }

    private func symbolName(for type: DuplicateType) -> String {
        switch type {
        case .exactName: "person.2.fill"
        case .similarName: "person.2"
        case .samePhone: "phone.fill"
        case .sameEmail: "envelope.fill"
        case .samePinyin: "character"
        }
    }

    private func tintColor(for type: DuplicateType) -> Color {
        switch type {
        case .exactName: .blue
        case .similarName: .indigo
        case .samePhone: .green
        case .sameEmail: .orange
        case .samePinyin: .purple
        }
    }

    private var startScanFloatingBar: some View {
        GlassEffectContainer {
            Button {
                HapticManager.medium()
                duplicateManager.detectDuplicates()
            } label: {
                Label(NSLocalizedString("Start Detection", comment: ""), systemImage: "magnifyingglass")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .tint(.blue)
            .disabled(duplicateManager.selectedDuplicateTypes.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private func toggleDuplicateType(_ type: DuplicateType) {
        if duplicateManager.selectedDuplicateTypes.contains(type) {
            guard duplicateManager.selectedDuplicateTypes.count > 1 else { return }
            duplicateManager.selectedDuplicateTypes.remove(type)
        } else {
            duplicateManager.selectedDuplicateTypes.insert(type)
        }
    }

    private var selectionActionBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(duplicateManager.duplicateResult.selectedCount) \(NSLocalizedString("Selected", comment: ""))")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                    Text(NSLocalizedString("Keep First, Select Others", comment: ""))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Button {
                    HapticManager.selection()
                    duplicateManager.duplicateResult.selectAllWithMode(.selectOthersToDelete)
                } label: {
                    Image(systemName: "checkmark.circle")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)

                Button(role: .destructive) {
                    HapticManager.warning()
                    showDeleteConfirmation = true
                } label: {
                    Label(
                        "\(NSLocalizedString("Delete", comment: "")) (\(duplicateManager.duplicateResult.selectedCount))",
                        systemImage: "trash.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(.red)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .glassCard(cornerRadius: 26)
            .padding(.horizontal, 16)
            .padding(.bottom, 6)
        }
    }
}

private struct DuplicateEmptyStateCard: View {
    let systemImage: String
    let tint: Color
    let title: String
    let subtitle: String
    let buttonTitle: String
    let buttonIcon: String
    let action: () -> Void

    var body: some View {
        GlassSectionCard(cornerRadius: 24, padding: 28) {
            VStack(spacing: 20) {
                SystemIconBadge(
                    systemImage: systemImage,
                    tint: tint,
                    size: 56,
                    cornerRadius: 16,
                    style: .filled
                )

                VStack(spacing: 6) {
                    Text(title)
                        .font(.title3.weight(.bold))

                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Button(action: action) {
                    Label(buttonTitle, systemImage: buttonIcon)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(tint)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.top, 16)
    }
}

#Preview {
    NavigationStack {
        DuplicateDetectionView()
    }
}
