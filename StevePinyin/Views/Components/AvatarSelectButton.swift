import SwiftUI

/// Concentric avatar choice cell for Single Avatar mode.
struct ImportAvatarSelectButton: View {
    let icon: AvatarIcon
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 8) {
                ZStack(alignment: .bottomTrailing) {
                    ImportAvatarImage(icon: icon, size: 58)
                        .overlay(
                            Circle()
                                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2.5)
                        )

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.subheadline)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Color.accentColor)
                            .offset(x: 2, y: 2)
                    }
                }

                Text(icon.name)
                    .font(.caption.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.accentColor : .primary)
                    .lineLimit(1)
                    .frame(width: 72)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 12)
            .background(
                isSelected ? Color.accentColor.opacity(0.12) : Color(.tertiarySystemGroupedBackground),
                in: ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true)
            )
        }
        .buttonStyle(TactileSurfaceButtonStyle())
        .animation(.snappy(duration: 0.2), value: isSelected)
    }
}

#Preview {
    Text(verbatim: "AvatarSelectButton Component")
        .padding()
}
