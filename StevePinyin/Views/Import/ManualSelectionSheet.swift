import Contacts
import SwiftUI

private struct AvatarPickerItem: Identifiable {
    let id = UUID()
    let contact: CNContact
    let icons: [AvatarIcon]
    let recommendations: [AvatarRecommendation]
    let transitionSourceID: String
}

struct ManualSelectionSheet: View {
    @Bindable var viewModel: ImportAvatarsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var avatarPickerItem: AvatarPickerItem?
    @State private var pendingAvatarSelection: (contact: CNContact, avatar: AvatarIcon)?
    @Namespace private var zoomNamespace

    private var allSelectedIcons: [AvatarIcon] {
        if !viewModel.selectedPackages.isEmpty {
            return viewModel.selectedPackages.flatMap(\.icons)
        } else if let package = viewModel.currentPackage {
            return package.icons
        }
        return []
    }

    private var completedContacts: [CNContact] {
        viewModel.contactsNeedingSelection.filter { viewModel.hasManualSelection(forContact: $0) }
    }

    private var pendingContacts: [CNContact] {
        viewModel.contactsNeedingSelection.filter { !viewModel.hasManualSelection(forContact: $0) }
    }

    private var progress: Double {
        guard !viewModel.contactsNeedingSelection.isEmpty else { return 0 }
        return Double(viewModel.manualSelections.count) / Double(viewModel.contactsNeedingSelection.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerCard

                    if viewModel.contactsNeedingSelection.isEmpty {
                        ImportEmptyStateView(
                            icon: "person.slash",
                            message: String(localized: "No contacts without avatars found"),
                            action: { dismiss() },
                            actionLabel: String(localized: "Done")
                        )
                    } else {
                        if let nextPending = pendingContacts.first {
                            ContactSpotlightCard(
                                contact: nextPending,
                                iconCount: allSelectedIcons.count,
                                recommendation: viewModel.bestAvatarRecommendation(forContact: nextPending),
                                zoomNamespace: zoomNamespace,
                                onApplyAllRecommendations: applyAllAIRecommendations,
                                action: {
                                    openPicker(
                                        for: nextPending,
                                        sourceID: "spotlight-\(nextPending.stableIdentifier)"
                                    )
                                }
                            )
                        }

                        if !pendingContacts.isEmpty {
                            contactsGroupSection(
                                title: String(localized: "Awaiting Selection"),
                                tint: .orange,
                                contacts: pendingContacts
                            )
                        }

                        if !completedContacts.isEmpty {
                            contactsGroupSection(
                                title: String(localized: "Selected"),
                                tint: .green,
                                contacts: completedContacts
                            )
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .systemCanvasScrollStyle()
            .navigationTitle("Select Avatars")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                }
            }
            .sheet(
                item: $avatarPickerItem,
                onDismiss: applyPendingAvatarSelection
            ) { item in
                MultiPackageAvatarPickerSheet(
                    contact: item.contact,
                    icons: item.icons,
                    recommendations: item.recommendations,
                    onSelect: { avatar in
                        pendingAvatarSelection = (contact: item.contact, avatar: avatar)
                        avatarPickerItem = nil
                    }
                )
                .zoomTransitionDestination(sourceID: item.transitionSourceID, in: zoomNamespace)
            }
            .safeAreaBar(edge: .bottom) {
                footerBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
    }

    private var headerCard: some View {
        GlassSectionCard(cornerRadius: 26, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Manual Assignment")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("Choose avatars contact by contact when you want more control than single or sequential import.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 8)

                    Text("\(Int((progress * 100).rounded()))%")
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(pendingContacts.isEmpty ? .green : .orange)
                }

                ProgressView(value: progress)
                    .tint(pendingContacts.isEmpty ? .green : .orange)

                HStack(spacing: 8) {
                    GlassMetricBadge(
                        title: String(localized: "Selected"),
                        value: "\(completedContacts.count)",
                        systemImage: "checkmark.circle.fill",
                        tint: .green
                    )
                    GlassMetricBadge(
                        title: String(localized: "Remaining"),
                        value: "\(pendingContacts.count)",
                        systemImage: "hourglass",
                        tint: .orange
                    )
                    GlassMetricBadge(
                        title: String(localized: "Library"),
                        value: "\(allSelectedIcons.count)",
                        systemImage: "photo.stack",
                        tint: .blue
                    )
                }
            }
        }
    }

    private func contactsGroupSection(title: String, tint: Color, contacts: [CNContact]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(title) {
                Text("\(contacts.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(tint.opacity(0.12), in: Capsule())
            }

            GlassSectionCard(cornerRadius: 26, padding: 14) {
                LazyVStack(spacing: 10) {
                    ForEach(contacts, id: \.stableIdentifier) { contact in
                        ContactSelectionRow(
                            contact: contact,
                            selectedAvatar: viewModel.getSelectedAvatar(forContact: contact),
                            recommendation: viewModel.bestAvatarRecommendation(forContact: contact),
                            zoomNamespace: zoomNamespace,
                            onSelectAvatar: {
                                openPicker(
                                    for: contact,
                                    sourceID: "row-\(contact.stableIdentifier)"
                                )
                            },
                            onApplyRecommendation: { viewModel.applyBestAvatarRecommendation(forContact: contact) },
                            onRemoveAvatar: { viewModel.removeManualSelection(forContact: contact) }
                        )
                    }
                }
            }
        }
    }

    private var footerBar: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pendingContacts.isEmpty ? String(localized: "All Set") : String(localized: "Awaiting Selection"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)

                    Text("\(viewModel.manualSelections.count) / \(viewModel.contactsNeedingSelection.count)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                Button("Done") {
                    HapticManager.light()
                    dismiss()
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(pendingContacts.isEmpty ? .green : .blue)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .glassCard(cornerRadius: 26)
        }
    }

    private func applyAllAIRecommendations() {
        for contact in pendingContacts {
            viewModel.applyBestAvatarRecommendation(forContact: contact)
        }
    }

    private func openPicker(for contact: CNContact, sourceID: String) {
        let icons = allSelectedIcons
        guard !icons.isEmpty else { return }
        pendingAvatarSelection = nil
        avatarPickerItem = AvatarPickerItem(
            contact: contact,
            icons: icons,
            recommendations: viewModel.avatarRecommendations(forContact: contact),
            transitionSourceID: sourceID
        )
    }

    private func applyPendingAvatarSelection() {
        guard let pending = pendingAvatarSelection else { return }
        pendingAvatarSelection = nil
        withAnimation(.snappy(duration: 0.25)) {
            viewModel.setAvatar(pending.avatar, forContact: pending.contact)
        }
    }
}

#Preview("Manual Selection") {
    ManualSelectionSheet(viewModel: manualSelectionPreviewViewModel())
}
