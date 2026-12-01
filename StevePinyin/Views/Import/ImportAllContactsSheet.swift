import Contacts
import SwiftUI

struct ImportAllContactsSheet: View {
    enum FilterMode: String, CaseIterable, Identifiable {
        case all
        case withAvatar
        case withoutAvatar

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all:
                String(localized: "All")
            case .withAvatar:
                String(localized: "Matched")
            case .withoutAvatar:
                String(localized: "Unmatched")
            }
        }

        var panelTitle: String {
            switch self {
            case .all:
                String(localized: "All Contacts")
            case .withAvatar:
                String(localized: "Contacts With Avatars")
            case .withoutAvatar:
                String(localized: "Pending Contacts")
            }
        }

        var tint: Color {
            switch self {
            case .all:
                .blue
            case .withAvatar:
                .green
            case .withoutAvatar:
                .orange
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @State private var filterMode: FilterMode

    let contacts: [CNContact]

    init(contacts: [CNContact], initialFilter: FilterMode = .all) {
        self.contacts = contacts
        _filterMode = State(initialValue: initialFilter)
    }

    private var contactsWithAvatars: [CNContact] {
        contacts.filter(importContactHasAvatar)
    }

    private var contactsWithoutAvatars: [CNContact] {
        contacts.filter { importContactHasAvatar($0) == false }
    }

    private var filteredContacts: [CNContact] {
        switch filterMode {
        case .all:
            contacts
        case .withAvatar:
            contactsWithAvatars
        case .withoutAvatar:
            contactsWithoutAvatars
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerPanel
                    filterPicker
                    contactsSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .systemCanvasScrollStyle()
            .navigationTitle("Contact Queue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var headerPanel: some View {
        GlassSectionCard(cornerRadius: 26, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Review Queue")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text("Use the segmented filter to compare every contact, contacts that already have avatars, and contacts still waiting for avatar coverage.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 8) {
                    GlassMetricBadge(
                        title: String(localized: "All"),
                        value: "\(contacts.count)",
                        systemImage: "person.2.fill",
                        tint: .blue
                    )

                    GlassMetricBadge(
                        title: String(localized: "Matched"),
                        value: "\(contactsWithAvatars.count)",
                        systemImage: "checkmark.circle.fill",
                        tint: .green
                    )

                    GlassMetricBadge(
                        title: String(localized: "Unmatched"),
                        value: "\(contactsWithoutAvatars.count)",
                        systemImage: "hourglass",
                        tint: .orange
                    )
                }
            }
        }
    }

    private var filterPicker: some View {
        Picker("Filter", selection: $filterMode) {
            ForEach(FilterMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .pickerStyle(.segmented)
    }

    private var contactsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(filterMode.panelTitle) {
                Text("\(filteredContacts.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(filterMode.tint)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(filterMode.tint.opacity(0.12), in: Capsule())
            }

            if filteredContacts.isEmpty {
                ImportEmptyStateView(
                    icon: "person.slash",
                    message: String(localized: "No contacts match this filter."),
                    action: { filterMode = .all },
                    actionLabel: String(localized: "Show All")
                )
            } else {
                GlassSectionCard(cornerRadius: 26, padding: 14) {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredContacts, id: \.stableIdentifier) { contact in
                            SimpleImportContactRow(contact: contact)
                        }
                    }
                }
            }
        }
    }
}
