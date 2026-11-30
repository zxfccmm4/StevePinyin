import AppIntents
import SwiftUI

struct PackageDetailView: View {
    let package: AvatarPackage
    @Binding var selectedIcons: [String: Icon]
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filteredIcons: [AvatarIcon] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return package.icons }
        return package.icons.filter { $0.name.localizedStandardContains(query) }
    }

    private var formattedDate: String {
        package.createdAt.formatted(date: .abbreviated, time: .omitted)
    }

    private var allFilteredSelected: Bool {
        !filteredIcons.isEmpty && filteredIcons.allSatisfy { selectedIcons[$0.url] != nil }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    iconsGridCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .systemCanvasScrollStyle()
            .appEntityIdentifier(
                EntityIdentifier(for: AvatarPackageEntity.self, identifier: package.id)
            )
            .navigationTitle(package.name)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchText,
                placement: .automatic,
                prompt: String(localized: "package_search_icons_prompt")
            )
            .searchToolbarBehavior(.minimize)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("Done", comment: "")) {
                        HapticManager.light()
                        dismiss()
                    }
                    .buttonStyle(.glassProminent)
                }
            }
        }
    }

    private var headerCard: some View {
        GlassSectionCard(cornerRadius: 26, padding: 20) {
            VStack(spacing: 16) {
                HStack(spacing: -12) {
                    ForEach(Array(package.icons.prefix(4).enumerated()), id: \.offset) { index, icon in
                        AvatarThumbnailView(source: .icon(icon), size: 52, tint: .blue)
                            .overlay(Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 2))
                            .zIndex(Double(4 - index))
                    }
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text(package.name)
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)

                    if !package.description.isEmpty {
                        Text(package.description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)

                HStack(spacing: 8) {
                    GlassMetricBadge(
                        title: String(localized: "icon_count"),
                        value: "\(package.icons.count)",
                        systemImage: "photo.stack",
                        tint: .blue
                    )

                    GlassMetricBadge(
                        title: package.isDefault
                            ? NSLocalizedString("Type", comment: "")
                            : NSLocalizedString("Added On", comment: ""),
                        value: package.isDefault ? String(localized: "system_built_in") : formattedDate,
                        systemImage: package.isDefault ? "star.fill" : "calendar",
                        tint: package.isDefault ? .orange : .purple
                    )
                }
            }
        }
    }

    private var iconsGridCard: some View {
        GlassSectionCard(cornerRadius: 26, padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    HStack(spacing: 6) {
                        Text(String(localized: "package_icon_library_title"))
                            .font(.headline)
                        Text("(\(filteredIcons.count))")
                            .font(.subheadline.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if !filteredIcons.isEmpty {
                        Button(action: toggleAllSelection) {
                            Label(
                                allFilteredSelected
                                    ? NSLocalizedString("Deselect All", comment: "")
                                    : NSLocalizedString("Select All", comment: ""),
                                systemImage: allFilteredSelected ? "checkmark.circle.fill" : "circle.grid.2x2"
                            )
                            .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                    }
                }

                if filteredIcons.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                        .frame(minHeight: 160)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 84), spacing: 10)],
                        spacing: 10
                    ) {
                        ForEach(filteredIcons, id: \.url) { icon in
                            PackageIconCell(
                                icon: icon,
                                isSelected: selectedIcons[icon.url] != nil
                            ) {
                                toggleIconSelection(icon)
                            }
                        }
                    }
                }
            }
        }
    }

    private func toggleIconSelection(_ icon: AvatarIcon) {
        HapticManager.light()
        withAnimation(.snappy(duration: 0.22)) {
            if selectedIcons[icon.url] != nil {
                selectedIcons.removeValue(forKey: icon.url)
            } else {
                selectedIcons[icon.url] = Icon(name: icon.name, url: icon.url)
            }
        }
    }

    private func toggleAllSelection() {
        HapticManager.medium()
        withAnimation(.snappy(duration: 0.22)) {
            if allFilteredSelected {
                for icon in filteredIcons {
                    selectedIcons.removeValue(forKey: icon.url)
                }
            } else {
                for icon in filteredIcons {
                    selectedIcons[icon.url] = Icon(name: icon.name, url: icon.url)
                }
            }
        }
    }
}

struct PackageIconCell: View {
    let icon: AvatarIcon
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    AvatarThumbnailView(
                        source: .icon(icon),
                        size: 48,
                        cornerRadius: 12,
                        tint: isSelected ? .blue : .cyan
                    )
                    .frame(maxWidth: .infinity, minHeight: 68)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Color.accentColor)
                            .padding(6)
                    }
                }
                .background(
                    isSelected ? Color.accentColor.opacity(0.12) : Color(.tertiarySystemGroupedBackground),
                    in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
                )
                .overlay {
                    if isSelected {
                        ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
                            .stroke(Color.accentColor, lineWidth: 1.5)
                    }
                }

                Text(icon.name)
                    .font(.caption2.weight(isSelected ? .semibold : .regular))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .foregroundStyle(isSelected ? Color.accentColor : .primary)
            }
        }
        .buttonStyle(TactileSurfaceButtonStyle())
    }
}
