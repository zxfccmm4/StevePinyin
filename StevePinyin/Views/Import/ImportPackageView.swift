import SwiftUI
import UIKit

struct ImportPackageView: View {
    @Bindable var viewModel: ImportAvatarsViewModel
    @Binding var isPresented: Bool
    var onImportSuccess: ((String) -> Void)?

    @State private var urlString = ""
    @State private var isDownloading = false
    @State private var showingError = false
    @State private var errorMessage = ""

    private var trimmedURLString: String {
        urlString.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isValidURL: Bool {
        guard !trimmedURLString.isEmpty else { return false }
        let candidate = (trimmedURLString.lowercased().hasPrefix("http://") || trimmedURLString.lowercased().hasPrefix("https://"))
            ? trimmedURLString
            : "https://" + trimmedURLString
        guard let url = URL(string: candidate), let host = url.host() else { return false }
        return host.contains(".") || host == "localhost"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Add custom avatar packages from URL")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)

                    urlInputCard
                    instructionsCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .systemCanvasScrollStyle()
            .safeAreaBar(edge: .bottom) {
                bottomActionBar
            }
            .navigationTitle("Import Package")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .disabled(isDownloading)
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK") {}
            } message: {
                Text(errorMessage)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var urlInputCard: some View {
        GlassSectionCard(cornerRadius: 24, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Package URL")
                        .font(.headline)

                    Spacer()

                    Button {
                        if let pasted = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
                           !pasted.isEmpty {
                            HapticManager.light()
                            urlString = pasted
                        }
                    } label: {
                        Label("Paste URL", systemImage: "doc.on.clipboard")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }

                HStack(spacing: 10) {
                    Image(systemName: "globe")
                        .foregroundStyle(.secondary)

                    TextField(
                        "https://example.com/package.json",
                        text: $urlString
                    )
                    .textFieldStyle(.plain)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .font(.subheadline.monospaced())
                    .submitLabel(.go)
                    .onSubmit {
                        Task { await importPackage() }
                    }

                    if !urlString.isEmpty {
                        Button {
                            urlString = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    Color(.tertiarySystemGroupedBackground),
                    in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
                )

                if !trimmedURLString.isEmpty {
                    Label(
                        isValidURL
                            ? String(localized: "Valid URL format")
                            : String(localized: "Please enter a valid URL"),
                        systemImage: isValidURL ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(isValidURL ? .green : .orange)
                }
            }
        }
    }

    private var instructionsCard: some View {
        GlassSectionCard(cornerRadius: 24, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                Text("How It Works")
                    .font(.headline)

                VStack(alignment: .leading, spacing: 12) {
                    instructionRow(
                        index: 1,
                        title: String(localized: "Enter package URL"),
                        subtitle: String(localized: "Paste a package link and pull it straight into your active library."),
                        tint: .blue
                    )
                    Divider().padding(.leading, 40)
                    instructionRow(
                        index: 2,
                        title: String(localized: "Tap Import to download the package"),
                        subtitle: String(localized: "We'll fetch and validate the package"),
                        tint: .purple
                    )
                    Divider().padding(.leading, 40)
                    instructionRow(
                        index: 3,
                        title: String(localized: "Ready to Use"),
                        subtitle: String(localized: "Package will be available immediately"),
                        tint: .green
                    )
                }
            }
        }
    }

    private var bottomActionBar: some View {
        GlassEffectContainer {
            Button {
                Task { await importPackage() }
            } label: {
                HStack(spacing: 8) {
                    if isDownloading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "square.and.arrow.down")
                    }
                    Text(
                        isDownloading
                            ? String(localized: "Importing...")
                            : String(localized: "Import Package")
                    )
                    .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .disabled(!isValidURL || isDownloading)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    private func instructionRow(
        index: Int,
        title: String,
        subtitle: String,
        tint: Color
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index)")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(tint.opacity(0.14), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func importPackage() async {
        guard isValidURL, !isDownloading else { return }
        isDownloading = true
        defer { isDownloading = false }

        do {
            let packageId = try await viewModel.importPackage(from: trimmedURLString)
            HapticManager.success()
            onImportSuccess?(packageId)
            isPresented = false
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
            HapticManager.error()
        }
    }
}
