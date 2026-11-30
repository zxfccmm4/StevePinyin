import SwiftUI
import UIKit

// MARK: - Sunlit Apple Flagship Palette (iOS 26/27 Shortcuts × Health × Music)

enum StudioPalette {
    /// Clean, bright luminous canvas in Light Mode; velvety midnight in Dark Mode.
    static let canvas = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.043, green: 0.047, blue: 0.067, alpha: 1) // #0B0C11
                : UIColor(red: 0.961, green: 0.965, blue: 0.980, alpha: 1) // #F5F6FA
        }
    )

    /// Elevated pure white surface in Light Mode; translucent-feel deep charcoal in Dark Mode.
    static let surface = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.110, green: 0.118, blue: 0.149, alpha: 1) // #1C1E26
                : UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1)       // #FFFFFF
        }
    )

    /// Soft inner cell fill inside cards.
    static let surfaceElevated = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.157, green: 0.169, blue: 0.212, alpha: 1) // #282B36
                : UIColor(red: 0.945, green: 0.953, blue: 0.973, alpha: 1) // #F1F3F8
        }
    )

    /// Delicate adaptive border hairline.
    static let surfaceBorder = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.05)
        }
    )

    // MARK: Refined Native Apple System Tones (Vibrant yet harmonious, never garish web neon)
    static let accentBlue = Color.blue
    static let accentCoral = Color(red: 0.96, green: 0.34, blue: 0.28)
    static let accentCoralText = Color.red
    static let accentSuccess = Color.green

    // Curated Apple Shortcuts / Health Gradient Pairs
    static let skyGradient: [Color] = [
        Color(red: 0.16, green: 0.52, blue: 1.0),
        Color(red: 0.24, green: 0.72, blue: 1.0)
    ]

    static let mintGradient: [Color] = [
        Color(red: 0.11, green: 0.74, blue: 0.56),
        Color(red: 0.17, green: 0.82, blue: 0.68)
    ]

    static let warmOrangeGradient: [Color] = [
        Color(red: 1.0, green: 0.52, blue: 0.18),
        Color(red: 1.0, green: 0.67, blue: 0.25)
    ]

    static let lavenderGradient: [Color] = [
        Color(red: 0.55, green: 0.36, blue: 0.96),
        Color(red: 0.71, green: 0.48, blue: 1.0)
    ]

    static let cyanGradient: [Color] = [
        Color(red: 0.10, green: 0.66, blue: 0.94),
        Color(red: 0.26, green: 0.79, blue: 0.98)
    ]

    static let roseGradient: [Color] = [
        Color(red: 0.98, green: 0.28, blue: 0.36),
        Color(red: 1.0, green: 0.44, blue: 0.46)
    ]

    static let appleIntelligenceBorder = AngularGradient(
        colors: [
            Color(red: 0.38, green: 0.64, blue: 1.0),
            Color(red: 0.76, green: 0.44, blue: 0.98),
            Color(red: 1.0, green: 0.46, blue: 0.64),
            Color(red: 1.0, green: 0.66, blue: 0.34),
            Color(red: 0.38, green: 0.64, blue: 1.0)
        ],
        center: .center
    )

    static let medallionFill = surfaceElevated
    static let medallionInk = Color.primary
}

// MARK: - Sunlit Atmospheric Canvas Backdrop

/// Whisper-soft top aurora wash echoing Apple Health Summary & Apple Music on iOS 26/27.
/// Stays bright and sunlit in Light Mode, softly luminous in Dark Mode.
struct AmbientGlassBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .top) {
            StudioPalette.canvas

            LinearGradient(
                colors: colorScheme == .dark
                    ? [
                        Color(red: 0.12, green: 0.24, blue: 0.52).opacity(0.32),
                        Color(red: 0.22, green: 0.14, blue: 0.42).opacity(0.16),
                        .clear
                    ]
                    : [
                        Color(red: 0.80, green: 0.89, blue: 1.0).opacity(0.55),
                        Color(red: 0.91, green: 0.87, blue: 1.0).opacity(0.28),
                        .clear
                    ],
                startPoint: .topLeading,
                endPoint: .bottom
            )
            .frame(height: 360)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Apple Shortcuts / Health Sculptural Cards

/// Vibrant Apple Shortcuts-style full-bleed gradient feature card with frosted icon badge
/// and subtle ambient SF Symbol watermark tucked in the bottom-right corner.
struct VibrantFeatureCard: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let watermarkImage: String
    let gradient: [Color]
    let action: () -> Void

