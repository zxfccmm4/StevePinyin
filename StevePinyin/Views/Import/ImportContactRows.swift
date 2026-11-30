import Contacts
import SwiftUI

struct ExpandableImportContactRow: View {
    let contact: CNContact
    @Binding var expandedContactIds: Set<String>

    private var isExpanded: Bool {
        expandedContactIds.contains(contact.identifier)
    }

    var body: some View {
        ImportContactCard {
            Button {
                withAnimation(.snappy(duration: 0.24)) {
                    if isExpanded {
                        expandedContactIds.remove(contact.identifier)
                    } else {
                        expandedContactIds.insert(contact.identifier)
                    }
                }
            } label: {
                ImportContactRowSummary(
                    contact: contact,
                    showsMissingAvatarBadge: contact.hasAvatarImage == false
                ) {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .contentShape(.rect)
            }
            .buttonStyle(TactileRowButtonStyle())

            if isExpanded {
                ImportExpandableContactDetails(contact: contact)
                    .padding(.bottom, 10)
            }
        }
    }
}

struct SimpleImportContactRow: View {
    let contact: CNContact

    var body: some View {
        ImportContactCard {
            ImportContactRowSummary(
                contact: contact,
                showsMissingAvatarBadge: contact.hasAvatarImage == false
            ) {
                EmptyView()
            }
        }
    }
}

private struct ImportContactCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(
            Color(.tertiarySystemGroupedBackground),
            in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
        )
    }
}

private struct ImportContactRowSummary<Trailing: View>: View {
    let contact: CNContact
    let showsMissingAvatarBadge: Bool
    let trailing: Trailing

    init(
        contact: CNContact,
        showsMissingAvatarBadge: Bool,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.contact = contact
        self.showsMissingAvatarBadge = showsMissingAvatarBadge
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            AvatarThumbnailView(
                source: .contact(contact, fallbackText: contact.importDisplayName),
                size: 38,
                tint: showsMissingAvatarBadge ? .orange : .blue
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(contact.importDisplayName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(contact.importDisplayNameIsFallback ? .secondary : .primary)

                if let secondaryName = contact.importSecondaryName {
                    Text(secondaryName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            if showsMissingAvatarBadge {
                Text(NSLocalizedString("No Avatar", comment: ""))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.14), in: Capsule())
            }

            trailing
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
    }
}

func importContactHasAvatar(_ contact: CNContact) -> Bool {
    contact.hasAvatarImage
}

private extension CNContact {
    var importDisplayName: String {
        let name = [safeGivenName, safeFamilyName]
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        let hasOrganization = safeOrganizationName.isEmpty == false

        if hasOrganization {
            return safeOrganizationName
        }

        if name.isEmpty == false {
            return name
        }

        return NSLocalizedString("Unknown Contact", comment: "")
    }

    var importDisplayNameIsFallback: Bool {
        importDisplayName == NSLocalizedString("Unknown Contact", comment: "")
    }

    var importSecondaryName: String? {
        let name = [safeGivenName, safeFamilyName]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let hasOrganization = safeOrganizationName.isEmpty == false

        guard hasOrganization, name.isEmpty == false else {
            return nil
        }

        return name
    }
}
