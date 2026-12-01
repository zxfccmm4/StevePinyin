import Contacts
import SwiftUI

struct DeleteAvatarsSheet: View {
    @Bindable var viewModel: ImportAvatarsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingDeleteConfirmation = false
    @State private var searchText = ""

    private var filteredContacts: [CNContact] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            return viewModel.contactsWithAvatars
        }

        return viewModel.contactsWithAvatars.filter { contact in
            contact.deleteSheetDisplayName.localizedCaseInsensitiveContains(query)
        }
    }

    private var isAllSelected: Bool {
        !viewModel.contactsWithAvatars.isEmpty &&
            viewModel.deleteSelections.count == viewModel.contactsWithAvatars.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18) {
                    headerPanel

                    if viewModel.isLoadingContacts {
                        loadingPanel
                    } else if viewModel.contactsWithAvatars.isEmpty {
                        emptyPanel
                    } else if filteredContacts.isEmpty {
                        GlassSectionCard(cornerRadius: 26, padding: 20) {
                            ContentUnavailableView.search(text: searchText)
                        }
                    } else {
                        contactsListCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .systemCanvasScrollStyle()
            .navigationTitle("Delete Avatars")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: String(localized: "Search contacts"))
            .searchToolbarBehavior(.minimize)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.deselectAllForDeletion()
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Delete", role: .destructive) {
                        showingDeleteConfirmation = true
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.red)
                    .disabled(viewModel.deleteSelections.isEmpty)
                }
            }
            .confirmationDialog(
                "Confirm Delete",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    Task {
                        await viewModel.deleteSelectedContactAvatars()
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(deleteConfirmationMessage)
            }
            .overlay {
                if viewModel.isLoading {
                    deleteProgressOverlay
                }
            }
            .task {
                await viewModel.loadContactsWithAvatars()
            }
        }
    }

    private var headerPanel: some View {
        GlassSectionCard(cornerRadius: 26, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Avatar Cleanup")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("Choose which contacts should lose their current avatars before applying a new look.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 8)

                    if viewModel.contactsWithAvatars.isEmpty == false {
                        Button {
                            HapticManager.selection()
                            if isAllSelected {
                                viewModel.deselectAllForDeletion()
                            } else {
                                viewModel.selectAllForDeletion()
                            }
                        } label: {
                            Label(
                                isAllSelected
                                    ? String(localized: "Deselect")
                                    : String(localized: "Select All"),
                                systemImage: isAllSelected ? "minus.circle" : "checkmark.circle"
                            )
                            .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                        .controlSize(.small)
                    }
                }

                HStack(spacing: 8) {
                    GlassMetricBadge(
                        title: String(localized: "Selected"),
                        value: "\(viewModel.deleteSelections.count)",
                        systemImage: "checkmark.circle.fill",
                        tint: .red
                    )

                    GlassMetricBadge(
                        title: String(localized: "Available"),
                        value: "\(viewModel.contactsWithAvatars.count)",
                        systemImage: "person.crop.circle.fill",
                        tint: .blue
                    )
                }
            }
        }
    }

    private var contactsListCard: some View {
        GlassSectionCard(cornerRadius: 26, padding: 10) {
            LazyVStack(spacing: 4) {
                ForEach(Array(filteredContacts.enumerated()), id: \.element.stableIdentifier) { index, contact in
                    DeleteContactRow(
                        contact: contact,
                        isSelected: viewModel.isDeleteSelected(for: contact),
                        onToggle: {
                            HapticManager.selection()
                            viewModel.toggleDeleteSelection(for: contact)
                        }
                    )

                    if index < filteredContacts.count - 1 {
                        InsetRowDivider(leadingInset: 66)
                    }
                }
            }
        }
    }

    private var loadingPanel: some View {
        GlassSectionCard(cornerRadius: 26, padding: 18) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.12))
                        .frame(width: 44, height: 44)

                    ProgressView()
                        .tint(.red)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Loading contacts...")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text("Scanning your contacts for existing avatars that can be removed.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var emptyPanel: some View {
        ImportEmptyStateView(
            icon: "person.crop.circle.badge.checkmark",
            message: String(localized: "None of your contacts have avatars to delete."),
            action: { dismiss() },
            actionLabel: String(localized: "Done")
        )
    }

    private var deleteProgressOverlay: some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()

            GlassEffectContainer {
                VStack(spacing: 16) {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.red)

                    VStack(spacing: 6) {
                        Text("Deleting Avatars...")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        if viewModel.totalContactsToProcess > 0 {
                            Text(
                                String(
                                    format: String(localized: "Contact %d of %d"),
                                    viewModel.currentProcessingIndex,
                                    viewModel.totalContactsToProcess
                                )
                            )
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 24)
                .frame(maxWidth: 280)
                .glassCard(cornerRadius: 28, tint: .red)
            }
        }
        .transition(.opacity.animation(.easeInOut(duration: 0.2)))
    }

    private var deleteConfirmationMessage: String {
        String(
            format: String(localized: "Are you sure you want to delete avatars for %d contacts? This action cannot be undone."),
            viewModel.deleteSelections.count
        )
    }
}

struct DeleteContactRow: View {
    let contact: CNContact
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) {
                onToggle()
            }
        } label: {
            HStack(spacing: 12) {
                avatarView
                contactInfo
                Spacer(minLength: 8)
                selectionView
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background {
                if isSelected {
                    ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true)
                        .fill(Color.red.opacity(0.08))
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(TactileRowButtonStyle())
    }

    private var avatarView: some View {
        AvatarThumbnailView(
            source: .contact(contact, fallbackText: contact.deleteSheetDisplayName),
            size: 46,
            tint: .red
        )
        .overlay {
            if isSelected {
                Circle()
                    .strokeBorder(.red, lineWidth: 2)
            }
        }
    }

    private var contactInfo: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(contact.deleteSheetDisplayName)
                .font(.body.weight(.medium))
                .foregroundStyle(isSelected ? .red : .primary)
                .lineLimit(1)

            if let secondary = contact.deleteSheetSecondaryLine {
                Text(secondary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private var selectionView: some View {
        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
            .font(.title3)
            .foregroundStyle(isSelected ? .red : Color(.tertiaryLabel))
            .symbolEffect(.bounce, value: isSelected)
    }
}

private extension CNContact {
    var deleteSheetDisplayName: String {
        let given = isKeyAvailable(CNContactGivenNameKey) ? givenName : ""
        let family = isKeyAvailable(CNContactFamilyNameKey) ? familyName : ""
        let name = [given, family]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let hasOrganization = isKeyAvailable(CNContactOrganizationNameKey) && organizationName.isEmpty == false

        if hasOrganization && name.isEmpty {
            return organizationName
        }

        if name.isEmpty == false {
            return name
        }

        if hasOrganization {
            return organizationName
        }

        return String(localized: "Unknown Contact")
    }

    var deleteSheetSecondaryLine: String? {
        let given = isKeyAvailable(CNContactGivenNameKey) ? givenName : ""
        let family = isKeyAvailable(CNContactFamilyNameKey) ? familyName : ""
        let name = [given, family]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let hasOrganization = isKeyAvailable(CNContactOrganizationNameKey) && organizationName.isEmpty == false

        if hasOrganization && name.isEmpty == false {
            return organizationName
        }

        return nil
    }
}

#Preview {
    DeleteAvatarsSheet(viewModel: ImportAvatarsViewModel())
}