    init(
        title: String,
        subtitle: String,
        systemImage: String,
        watermarkImage: String? = nil,
        gradient: [Color],
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.watermarkImage = watermarkImage ?? systemImage
        self.gradient = gradient
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
            ZStack(alignment: .bottomTrailing) {
                // Soft ambient watermark icon like Apple Shortcuts / Fitness+
                Image(systemName: watermarkImage)
                    .font(.system(size: 74, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.14))
                    .offset(x: 12, y: 14)

                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center) {
                        Image(systemName: systemImage)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.22), in: Circle())
                            .overlay {
                                Circle()
                                    .strokeBorder(.white.opacity(0.28), lineWidth: 0.5)
                            }

                        Spacer(minLength: 0)

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.85))
                            .frame(width: 26, height: 26)
                            .background(.white.opacity(0.18), in: Circle())
                    }

                    Spacer(minLength: 4)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(subtitle)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.88))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 148, maxHeight: .infinity, alignment: .topLeading)
            }
            .background {
                LinearGradient(
                    colors: gradient,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay {
                    LinearGradient(
                        colors: [.white.opacity(0.24), .clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                }
                .overlay {
                    shape.strokeBorder(.white.opacity(0.26), lineWidth: 0.75)
                }
            }
            .clipShape(shape)
            .containerShape(.rect(cornerRadius: 26))
            .shadow(color: (gradient.first ?? .blue).opacity(0.24), radius: 14, x: 0, y: 8)
            .contentShape(shape)
        }
        .buttonStyle(TactileSurfaceButtonStyle())
    }
}

/// Soft pearlescent sunlit hero surface (bright airy pastel MeshGradient in Light Mode,
/// velvety iridescent twilight in Dark Mode — NEVER a harsh black slab in Light Mode).
struct LuminousHeroCard<Content: View>: View {
    var cornerRadius: CGFloat = 28
    var padding: CGFloat = 20
    var accent: Color = .blue
    @ViewBuilder let content: Content

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    if colorScheme == .dark {
                        MeshGradient(
                            width: 3,
                            height: 3,
                            points: [
                                [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                                [0.0, 0.5], [0.5, 0.45], [1.0, 0.5],
                                [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                            ],
                            colors: [
                                Color(red: 0.11, green: 0.15, blue: 0.25),
                                Color(red: 0.16, green: 0.15, blue: 0.29),
                                Color(red: 0.10, green: 0.18, blue: 0.24),
                                Color(red: 0.10, green: 0.12, blue: 0.18),
                                accent.opacity(0.24),
                                Color(red: 0.11, green: 0.13, blue: 0.19),
                                Color(red: 0.09, green: 0.10, blue: 0.14),
                                Color(red: 0.10, green: 0.11, blue: 0.16),
                                Color(red: 0.09, green: 0.10, blue: 0.14)
                            ]
                        )
                    } else {
                        MeshGradient(
                            width: 3,
                            height: 3,
                            points: [
                                [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                                [0.0, 0.5], [0.5, 0.45], [1.0, 0.5],
                                [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                            ],
                            colors: [
                                Color(red: 0.91, green: 0.95, blue: 1.0),
                                Color(red: 0.95, green: 0.92, blue: 1.0),
                                Color(red: 0.90, green: 0.98, blue: 0.96),
                                Color(red: 0.98, green: 0.99, blue: 1.0),
                                Color.white,
                                Color(red: 0.97, green: 0.98, blue: 1.0),
                                Color.white,
                                Color(red: 0.98, green: 0.98, blue: 1.0),
                                Color.white
                            ]
                        )
                    }
                }
                .overlay {
                    shape.strokeBorder(
                        colorScheme == .dark
                            ? Color.white.opacity(0.14)
                            : Color.white.opacity(0.90),
                        lineWidth: 1
                    )
                }
            }
            .clipShape(shape)
            .containerShape(.rect(cornerRadius: cornerRadius))
            .shadow(
                color: colorScheme == .dark
                    ? Color.black.opacity(0.32)
                    : Color(red: 0.35, green: 0.45, blue: 0.65).opacity(0.10),
                radius: 18,
                x: 0,
                y: 8
            )
    }
}

/// Soft pastel-tinted Bento card (like Apple Health / Tips featured cards).
struct PastelBentoTile: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    var actionBadge: String? = nil
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
            HStack(spacing: 14) {
                SystemIconBadge(
                    systemImage: systemImage,
                    tint: tint,
                    size: 42,
                    cornerRadius: 13,
                    style: .filled
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                if let actionBadge {
                    Text(actionBadge)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(tint.opacity(colorScheme == .dark ? 0.22 : 0.14), in: Capsule())
                } else {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                shape
                    .fill(StudioPalette.surface)
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    tint.opacity(colorScheme == .dark ? 0.14 : 0.08),
                                    tint.opacity(colorScheme == .dark ? 0.03 : 0.015)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }
                    .overlay {
                        shape.strokeBorder(
                            tint.opacity(colorScheme == .dark ? 0.22 : 0.14),
                            lineWidth: 0.75
                        )
                    }
            }
            .clipShape(shape)
            .containerShape(.rect(cornerRadius: 24))
            .shadow(
                color: colorScheme == .dark ? .clear : tint.opacity(0.06),
                radius: 10,
                x: 0,
                y: 4
            )
            .contentShape(shape)
        }
        .buttonStyle(TactileSurfaceButtonStyle())
    }
}

