import SwiftUI

struct ImportAvatarPackageSection: View {
    @Bindable var viewModel: ImportAvatarsViewModel
    var zoomNamespace: Namespace.ID? = nil
    var onImportPackageURL: (() -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme

    private var activePackages: [AvatarPackage] {
        if viewModel.selectedPackages.isEmpty == false {
            return viewModel.selectedPackages
        }
        if let current = viewModel.currentPackage {
            return [current]
        }
        return []
    }

    private var previewIcons: [AvatarIcon] {
        Array(activePackages.flatMap(\.icons).prefix(5))
    }

    private var totalSelectedIconCount: Int {
        activePackages.reduce(0) { $0 + $1.icons.count }
    }

    private var pendingContactsCount: Int {
        viewModel.contacts.filter { importContactHasAvatar($0) == false }.count
    }

    private var selectedPackageIDs: Set<String> {
        Set(activePackages.map(\.id))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            luminousAvatarHeroCard
                .zoomTransitionSource(id: "avatarHeroCard", in: zoomNamespace)

            if viewModel.savedPackages.isEmpty == false {
                savedPackagesCarouselSection
            } else {
                modesShowcaseSection
            }
        }
    }

    // MARK: - Bright Pearlescent Sunlit Avatar Showcase Hero

    private var luminousAvatarHeroCard: some View {
        LuminousHeroCard(cornerRadius: 28, padding: 22, accent: .blue) {
            VStack(spacing: 18) {
                if previewIcons.isEmpty {
                    colorfulAvatarBouquet
                } else {
                    selectedPackAvatarFan
                }

                VStack(spacing: 6) {
                    Text(heroHeadline)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)

                    Text(heroSubheadline)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if viewModel.savedPackages.isEmpty == false {
                    HStack(spacing: 10) {
                        Button {
                            HapticManager.medium()
                            if let onImportPackageURL {
                                onImportPackageURL()
                            } else {
                                viewModel.showingPackageSelector = true
                            }
                        } label: {
                            Label("Import Package", systemImage: "plus.circle.fill")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                        .zoomTransitionSource(id: "importPackageButton", in: zoomNamespace)

                        Button {
                            HapticManager.light()
                            viewModel.showingPackageSelector = true
                        } label: {
                            Label("Package Library", systemImage: "square.grid.2x2.fill")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// Vibrant Apple-Photos / Contact-Poster inspired colorful fanned circular avatar bouquet.
    private var colorfulAvatarBouquet: some View {
        let items: [(symbol: String, gradient: [Color], size: CGFloat, x: CGFloat, y: CGFloat, z: Double)] = [
            ("sparkles", StudioPalette.warmOrangeGradient, 48, -74, 10, 1),
            ("leaf.fill", StudioPalette.mintGradient, 58, -40, 4, 2),
            ("person.crop.circle.fill", StudioPalette.skyGradient, 78, 0, -2, 5),
            ("star.fill", StudioPalette.lavenderGradient, 58, 40, 4, 2),
            ("heart.fill", StudioPalette.roseGradient, 48, 74, 10, 1)
        ]

        return ZStack {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: item.gradient,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: item.size, height: item.size)
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    colorScheme == .dark ? Color.black.opacity(0.4) : Color.white,
                                    lineWidth: item.z == 5 ? 3.5 : 2.5
                                )
                        }
                        .shadow(
                            color: (item.gradient.first ?? .blue).opacity(colorScheme == .dark ? 0.35 : 0.25),
                            radius: item.z == 5 ? 14 : 8,
                            x: 0,
                            y: 5
                        )

                    Image(systemName: item.symbol)
                        .font(.system(size: item.size * 0.44, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .offset(x: item.x, y: item.y)
                .zIndex(item.z)
            }
        }
        .frame(height: 92)
        .accessibilityHidden(true)
    }

    private var selectedPackAvatarFan: some View {
        let sizes: [CGFloat] = [44, 58, 76, 58, 44]
        let offsets: [CGFloat] = [-68, -36, 0, 36, 68]
        let zIndices: [Double] = [1, 2, 5, 2, 1]
        let centerOrder = [2, 1, 3, 0, 4]

        return ZStack {
            ForEach(0..<5, id: \.self) { slot in
                if let rank = centerOrder.firstIndex(of: slot), rank < previewIcons.count {
                    let size = sizes[slot]
                    AvatarThumbnailView(source: .icon(previewIcons[rank]), size: size, tint: .blue)
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    colorScheme == .dark ? Color.black.opacity(0.45) : Color.white,
                                    lineWidth: slot == 2 ? 3.5 : 2.5
                                )
                        }
                        .shadow(
                            color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.14),
                            radius: slot == 2 ? 12 : 6,
                            x: 0,
                            y: 4
                        )
                        .offset(x: offsets[slot])
                        .zIndex(zIndices[slot])
                }
            }
        }
        .frame(height: 86)
        .accessibilityHidden(true)
    }

    private var heroHeadline: String {
        if activePackages.isEmpty {
            return String(localized: "import_hero_headline_empty")
        }
        if activePackages.count == 1, let only = activePackages.first {
            return only.name
        }
        return String(format: String(localized: "import_hero_headline_selected_count"), activePackages.count)
    }

    private var heroSubheadline: String {
        if activePackages.isEmpty {
            return String(localized: "import_hero_subheadline_empty")
        }
        var parts = [String(format: String(localized: "import_hero_total_icons"), totalSelectedIconCount)]
        if !viewModel.contacts.isEmpty {
            parts.append(String(format: String(localized: "import_hero_pending_contacts"), pendingContactsCount))
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Colorful 3-Column Pastel Mode Showcase (First Install)

    private var modesShowcaseSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitleHeader(String(localized: "import_modes_showcase_header"))

            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow {
                    pastelModeShowcaseTile(
                        icon: "person.crop.circle.fill",
                        title: String(localized: "import_mode_single_short_title"),
                        detail: String(localized: "import_mode_single_short_detail"),
                        tint: .blue
                    )

                    pastelModeShowcaseTile(
                        icon: "arrow.triangle.2.circlepath",
                        title: String(localized: "import_mode_sequential_short_title"),
                        detail: String(localized: "import_mode_sequential_short_detail"),
                        tint: .mint
                    )

                    pastelModeShowcaseTile(
                        icon: "hand.point.up.fill",
                        title: String(localized: "import_mode_manual_short_title"),
                        detail: String(localized: "import_mode_manual_short_detail"),
                        tint: .purple
                    )
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func pastelModeShowcaseTile(
        icon: String,
        title: String,
        detail: String,
        tint: Color
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return VStack(spacing: 10) {
            SystemIconBadge(
                systemImage: icon,
                tint: tint,
                size: 38,
                cornerRadius: 12,
                style: .filled
            )

            VStack(spacing: 3) {
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background {
            shape
                .fill(StudioPalette.surface)
                .overlay {
                    shape.fill(
                        LinearGradient(
                            colors: [
                                tint.opacity(colorScheme == .dark ? 0.14 : 0.08),
                                .clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
                .overlay {
                    shape.strokeBorder(
                        tint.opacity(colorScheme == .dark ? 0.22 : 0.14),
                        lineWidth: 0.6
                    )
                }
        }
        .clipShape(shape)
        .shadow(
            color: colorScheme == .dark ? .clear : Color.black.opacity(0.03),
            radius: 8,
            x: 0,
            y: 3
        )
    }

    // MARK: - Saved Packages Horizontal Carousel

    private var savedPackagesCarouselSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitleHeader(String(localized: "Package Library")) {
                Text("\(activePackages.count) / \(viewModel.savedPackages.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(activePackages.isEmpty ? Color.secondary : Color.blue)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.savedPackages, id: \.id) { package in
                        let isSelected = selectedPackageIDs.contains(package.id)
                        StudioSavedPackageCarouselCard(
                            package: package,
                            isSelected: isSelected
                        ) {
                            HapticManager.selection()
                            viewModel.togglePackageSelection(package)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

private struct StudioSavedPackageCarouselCard: View {
    let package: AvatarPackage
    let isSelected: Bool
    let onTap: () -> Void

    private let previewColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 8) {
                    Text(package.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Text(String(format: String(localized: "import_package_icon_count_badge"), package.icons.count))
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? Color.blue : Color.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            isSelected
                                ? Color.blue.opacity(0.12)
                                : StudioPalette.surfaceElevated,
                            in: Capsule()
                        )
                }

                LazyVGrid(columns: previewColumns, spacing: 8) {
                    ForEach(Array(package.icons.prefix(6).enumerated()), id: \.offset) { _, icon in
                        ImportAvatarImage(icon: icon, size: 42)
                    }
                }

                HStack(spacing: 6) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.subheadline)
                        .foregroundStyle(isSelected ? Color.blue : Color(.tertiaryLabel))

                    Text(isSelected ? String(localized: "Selected") : String(localized: "import_package_tap_to_select"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(isSelected ? Color.blue : Color.secondary)
                }
            }
            .padding(14)
            .frame(width: 186, alignment: .leading)
            .background {
                let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
                shape
                    .fill(StudioPalette.surface)
                    .overlay {
                        shape.strokeBorder(
                            isSelected ? Color.blue : StudioPalette.surfaceBorder,
                            lineWidth: isSelected ? 1.5 : 0.6
                        )
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(TactileSurfaceButtonStyle())
    }
}
