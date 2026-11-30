import SwiftUI

struct ImportAvatarSelectionSectionState: Equatable {
    let importMode: AvatarImportMode
    let selectedPackage: AvatarPackage?
    let selectedUniformIcon: Icon?
    let urlString: String
    let contactsCount: Int
    let contactsNeedingSelectionCount: Int
    let manualSelectionsCount: Int
    let isMatching: Bool
}

struct ImportAvatarSelectionSection: View, Equatable {
    let state: ImportAvatarSelectionSectionState
    @Binding var downloadURLFieldVisible: Bool
    @Binding var showManualSelectionSheet: Bool
    var zoomNamespace: Namespace.ID? = nil
    let setURLString: (String) -> Void
    let showPackageSelector: () -> Void
    let selectUniformIcon: (Icon) -> Void
    let startMatching: () -> Void
    let downloadPackageAction: () async -> Void

    static func == (lhs: ImportAvatarSelectionSection, rhs: ImportAvatarSelectionSection) -> Bool {
        lhs.state == rhs.state &&
        lhs.downloadURLFieldVisible == rhs.downloadURLFieldVisible &&
        lhs.showManualSelectionSheet == rhs.showManualSelectionSheet &&
        lhs.zoomNamespace == rhs.zoomNamespace
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitleHeader(NSLocalizedString("Selection Studio", comment: "")) {
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        downloadURLFieldVisible.toggle()
                    }
                } label: {
                    Label(
                        downloadURLFieldVisible
                            ? NSLocalizedString("Close", comment: "")
                            : NSLocalizedString("Download New", comment: ""),
                        systemImage: downloadURLFieldVisible ? "xmark" : "arrow.down.circle"
                    )
                    .font(.caption.weight(.semibold))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
            }