/// Compact 2-column vertical pastel Bento card (used for File / URL vCard import).
struct CompactPastelCard: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SystemIconBadge(
                        systemImage: systemImage,
                        tint: tint,
                        size: 38,
                        cornerRadius: 12,
                        style: .filled
                    )

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(15)
            .frame(maxWidth: .infinity, minHeight: 112, maxHeight: .infinity, alignment: .topLeading)
            .background {
                shape
                    .fill(StudioPalette.surface)
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    tint.opacity(colorScheme == .dark ? 0.13 : 0.07),
                                    .clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }
                    .overlay {
                        shape.strokeBorder(
                            colorScheme == .dark ? Color.white.opacity(0.10) : tint.opacity(0.12),
                            lineWidth: 0.6
                        )
                    }
            }
            .clipShape(shape)
            .containerShape(.rect(cornerRadius: 24))
            .shadow(
                color: colorScheme == .dark ? .clear : Color.black.opacity(0.035),
                radius: 8,
                x: 0,
                y: 3
            )
            .contentShape(shape)
        }
        .buttonStyle(TactileSurfaceButtonStyle())
    }
}

// MARK: - Section Headers & Surfaces

struct SectionTitleHeader<Trailing: View>: View {
    let title: String
    let trailing: Trailing

    init(_ title: String, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)

            trailing
        }
        .padding(.horizontal, 6)
    }
}

/// Crisp sunlit elevated card with delicate shadow and optional soft pastel tint.
struct GlassSectionCard<Content: View>: View {
    var cornerRadius: CGFloat = 24
    var padding: CGFloat = 18
    var tint: Color? = nil
    @ViewBuilder let content: Content

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                shape
                    .fill(StudioPalette.surface)
                    .overlay {
                        if let tint {
                            shape.fill(
                                LinearGradient(
                                    colors: [
                                        tint.opacity(colorScheme == .dark ? 0.12 : 0.06),
                                        .clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        }
                    }
                    .overlay {
                        shape.strokeBorder(
                            tint != nil
                                ? tint!.opacity(colorScheme == .dark ? 0.22 : 0.12)
                                : StudioPalette.surfaceBorder,
                            lineWidth: 0.6
                        )
                    }
            }
            .clipShape(shape)
            .containerShape(.rect(cornerRadius: cornerRadius))
            .shadow(
                color: colorScheme == .dark ? .clear : Color.black.opacity(0.035),
                radius: 10,
                x: 0,
                y: 4
            )
    }
}

// MARK: - Vibrant Apple Squircle Icon Badges & Rows

/// Jewel-like vibrant Apple squircle icon badge (restores joyful iOS color richness).
struct SystemIconBadge: View {
    let systemImage: String
    let tint: Color
    var size: CGFloat = 34
    var cornerRadius: CGFloat = 10
    var style: Style = .filled

    enum Style {
        case filled
        case tinted
        case monochrome
        case accent
    }

    private var effectiveTint: Color {
        tint == .primary ? .blue : tint
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        Image(systemName: systemImage)
            .font(.system(size: size * 0.45, weight: .semibold))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(isFilled ? .white : effectiveTint)
            .frame(width: size, height: size)
            .background {
                if isFilled {
                    shape.fill(
                        LinearGradient(
                            colors: [effectiveTint, effectiveTint.opacity(0.78)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        shape.strokeBorder(.white.opacity(0.24), lineWidth: 0.5)
                    }
                } else {
                    shape.fill(effectiveTint.opacity(0.14))
                }
            }
    }

    private var isFilled: Bool {
        switch style {
        case .filled, .accent: true
        case .tinted, .monochrome: false
        }
    }
}

/// Primary 2-column action tile with luminous squircle badge.
struct GlassActionTile: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        CompactPastelCard(
            title: title,
            subtitle: subtitle,
            systemImage: systemImage,
            tint: tint,
            action: action
        )
    }
}

/// Interactive row with vibrant Apple squircle badge and clean typography.
struct GlassRowButton: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    var trailingSystemImage: String = "chevron.right"
    var isDestructive: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                SystemIconBadge(
                    systemImage: systemImage,
                    tint: isDestructive ? .red : tint,
                    size: 36,
                    cornerRadius: 10,
                    style: .filled
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(isDestructive ? .red : .primary)
                        .lineLimit(1)

                    if subtitle.isEmpty == false {
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Spacer(minLength: 8)

                Image(systemName: trailingSystemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 6)
            .contentShape(.rect)
        }
        .buttonStyle(TactileRowButtonStyle())
    }
}

