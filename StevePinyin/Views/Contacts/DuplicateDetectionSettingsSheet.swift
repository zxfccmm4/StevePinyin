import SwiftUI

struct DetectionSettingsSheet: View {
    @Bindable var duplicateManager: DuplicateContactManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(DetectionSettingsStrings.tuneHowDuplicateMatchingWorks)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitleHeader(DetectionSettingsStrings.selectDetectionTypes)

                        GlassSectionCard(cornerRadius: 26, padding: 14) {
                            VStack(spacing: 4) {
                                ForEach(Array(DuplicateType.allCases.enumerated()), id: \.element) { index, type in
                                    DetectionTypeToggle(
                                        type: type,
                                        isSelected: duplicateManager.selectedDuplicateTypes.contains(type)
                                    ) {
                                        HapticManager.selection()
                                        if duplicateManager.selectedDuplicateTypes.contains(type) {
                                            duplicateManager.selectedDuplicateTypes.remove(type)
                                        } else {
                                            duplicateManager.selectedDuplicateTypes.insert(type)
                                        }
                                    }

                                    if index < DuplicateType.allCases.count - 1 {
                                        InsetRowDivider()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .systemCanvasScrollStyle()
            .navigationTitle(DetectionSettingsStrings.detectionSettings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(DetectionSettingsStrings.cancel) {
                        dismiss()
                    }
                }
            }
            .safeAreaBar(edge: .bottom) {
                startScanBar
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var startScanBar: some View {
        GlassEffectContainer {
            Button {
                HapticManager.medium()
                dismiss()
                duplicateManager.detectDuplicates()
            } label: {
                Label(DetectionSettingsStrings.startDetection, systemImage: "magnifyingglass")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .tint(.orange)
            .disabled(duplicateManager.selectedDuplicateTypes.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }
}

struct DetectionTypeToggle: View {
    let type: DuplicateType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                SystemIconBadge(
                    systemImage: type.icon,
                    tint: isSelected ? .orange : .secondary,
                    size: 34,
                    cornerRadius: 9,
                    style: isSelected ? .filled : .tinted
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(type.displayName)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)

                    Text(typeDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .orange : Color(.tertiaryLabel))
                    .animation(.snappy(duration: 0.2), value: isSelected)
            }
            .padding(.vertical, 8)
            .contentShape(.rect)
        }
        .buttonStyle(TactileRowButtonStyle())
    }

    private var typeDescription: String {
        switch type {
        case .exactName:
            return DetectionSettingsStrings.findContactsWithIdenticalNames
        case .similarName:
            return DetectionSettingsStrings.findContactsWithSimilarNames
        case .samePhone:
            return DetectionSettingsStrings.findContactsWithSamePhoneNumbers
        case .sameEmail:
            return DetectionSettingsStrings.findContactsWithSameEmailAddresses
        case .samePinyin:
            return DetectionSettingsStrings.findContactsWithIdenticalPinyin
        }
    }
}

private enum DetectionSettingsStrings {
    static let detectionSettings = String(localized: "Detection Settings")
    static let cancel = String(localized: "Cancel")
    static let selectDetectionTypes = String(localized: "Select Detection Types")
    static let startDetection = String(localized: "Start Detection")
    static let tuneHowDuplicateMatchingWorks = String(
        localized: "Tune how duplicate matching works before scanning your address book."
    )
    static let findContactsWithIdenticalNames = String(localized: "Find contacts with identical names")
    static let findContactsWithSimilarNames = String(localized: "Find contacts with similar names")
    static let findContactsWithSamePhoneNumbers = String(localized: "Find contacts with same phone numbers")
    static let findContactsWithSameEmailAddresses = String(localized: "Find contacts with same email addresses")
    static let findContactsWithIdenticalPinyin = String(localized: "Find contacts with identical pinyin")
}
