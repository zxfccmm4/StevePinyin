import SwiftUI

struct DetectionProgressView: View {
    let progress: Float

    var body: some View {
        GlassSectionCard(cornerRadius: 26, padding: 28) {
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .stroke(Color(.quaternarySystemFill), lineWidth: 12)
                        .frame(width: 132, height: 132)

                    Circle()
                        .trim(from: 0, to: CGFloat(progress))
                        .stroke(
                            Color.orange.gradient,
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .frame(width: 132, height: 132)
                        .rotationEffect(.degrees(-90))
                        .animation(.snappy(duration: 0.3), value: progress)

                    VStack(spacing: 2) {
                        Text("\(Int((progress * 100).rounded()))%")
                            .font(.title.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(.primary)

                        Text("Detecting")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(spacing: 6) {
                    Text("Detecting Duplicate Contacts")
                        .font(.headline)

                    Text("Please wait while we scan your contacts for duplicates")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct DuplicateDeletingOverlay: View {
    var duplicateManager: DuplicateContactManager

    var body: some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                ProgressView()
                    .controlSize(.large)
                    .tint(.red)

                VStack(spacing: 6) {
                    Text("Deleting...")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if !duplicateManager.currentDeletingContact.isEmpty {
                        Text(duplicateManager.currentDeletingContact)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)

                        if duplicateManager.totalContactsToDelete > 0 {
                            Text(String.localizedStringWithFormat(
                                String(localized: "Contact %d of %d"),
                                duplicateManager.currentDeletingIndex,
                                duplicateManager.totalContactsToDelete
                            ))
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("This may take a moment")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if duplicateManager.deleteProgress > 0 {
                    ImportProgressBar(value: Double(duplicateManager.deleteProgress), tint: .red)
                        .frame(width: 220)
                }

                Button("Cancel", role: .cancel) {
                    duplicateManager.cancelDeletion()
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
            }
            .padding(26)
            .frame(maxWidth: 300)
            .glassCard(cornerRadius: 28)
        }
        .transition(.opacity.animation(.easeInOut(duration: 0.2)))
    }
}