struct InsetRowDivider: View {
    var leadingInset: CGFloat = 50

    var body: some View {
        Divider()
            .padding(.leading, leadingInset)
    }
}

/// Concentric stat tile with soft colorful icon circle & tabular digits.
struct GlassMetricBadge: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    private var resolvedTint: Color {
        tint == .primary ? .blue : tint
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(resolvedTint)
                .frame(width: 30, height: 30)
                .background(resolvedTint.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            StudioPalette.surfaceElevated,
            in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
        )
    }
}

struct GlassInfoChip: View {
    let title: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tint)

            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tint.opacity(0.12), in: Capsule())
    }
}

// MARK: - Tactile Button Styles

struct TactileSurfaceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1.0)
            .opacity(configuration.isPressed ? 0.94 : 1.0)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}

struct TactileRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

// MARK: - View Modifiers

extension View {
    /// Applies sunlit iOS 26/27 atmospheric canvas and soft Liquid Glass scroll-edge feathering.
    func systemCanvasScrollStyle() -> some View {
        self
            .scrollEdgeEffectStyle(.soft, for: .all)
            .background(AmbientGlassBackdrop())
    }

    @ViewBuilder
    func surfaceCard(
        cornerRadius: CGFloat = 24,
        tint: Color? = nil
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        self
            .background {
                shape
                    .fill(StudioPalette.surface)
                    .overlay {
                        if let tint {
                            shape.fill(tint.opacity(0.06))
                        }
                    }
                    .overlay {
                        shape.strokeBorder(StudioPalette.surfaceBorder, lineWidth: 0.6)
                    }
            }
            .clipShape(shape)
            .containerShape(.rect(cornerRadius: cornerRadius))
    }

    /// True Liquid Glass modifier — reserve strictly for floating chrome, overlays, and docks.
    @ViewBuilder
    func glassCard(
        cornerRadius: CGFloat = 26,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if let tint {
            if interactive {
                self.glassEffect(.regular.tint(tint.opacity(0.14)).interactive(), in: shape)
            } else {
                self.glassEffect(.regular.tint(tint.opacity(0.14)), in: shape)
            }
        } else if interactive {
            self.glassEffect(.regular.interactive(), in: shape)
        } else {
            self.glassEffect(.regular, in: shape)
        }
    }

    /// True Liquid Glass capsule — reserve strictly for floating pills and toolbar controls.
    @ViewBuilder
    func glassCapsule(
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        if let tint {
            if interactive {
                self.glassEffect(.regular.tint(tint.opacity(0.14)).interactive(), in: Capsule())
            } else {
                self.glassEffect(.regular.tint(tint.opacity(0.14)), in: Capsule())
            }
        } else if interactive {
            self.glassEffect(.regular.interactive(), in: Capsule())
        } else {
            self.glassEffect(.regular, in: Capsule())
        }
    }

    /// Applies iOS 18+ native matched zoom transition source with safe fallback below iOS 18.
    @ViewBuilder
    func zoomTransitionSource<ID: Hashable>(
        id: ID,
        in namespace: Namespace.ID?
    ) -> some View {
        if let namespace {
            modifier(ZoomTransitionSourceModifier(id: id, namespace: namespace))
        } else {
            self
        }
    }

    /// Applies iOS 18+ native zoom navigation transition destination with safe fallback below iOS 18.
    @ViewBuilder
    func zoomTransitionDestination<ID: Hashable>(
        sourceID: ID,
        in namespace: Namespace.ID?
    ) -> some View {
        if let namespace {
            modifier(ZoomTransitionDestinationModifier(sourceID: sourceID, namespace: namespace))
        } else {
            self
        }
    }
}

// MARK: - iOS 18+ Native Zoom Transition Modifiers

private struct ZoomTransitionSourceModifier<ID: Hashable>: ViewModifier {
    let id: ID
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

private struct ZoomTransitionDestinationModifier<ID: Hashable>: ViewModifier {
    let sourceID: ID
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            content
        }
    }
}
