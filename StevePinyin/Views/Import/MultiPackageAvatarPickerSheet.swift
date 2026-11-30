import Contacts
import SwiftUI

struct MultiPackageAvatarPickerSheet: View {
    let contact: CNContact
    let icons: [AvatarIcon]
    let recommendations: [AvatarRecommendation]
    let onSelect: (AvatarIcon) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private let columns = [
        GridItem(.adaptive(minimum: 92, maximum: 120), spacing: 10)
    ]

    private var filteredIcons: [AvatarIcon] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return icons }
        return icons.filter { $0.name.localizedStandardContains(query) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if !recommendations.isEmpty && searchText.isEmpty {
                        recommendationsSection
                    }

                    librarySection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .systemCanvasScrollStyle()
            .navigationTitle(contact.manualSheetDisplayName)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: NSLocalizedString("Search avatars", comment: ""))
            .searchToolbarBehavior(.minimize)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("Close", comment: "")) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var recommendationsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "picker_ai_recommended_header"))

            GlassSectionCard(cornerRadius: 26, padding: 14, tint: .purple) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(recommendations) { item in
                            Button {
                                HapticManager.selection()
                                onSelect(item.icon)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(alignment: .top) {
                                        AvatarThumbnailView(source: .icon(item.icon), size: 46)
                                        Spacer(minLength: 4)
                                        Text("\(item.score)")
                                            .font(.caption2.weight(.semibold))
                                            .monospacedDigit()
                                            .foregroundStyle(.purple)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(Color.purple.opacity(0.14), in: Capsule())
                                    }

                                    Text(item.icon.name)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)

                                    if let reason = item.reasons.first, reason.isEmpty == false {
                                        Text(reason)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                .padding(12)
                                .frame(width: 138, alignment: .leading)
                                .background(
                                    Color(.tertiarySystemGroupedBackground),
                                    in: ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true)
                                )
                            }
                            .buttonStyle(TactileSurfaceButtonStyle())
                        }
                    }
                }
            }
        }
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(NSLocalizedString("Library", comment: "")) {
                Text("\(filteredIcons.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            GlassSectionCard(cornerRadius: 26, padding: 14) {
                if filteredIcons.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(filteredIcons) { icon in
                            Button {
                                HapticManager.selection()
                                onSelect(icon)
                            } label: {
                                VStack(spacing: 8) {
                                    AvatarThumbnailView(source: .icon(icon), size: 56)
                                    Text(icon.name)
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity)
                                .background(
                                    Color(.tertiarySystemGroupedBackground),
                                    in: ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true)
                                )
                            }
                            .buttonStyle(TactileSurfaceButtonStyle())
                        }
                    }
                }
            }
        }
    }
}
