import SwiftUI

/// Vibrant Apple-native radio-row mode selector inside a luminous surface card.
struct ImportModeButton: View {
    let mode: AvatarImportMode
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                SystemIconBadge(
                    systemImage: iconName,
                    tint: modeTint,
                    size: 38,
                    cornerRadius: 11,
                    style: isSelected ? .filled : .tinted
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)

                    Text(description)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? modeTint : Color(.tertiaryLabel))
                    .animation(.snappy(duration: 0.2), value: isSelected)
            }
            .padding(.vertical, 8)
            .contentShape(.rect)
        }
        .buttonStyle(TactileRowButtonStyle())
    }

    private var modeTint: Color {
        switch mode {
        case .single: .blue
        case .sequential: .mint
        case .manual: .purple
        }
    }

    private var iconName: String {
        switch mode {
        case .single: "person.crop.circle.fill"
        case .sequential: "arrow.triangle.2.circlepath"
        case .manual: "hand.point.up.fill"
        }
    }

    private var title: String {
        switch mode {
        case .single: String(localized: "single_avatar_title")
        case .sequential: String(localized: "sequential_avatar_title")
        case .manual: String(localized: "manual_avatar_title")
        }
    }

    private var description: String {
        switch mode {
        case .single: String(localized: "single_avatar_description")
        case .sequential: String(localized: "sequential_avatar_description")
        case .manual: String(localized: "manual_avatar_description")
        }
    }
}

#Preview {
    ImportModeSelectionSection(selectedMode: .sequential, onSelectMode: { _ in })
        .padding()
        .background(StudioPalette.canvas)
}
