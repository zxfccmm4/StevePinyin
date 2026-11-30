import SwiftUI

/// Native capsule progress track adapting cleanly to Light & Dark Mode.
struct ImportProgressBar: View {
    let value: Double
    var tint: Color = .accentColor

    var body: some View {
        GeometryReader { geometry in
            let clamped = max(0, min(CGFloat(value), 1))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(.quaternarySystemFill))

                Capsule()
                    .fill(tint.gradient)
                    .frame(width: clamped * geometry.size.width)
                    .animation(.snappy(duration: 0.25), value: clamped)
            }
        }
        .frame(height: 8)
    }
}

#Preview {
    ImportProgressBar(value: 0.62)
        .padding()
}
