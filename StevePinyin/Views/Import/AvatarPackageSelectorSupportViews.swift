import SwiftUI

struct AvatarPackageGridConstants {
    static let spacing: CGFloat = 12
    static let cardCornerRadius: CGFloat = 22
    static let iconPreviewCount = 4
}

struct GridPackageCard: View, Equatable {
    let package: AvatarPackage
    var isNewlyImported: Bool = false
    var zoomNamespace: Namespace.ID? = nil
    let onSelect: () -> Void
    let onDelete: () -> Void
    let onShowDetail: () -> Void

    static func == (lhs: GridPackageCard, rhs: GridPackageCard) -> Bool {
        lhs.package == rhs.package &&
            lhs.isNewlyImported == rhs.isNewlyImported &&
            lhs.zoomNamespace == rhs.zoomNamespace
    }

    var body: some View {
        PackageGridCardContent(
            package: package,
            isSelected: false,
            showsSelectionBadge: false,
            isNewlyImported: isNewlyImported,
            zoomNamespace: zoomNamespace,
            onPrimaryTap: onSelect,
            onDelete: onDelete,
            onShowDetail: onShowDetail
        )
    }
}

struct GridMultiSelectCard: View, Equatable {
    let package: AvatarPackage
    let isSelected: Bool
    var isNewlyImported: Bool = false
    var zoomNamespace: Namespace.ID? = nil
    let onToggle: () -> Void
    let onDelete: () -> Void
    let onShowDetail: () -> Void

    static func == (lhs: GridMultiSelectCard, rhs: GridMultiSelectCard) -> Bool {
        lhs.package == rhs.package &&
            lhs.isSelected == rhs.isSelected &&
            lhs.isNewlyImported == rhs.isNewlyImported &&
            lhs.zoomNamespace == rhs.zoomNamespace
    }

    var body: some View {
        PackageGridCardContent(
            package: package,
            isSelected: isSelected,
            showsSelectionBadge: true,
            isNewlyImported: isNewlyImported,
            zoomNamespace: zoomNamespace,
            onPrimaryTap: onToggle,
            onDelete: onDelete,
            onShowDetail: onShowDetail
        )
    }
}

private struct PackageGridCardContent: View {
    let package: AvatarPackage
    let isSelected: Bool
    let showsSelectionBadge: Bool
    let isNewlyImported: Bool
    let zoomNamespace: Namespace.ID?
    let onPrimaryTap: () -> Void
    let onDelete: () -> Void
    let onShowDetail: () -> Void

    @State private var showingDeleteAlert = false

    private var highlightTint: Color? {
        if isNewlyImported { return .green }
        if isSelected { return .accentColor }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                iconPreviewGrid

                if showsSelectionBadge {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(
                            isSelected ? .white : .secondary,
                            isSelected ? Color.accentColor : .clear
                        )
                        .padding(6)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(package.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if package.isDefault {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption2)
                            .foregroundStyle(.blue)
                    }
                }

                Text(package.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(minHeight: 28, alignment: .topLeading)
            }

            HStack {
                Label("\(package.icons.count)", systemImage: "photo.stack")
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)

                Spacer(minLength: 0)

                Button {
                    HapticManager.light()
                    onShowDetail()
                } label: {
                    Image(systemName: "info.circle")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .surfaceCard(
            cornerRadius: AvatarPackageGridConstants.cardCornerRadius,
            tint: highlightTint
        )
        .overlay {
            if let highlightTint {
                RoundedRectangle(cornerRadius: AvatarPackageGridConstants.cardCornerRadius, style: .continuous)
                    .strokeBorder(highlightTint, lineWidth: 2)
            }
        }
        .contentShape(.rect(cornerRadius: AvatarPackageGridConstants.cardCornerRadius))
        .zoomTransitionSource(id: package.id, in: zoomNamespace)
        .onTapGesture {
            onPrimaryTap()
        }
        .contextMenu {
            Button {
                onShowDetail()
            } label: {
                Label("Details", systemImage: "info.circle")
            }

            if !package.isDefault {
                Button(role: .destructive) {
                    showingDeleteAlert = true
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .alert("Confirm Delete", isPresented: $showingDeleteAlert) {
            Button("Delete", role: .destructive) {
                HapticManager.warning()
                onDelete()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                String(
                    format: String(localized: "Are you sure you want to delete the package \"%@\"? This action cannot be undone."),
                    package.name
                )
            )
        }
    }

    private var iconPreviewGrid: some View {
        let previewIcons = Array(package.icons.prefix(AvatarPackageGridConstants.iconPreviewCount))
        let remainingCount = package.icons.count - AvatarPackageGridConstants.iconPreviewCount
        let emptySlots = max(0, AvatarPackageGridConstants.iconPreviewCount - previewIcons.count)

        return LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)],
            spacing: 6
        ) {
            ForEach(previewIcons.indices, id: \.self) { index in
                GridIconPreview(icon: previewIcons[index])
            }

            ForEach(0 ..< emptySlots, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(.tertiarySystemGroupedBackground))
                    .aspectRatio(1, contentMode: .fit)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if remainingCount > 0 {
                Text("+\(remainingCount)")
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.regularMaterial, in: Capsule())
                    .padding(4)
            }
        }
    }
}

struct GridIconPreview: View {
    let icon: Icon

    var body: some View {
        GeometryReader { proxy in
            let side = max(proxy.size.width, 32)
            AvatarThumbnailView(
                source: .icon(icon),
                size: side,
                cornerRadius: 10,
                tint: .blue
            )
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

enum SortOption: String, CaseIterable {
    case newest = "newest"
    case oldest = "oldest"
    case name = "name"
    case iconCount = "iconCount"

    var title: String {
        switch self {
        case .newest: String(localized: "Newest")
        case .oldest: String(localized: "Oldest")
        case .name: String(localized: "Name")
        case .iconCount: String(localized: "Icon Count")
        }
    }

    var icon: String {
        switch self {
        case .newest: "clock.arrow.circlepath"
        case .oldest: "clock"
        case .name: "textformat.abc"
        case .iconCount: "number.circle"
        }
    }
}

enum PackageCategory: String, CaseIterable {
    case all = "all"
    case system = "system"
    case custom = "custom"

    var title: String {
        switch self {
        case .all: String(localized: "All")
        case .system: String(localized: "System")
        case .custom: String(localized: "Custom")
        }
    }
}
