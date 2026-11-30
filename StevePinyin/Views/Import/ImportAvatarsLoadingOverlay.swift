import SwiftUI

struct ImportAvatarsLoadingOverlay: View {
    var viewModel: ImportAvatarsViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                ProgressView()
                    .controlSize(.large)

                VStack(spacing: 6) {
                    Text(NSLocalizedString("Processing...", comment: ""))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if viewModel.currentProcessingContact.isEmpty == false {
                        Text(viewModel.currentProcessingContact)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)

                        if viewModel.totalContactsToProcess > 0 {
                            Text(
                                String.localizedStringWithFormat(
                                    NSLocalizedString("Contact %d of %d", comment: ""),
                                    viewModel.currentProcessingIndex,
                                    viewModel.totalContactsToProcess
                                )
                            )
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        }
                    } else {
                        Text(NSLocalizedString("This may take a moment", comment: ""))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if viewModel.downloadProgress > 0 {
                    VStack(spacing: 6) {
                        ImportProgressBar(value: viewModel.downloadProgress)
                            .frame(width: 220)

                        Text("\(Int((viewModel.downloadProgress * 100).rounded()))%")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 300)
            .glassCard(cornerRadius: 28)
        }
        .transition(.opacity.animation(.easeInOut(duration: 0.2)))
    }
}
