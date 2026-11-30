import SwiftUI

struct WhatsNewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let release: WhatsNewRelease
    let displayVersion: String
    let features: [WhatsNewFeature]
    let presentationMode: WhatsNewPresentationMode
    var onContinue: (() -> Void)?
    var onClose: (() -> Void)?

    @State private var hasAppeared = false

    private enum Metrics {
        static let appIconSize: CGFloat = 64
        static let appIconCornerRatio: CGFloat = 0.2237
        static let contentMaxWidth: CGFloat = 440
        static let featureRowSpacing: CGFloat = 20
        static let iconTextSpacing: CGFloat = 16
        static let iconSymbolSize: CGFloat = 26
        static let iconColumnWidth: CGFloat = 32
        static let headerInitialOffsetY: CGFloat = 7
        static let featureInitialOffsetY: CGFloat = 11
        static let staggerInterval: Double = 0.05
        static let springResponse: Double = 0.45
        static let springDamping: Double = 0.86
    }

    init(
        release: WhatsNewRelease? = nil,
        displayVersion: String? = nil,
        features: [WhatsNewFeature]? = nil,
        presentationMode: WhatsNewPresentationMode = .automatic,
        onContinue: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil
    ) {
        let store = WhatsNewStore()
        let resolved = WhatsNewCatalog.default.resolvedContent(for: store.currentVersion)
        let fallbackRelease = resolved?.release ?? WhatsNewRelease(
            version: "3.0",
            releaseNotesURL: WhatsNewCatalog.releasesBaseURL,
            features: []
        )

        let effectiveRelease = release ?? fallbackRelease
        self.release = effectiveRelease
        self.displayVersion = displayVersion ?? resolved?.displayVersion ?? effectiveRelease.version
        self.features = features ?? effectiveRelease.features(for: .current)
        self.presentationMode = presentationMode
        self.onContinue = onContinue
        self.onClose = onClose
    }

    private var appDisplayName: String {
        Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String
            ?? Bundle.main.infoDictionary?["CFBundleName"] as? String
            ?? "StevePinyin"
    }

    private var isContentVisible: Bool {
        reduceMotion || hasAppeared
    }

    private var showsCloseButton: Bool {
        presentationMode == .manual
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 32) {
                headerSection
                featuresSection
            }
            .frame(maxWidth: Metrics.contentMaxWidth)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 28)
            .padding(.top, showsCloseButton ? 52 : 40)
            .padding(.bottom, 32)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomActionBar
        }
        .overlay(alignment: .topTrailing) {
            if showsCloseButton {
                manualCloseButton
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard !hasAppeared else { return }
            if reduceMotion {
                hasAppeared = true
            } else {
                // Allow initial frame with offset to commit before springing into place.
                try? await Task.sleep(for: .milliseconds(20))
                hasAppeared = true
            }
        }
    }

    // MARK: - Top Header

    private var headerSection: some View {
        let iconRadius = Metrics.appIconSize * Metrics.appIconCornerRatio
        let iconShape = RoundedRectangle(cornerRadius: iconRadius, style: .continuous)

        return VStack(spacing: 16) {
            Image("AppLogo")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: Metrics.appIconSize, height: Metrics.appIconSize)
                .clipShape(iconShape)
                .overlay {
                    iconShape.strokeBorder(
                        Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.08),
                        lineWidth: 0.5
                    )
                }
                .shadow(
                    color: Color.accentColor.opacity(colorScheme == .dark ? 0.30 : 0.22),
                    radius: 14,
                    x: 0,
                    y: 6
                )
                .accessibilityHidden(true)

            VStack(spacing: 10) {
                Text(String(format: WhatsNewStrings.titleFormat, appDisplayName))
                    .font(.largeTitle.bold())
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(String(format: WhatsNewStrings.versionFormat, displayVersion))
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(
                        Color.accentColor.opacity(colorScheme == .dark ? 0.18 : 0.12),
                        in: Capsule()
                    )
            }
        }
        .frame(maxWidth: .infinity)
        .opacity(isContentVisible ? 1 : 0)
        .offset(y: isContentVisible ? 0 : Metrics.headerInitialOffsetY)
        .animation(
            reduceMotion
                ? nil
                : .spring(response: Metrics.springResponse, dampingFraction: Metrics.springDamping),
            value: hasAppeared
        )
    }

    // MARK: - Feature Highlights

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: Metrics.featureRowSpacing) {
            ForEach(Array(features.enumerated()), id: \.element.id) { index, feature in
                featureRow(feature, index: index)
            }
        }
        .frame(maxWidth: Metrics.contentMaxWidth, alignment: .leading)
    }

    private func featureRow(_ feature: WhatsNewFeature, index: Int) -> some View {
        HStack(alignment: .top, spacing: Metrics.iconTextSpacing) {
            Image(systemName: feature.symbolName)
                .font(.system(size: Metrics.iconSymbolSize, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(feature.accent.color)
                .frame(width: Metrics.iconColumnWidth, height: Metrics.iconColumnWidth, alignment: .center)
                .padding(.top, 1)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(feature.title)
                    .font(.headline.bold())
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(feature.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .opacity(isContentVisible ? 1 : 0)
        .offset(y: isContentVisible ? 0 : Metrics.featureInitialOffsetY)
        .animation(
            reduceMotion
                ? nil
                : .spring(response: Metrics.springResponse, dampingFraction: Metrics.springDamping)
                    .delay(Metrics.staggerInterval * Double(index + 1)),
            value: hasAppeared
        )
    }

    // MARK: - Bottom Action Bar

    private var bottomActionBar: some View {
        VStack(spacing: 14) {
            Button {
                HapticManager.light()
                openURL(release.releaseNotesURL)
            } label: {
                HStack(spacing: 4) {
                    Text(WhatsNewStrings.viewFullReleaseNotes)
                    Image(systemName: "arrow.up.forward")
                        .font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isLink)

            Button {
                HapticManager.medium()
                handleContinue()
            } label: {
                Text(WhatsNewStrings.continueTitle)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            .tint(Color.accentColor)
            .keyboardShortcut(.defaultAction)
        }
        .frame(maxWidth: Metrics.contentMaxWidth)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(uiColor: .separator).opacity(0.45))
                .frame(height: 1 / max(displayScale, 1))
        }
    }

    // MARK: - Manual Close Button

    private var manualCloseButton: some View {
        Button {
            HapticManager.light()
            handleClose()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.secondary)
                .frame(width: 30, height: 30)
                .background(.ultraThinMaterial, in: Circle())
                .overlay {
                    Circle()
                        .strokeBorder(
                            Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.06),
                            lineWidth: 0.5
                        )
                }
        }
        .buttonStyle(.plain)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Circle())
        .padding(.top, 10)
        .padding(.trailing, 12)
        .accessibilityLabel(WhatsNewStrings.close)
        .keyboardShortcut(.cancelAction)
    }

    // MARK: - Actions

    private func handleContinue() {
        if let onContinue {
            onContinue()
        } else {
            dismiss()
        }
    }

    private func handleClose() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }
}

private enum WhatsNewStrings {
    static var titleFormat: String { String(localized: "whats_new_title_format") }
    static var versionFormat: String { String(localized: "Version %@") }
    static var viewFullReleaseNotes: String { String(localized: "whats_new_view_full_release_notes") }
    static var continueTitle: String { String(localized: "Continue") }
    static var close: String { String(localized: "Close") }
}

#Preview("Automatic") {
    WhatsNewView(presentationMode: .automatic)
}

#Preview("Manual") {
    WhatsNewView(presentationMode: .manual)
}
