import SwiftUI

struct ImportEmptyStateView: View {
    let icon: String
    let message: String
    let action: () -> Void
    let actionLabel: String

    var body: some View {
        GlassSectionCard(cornerRadius: 24, padding: 28) {
            VStack(spacing: 18) {
                SystemIconBadge(
                    systemImage: icon,
                    tint: StudioPalette.accentBlue,
                    size: 52,
                    style: .tinted
                )

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button(action: action) {
                    Text(actionLabel)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(StudioPalette.accentBlue)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct ImportStatusChip: View {
    let title: String
    let value: String?
    let systemImage: String
    let tint: Color
    let fillsWidth: Bool
    let fixedWidth: CGFloat?
    let valueLineLimit: Int?

    init(
        title: String,
        value: String? = nil,
        systemImage: String,
        tint: Color = .secondary,
        fillsWidth: Bool = false,
        fixedWidth: CGFloat? = nil,
        valueLineLimit: Int? = 1
    ) {
        self.title = title
        self.value = value
        self.systemImage = systemImage
        self.tint = tint
        self.fillsWidth = fillsWidth
        self.fixedWidth = fixedWidth
        self.valueLineLimit = valueLineLimit
    }

    private var resolvedIconTint: Color {
        if tint == .red { return StudioPalette.accentCoral }
        if tint == .green { return StudioPalette.accentSuccess }
        if tint == .blue || tint == .accentColor { return StudioPalette.accentBlue }
        return StudioPalette.medallionInk
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(resolvedIconTint)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                if let value, value.isEmpty == false {
                    Text(value)
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .lineLimit(valueLineLimit)
                        .fixedSize(horizontal: false, vertical: valueLineLimit != 1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(
            minWidth: fixedWidth,
            maxWidth: fillsWidth ? .infinity : fixedWidth,
            alignment: .leading
        )
        .background(
            StudioPalette.surfaceElevated,
            in: ConcentricRectangle(corners: .concentric(minimum: 12), isUniform: true)
        )
    }
}

struct ImportSubpanel<Content: View>: View {
    let tint: Color?
    let content: Content

    init(
        tint: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        GlassSectionCard(cornerRadius: 24, padding: 18, tint: tint) {
            VStack(alignment: .leading, spacing: 14) {
                content
            }
        }
    }
}

struct ImportGlassSearchField: View {
    @Binding var text: String
    let prompt: String
    let tint: Color

    init(
        text: Binding<String>,
        prompt: String,
        tint: Color = StudioPalette.accentBlue
    ) {
        self._text = text
        self.prompt = prompt
        self.tint = tint
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            TextField(prompt, text: $text)
                .textFieldStyle(.plain)

            if text.isEmpty == false {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(StudioPalette.surfaceElevated, in: Capsule())
    }
}
