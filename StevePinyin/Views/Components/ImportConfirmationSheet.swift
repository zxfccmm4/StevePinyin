import SwiftUI

struct ImportConfirmationSheet: View {
    let state: AvatarImportConfirmationState
    var viewModel: ImportAvatarsViewModel

    @Environment(\.dismiss) private var dismiss
    @State private var isConfirming = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroPanel
                    detailPanel
                    previewPanel
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 28)
            }
            .systemCanvasScrollStyle()
            .navigationTitle(state.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("Cancel", comment: "")) {
                        dismiss()
                    }
                    .disabled(isConfirming)
                }
            }
            .safeAreaBar(edge: .bottom) {
                confirmBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var heroPanel: some View {
        GlassSectionCard(cornerRadius: 24, padding: 18) {
            HStack(alignment: .center, spacing: 14) {
                SystemIconBadge(
                    systemImage: "checkmark.shield.fill",
                    tint: .teal,
                    size: 48,
                    cornerRadius: 14,
                    style: .tinted
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(NSLocalizedString("Review Before Writing", comment: ""))
                        .font(.headline)

                    Text(state.primarySummary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
        }
    }

    private var detailPanel: some View {
        GlassSectionCard(cornerRadius: 24, padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text(NSLocalizedString("Import Scope", comment: ""))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                    GridRow {
                        GlassMetricBadge(
                            title: NSLocalizedString("Mode", comment: ""),
                            value: state.modeTitle,
                            systemImage: state.importMode.systemImageName,
                            tint: .blue
                        )
                        GlassMetricBadge(
                            title: NSLocalizedString("Contacts", comment: ""),
                            value: "\(state.contactCount)",
                            systemImage: "person.2.fill",
                            tint: .teal
                        )
                    }
                    GridRow {
                        GlassMetricBadge(
                            title: NSLocalizedString("Avatars", comment: ""),
                            value: "\(state.uniqueAvatarCount)",
                            systemImage: "photo.stack",
                            tint: .purple
                        )
                        GlassMetricBadge(
                            title: NSLocalizedString("Package", comment: ""),
                            value: state.packageSummary,
                            systemImage: "archivebox.fill",
                            tint: .orange
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var previewPanel: some View {
        if state.previewNames.isEmpty == false {
            GlassSectionCard(cornerRadius: 24, padding: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(NSLocalizedString("First Contacts", comment: ""))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    ForEach(Array(state.previewNames.enumerated()), id: \.offset) { index, name in
                        HStack(spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.purple)
                                .frame(width: 24, height: 24)
                                .background(Color.purple.opacity(0.12), in: Circle())

                            Text(name)
                                .font(.subheadline.weight(.medium))

                            Spacer()
                        }

                        if index < state.previewNames.count - 1 {
                            Divider().padding(.leading, 34)
                        }
                    }
                }
            }
        }
    }

    private var confirmBar: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(NSLocalizedString("This will update Contacts", comment: ""))
                        .font(.subheadline.weight(.semibold))

                    Text(NSLocalizedString("You can cancel now or confirm the write operation.", comment: ""))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Button {
                    confirmImport()
                } label: {
                    HStack(spacing: 6) {
                        if isConfirming {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "square.and.arrow.down.fill")
                        }

                        Text(NSLocalizedString("Import", comment: ""))
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(.blue)
                .disabled(isConfirming)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .glassCard(cornerRadius: 26)
        }
    }

    private func confirmImport() {
        guard isConfirming == false else { return }
        isConfirming = true

        Task {
            dismiss()
            try? await Task.sleep(nanoseconds: 200_000_000)

            do {
                try await viewModel.importSelectedAvatars()
            } catch {
                viewModel.showError(error.localizedDescription)
            }
        }
    }
}
