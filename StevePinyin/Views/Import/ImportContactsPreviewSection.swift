import Contacts
import SwiftUI

struct ImportContactsPreviewSection: View {
    var viewModel: ImportAvatarsViewModel
    @Binding var expandedContactIds: Set<String>
    @Binding var showingAllContactsSheet: Bool
    var zoomNamespace: Namespace.ID? = nil

    private var contactsWithoutAvatars: [CNContact] {
        viewModel.contacts.filter { importContactHasAvatar($0) == false }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitleHeader(String(localized: "Contact Preview")) {
                if viewModel.contacts.isEmpty == false {
                    Button {
                        HapticManager.light()
                        Task { try? await viewModel.loadContacts(forceReload: true) }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }

            if viewModel.isLoadingContacts {
                loadingPanel
            } else if viewModel.contacts.isEmpty {
                ImportEmptyStateView(
                    icon: "person.slash",
                    message: String(localized: "No contacts found or permission denied"),
                    action: reloadContacts,
                    actionLabel: String(localized: "Grant Access")
                )
            } else {
                previewPanel
                    .zoomTransitionSource(id: "allContactsPreviewCard", in: zoomNamespace)
            }
        }
    }

    private var loadingPanel: some View {
        ImportSubpanel {
            HStack(spacing: 14) {
                ProgressView()
                    .controlSize(.regular)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Loading contacts...")
                        .font(.subheadline.weight(.semibold))

                    Text("Checking your address book and finding contacts that still need avatars.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var previewPanel: some View {
        ImportSubpanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            contactsWithoutAvatars.isEmpty
                                ? String(localized: "All Set")
                                : String(localized: "Pending Contacts")
                        )
                        .font(.headline)

                        Text(
                            contactsWithoutAvatars.isEmpty
                                ? String(localized: "Every loaded contact already has an avatar, so you can switch modes or refresh anytime.")
                                : String(localized: "These contacts will be affected by the next import, so you can inspect a few before continuing.")
                        )
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)

                    if contactsWithoutAvatars.isEmpty == false {
                        Text("\(contactsWithoutAvatars.count)")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.orange.opacity(0.14), in: Capsule())
                    }
                }

                if contactsWithoutAvatars.isEmpty == false {
                    VStack(spacing: 8) {
                        ForEach(Array(contactsWithoutAvatars.prefix(5)), id: \.identifier) { contact in
                            ExpandableImportContactRow(
                                contact: contact,
                                expandedContactIds: $expandedContactIds
                            )
                        }
                    }

                    if contactsWithoutAvatars.count > 5 {
                        Button {
                            HapticManager.light()
                            showingAllContactsSheet = true
                        } label: {
                            Label(
                                String(
                                    format: String(localized: "Review All %d Contacts"),
                                    contactsWithoutAvatars.count
                                ),
                                systemImage: "list.bullet.rectangle.portrait"
                            )
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                    }
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.green)

                        Text("All contacts already have avatars")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(
                        Color.green.opacity(0.1),
                        in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
                    )
                }
            }
        }
    }

    private func reloadContacts() {
        Task {
            if await viewModel.requestContactAccess() {
                try? await viewModel.loadContacts(forceReload: true)
            }
        }
    }
}