            if downloadURLFieldVisible {
                downloadComposerPanel
            } else {
                switch state.importMode {
                case .single:
                    uniformAvatarSelector
                case .manual:
                    manualAvatarSelector
                case .sequential:
                    sequentialAvatarPreview
                }
            }
        }
    }

    private var downloadComposerPanel: some View {
        ImportSubpanel {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(NSLocalizedString("Quick Download", comment: ""))
                        .font(.headline)

                    Text(NSLocalizedString("Paste a package link and pull it straight into your active library.", comment: ""))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 10) {
                    Image(systemName: "link")
                        .foregroundStyle(.secondary)

                    TextField(
                        NSLocalizedString("Enter package URL", comment: ""),
                        text: Binding(
                            get: { state.urlString },
                            set: setURLString
                        )
                    )
                    .textFieldStyle(.plain)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)

                    if state.urlString.isEmpty == false {
                        Button(action: { setURLString("") }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    Color(.tertiarySystemGroupedBackground),
                    in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
                )

                HStack(spacing: 10) {
                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            downloadURLFieldVisible = false
                        }
                    } label: {
                        Text(NSLocalizedString("Dismiss", comment: ""))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)

                    Button {
                        downloadPackage()
                    } label: {
                        Label(NSLocalizedString("Download", comment: ""), systemImage: "arrow.down.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.orange)
                }
            }
        }
    }

    @ViewBuilder
    private var uniformAvatarSelector: some View {
        if let package = state.selectedPackage, package.icons.isEmpty == false {
            ImportSubpanel {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(NSLocalizedString("single_avatar_title", comment: ""))
                                .font(.headline)

                            Text(NSLocalizedString("Choose one icon to apply across every matched contact.", comment: ""))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 8)

                        if let selectedUniformIcon = state.selectedUniformIcon {
                            GlassInfoChip(
                                title: selectedUniformIcon.name,
                                systemImage: "checkmark.circle.fill",
                                tint: .blue
                            )
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(package.icons, id: \.url) { icon in
                                ImportAvatarSelectButton(
                                    icon: icon,
                                    isSelected: state.selectedUniformIcon?.url == icon.url,
                                    onSelect: {
                                        HapticManager.selection()
                                        selectUniformIcon(Icon(name: icon.name, url: icon.url))
                                    }
                                )
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        } else {
            ImportEmptyStateView(
                icon: "person.crop.circle.badge.questionmark",
                message: NSLocalizedString("No icons available", comment: ""),
                action: showPackageSelector,
                actionLabel: NSLocalizedString("Select Package", comment: "")
            )
        }
    }

    @ViewBuilder
    private var manualAvatarSelector: some View {
        if let package = state.selectedPackage, package.icons.isEmpty == false {
            ImportSubpanel {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(NSLocalizedString("Manual Assignment", comment: ""))
                                .font(.headline)

                            Text(NSLocalizedString("Open the picker and decide avatar-by-avatar for the contacts that still need artwork.", comment: ""))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 8)

                        GlassInfoChip(
                            title: state.contactsNeedingSelectionCount == 0
                                ? NSLocalizedString("Ready", comment: "")
                                : "\(state.manualSelectionsCount)/\(state.contactsNeedingSelectionCount)",
                            systemImage: "hand.tap.fill",
                            tint: .orange
                        )
                    }

                    if state.contactsNeedingSelectionCount > 0 {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(NSLocalizedString("Selections", comment: ""))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(state.manualSelectionsCount) / \(state.contactsNeedingSelectionCount)")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(.primary)
                            }

                            ImportProgressBar(
                                value: Double(state.manualSelectionsCount) / Double(max(state.contactsNeedingSelectionCount, 1)),
                                tint: .orange
                            )
                        }
                        .padding(14)
                        .background(
                            Color(.tertiarySystemGroupedBackground),
                            in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
                        )
                    }

                    Button {
                        HapticManager.medium()
                        startMatching()
                    } label: {
                        Label(NSLocalizedString("Select Avatars for Contacts", comment: ""), systemImage: "hand.point.up.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.orange)
                    .disabled(state.contactsCount == 0)
                }
            }
            .zoomTransitionSource(id: "manualSelectionCard", in: zoomNamespace)
            .onChange(of: state.isMatching) { _, isMatching in
                if !isMatching &&
                    state.importMode == .manual &&
                    state.contactsNeedingSelectionCount > 0 &&
                    state.manualSelectionsCount == 0 {
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(200))
                        guard !Task.isCancelled else { return }
                        showManualSelectionSheet = true
                    }
                }
            }
        } else {
            ImportEmptyStateView(
                icon: "person.crop.circle.badge.questionmark",
                message: NSLocalizedString("No icons available", comment: ""),
                action: showPackageSelector,
                actionLabel: NSLocalizedString("Select Package", comment: "")
            )
        }
    }

    @ViewBuilder
    private var sequentialAvatarPreview: some View {
        if let package = state.selectedPackage, package.icons.isEmpty == false {
            ImportSubpanel {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(NSLocalizedString("Sequential Flow", comment: ""))
                                .font(.headline)

                            Text(NSLocalizedString("Icons cycle through the active pack in order, giving each matched contact a different look.", comment: ""))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 8)

                        GlassInfoChip(
                            title: "\(min(package.icons.count, 5)) / \(package.icons.count)",
                            systemImage: "arrow.triangle.2.circlepath",
                            tint: .teal
                        )
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Array(package.icons.prefix(5).enumerated()), id: \.element.url) { index, icon in
                                VStack(spacing: 6) {
                                    ImportAvatarImage(icon: icon, size: 46)
                                    Text("\(index + 1)")
                                        .font(.caption2.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }

                                if index < min(package.icons.count, 5) - 1 {
                                    Image(systemName: "arrow.right")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                            }

                            if package.icons.count > 5 {
                                Text("+\(package.icons.count - 5)")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color(.tertiarySystemGroupedBackground), in: Capsule())
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        } else {
            ImportEmptyStateView(
                icon: "person.crop.circle.badge.questionmark",
                message: NSLocalizedString("No icons available", comment: ""),
                action: showPackageSelector,
                actionLabel: NSLocalizedString("Select Package", comment: "")
            )
        }
    }

    private func downloadPackage() {
        Task {
            await downloadPackageAction()
            withAnimation(.snappy(duration: 0.25)) {
                downloadURLFieldVisible = false
            }
        }
    }
}
