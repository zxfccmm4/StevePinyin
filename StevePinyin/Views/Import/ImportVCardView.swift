import Contacts
import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ImportVCardView: View {
    @State private var viewModel: ImportVCardViewModel

    @MainActor
    init(viewModel: ImportVCardViewModel? = nil) {
        _viewModel = State(initialValue: viewModel ?? ImportVCardViewModel())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        GlassActionTile(
                            title: String(localized: "China Yellow Pages"),
                            subtitle: String(localized: "vcard_yellow_pages_tile_subtitle"),
                            systemImage: "phone.circle.fill",
                            tint: .orange
                        ) {
                            HapticManager.medium()
                            viewModel.startChinaYellowPagesImport(fromConfirmationDialog: false)
                        }

                        GlassActionTile(
                            title: String(localized: "From File"),
                            subtitle: String(localized: "vcard_from_file_tile_subtitle"),
                            systemImage: "doc.circle.fill",
                            tint: .purple
                        ) {
                            HapticManager.medium()
                            viewModel.presentFilePicker()
                        }
                    }
                }

                GlassSectionCard(cornerRadius: 24, padding: 14) {
                    GlassRowButton(
                        title: String(localized: "From URL"),
                        subtitle: String(localized: "vcard_from_url_row_subtitle"),
                        systemImage: "link.circle.fill",
                        tint: .cyan
                    ) {
                        HapticManager.medium()
                        viewModel.presentURLInput()
                    }
                }

                if !viewModel.importedContacts.isEmpty {
                    ImportResultsSection(contacts: viewModel.importedContacts)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .systemCanvasScrollStyle()
        .disabled(viewModel.isImporting || viewModel.isLoading)
        .overlay {
            if viewModel.isImporting || viewModel.isLoading {
                ZStack {
                    Color.black.opacity(0.24)
                        .ignoresSafeArea()

                    VStack(spacing: 14) {
                        ProgressView()
                            .controlSize(.large)

                        Text(
                            viewModel.importPhase.isEmpty
                                ? String(localized: "Importing contacts...")
                                : viewModel.importPhase
                        )
                        .font(.headline)

                        if viewModel.importTotal > 0 {
                            Text("\(viewModel.importProgress) / \(viewModel.importTotal)")
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: 260)
                    .glassCard(cornerRadius: 24)
                }
            }
        }
        .navigationTitle("Import vCards")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(role: .destructive) {
                    viewModel.presentDeleteConfirmation()
                } label: {
                    Image(systemName: "trash")
                }
            }
        }
        .sheet(isPresented: $viewModel.isFilePickerPresented) {
            DocumentPicker { url in
                Task { await viewModel.importVCardFile(from: url) }
            }
        }
        .alert("Import Result", isPresented: $viewModel.showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage)
        }
        .confirmationDialog(
            "Confirm Deletion",
            isPresented: $viewModel.showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                Task { await viewModel.deleteEmptyNameContacts() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Delete Confirmation Message")
        }
        .alert(
            "Import from URL",
            isPresented: $viewModel.showURLInputAlert
        ) {
            TextField("Enter vCards URL", text: $viewModel.urlString)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Import") {
                Task { await viewModel.importFromEnteredURL() }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

private struct ImportResultsSection: View {
    let contacts: [CNContact]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitleHeader(String(localized: "Imported Contacts")) {
                Text("\(contacts.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.blue.opacity(0.12), in: Capsule())
            }

            GlassSectionCard(cornerRadius: 24, padding: 14) {
                LazyVStack(spacing: 8) {
                    ForEach(contacts, id: \.stableIdentifier) { contact in
                        ImportedVCardContactRow(contact: contact)
                    }
                }
            }
        }
    }
}

private struct ImportedVCardContactRow: View {
    let contact: CNContact
    @State private var isExpanded = false

    private var titleText: String {
        if !contact.safeOrganizationName.isEmpty {
            return contact.safeOrganizationName
        }
        let fullName = "\(contact.safeFamilyName)\(contact.safeGivenName)".trimmingCharacters(in: .whitespaces)
        return fullName.isEmpty ? String(localized: "Unknown Contact") : fullName
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.snappy(duration: 0.24)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    AvatarThumbnailView(
                        source: .contact(contact, fallbackText: titleText),
                        size: 40,
                        tint: .blue
                    )

                    Text(titleText)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .contentShape(.rect)
            }
            .buttonStyle(TactileRowButtonStyle())

            if isExpanded {
                VStack(alignment: .leading, spacing: 6) {
                    if contact.isKeyAvailable(CNContactPhoneNumbersKey) {
                        ForEach(contact.phoneNumbers, id: \.identifier) { phone in
                            Label(phone.value.stringValue, systemImage: "phone.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if contact.isKeyAvailable(CNContactUrlAddressesKey) {
                        ForEach(contact.urlAddresses, id: \.identifier) { url in
                            Label(url.value as String, systemImage: "link")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.leading, 52)
            }
        }
        .padding(12)
        .background(
            Color(.tertiarySystemGroupedBackground),
            in: ConcentricRectangle(corners: .concentric(minimum: 14), isUniform: true)
        )
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    let completion: (URL) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.vCard, UTType.data, UTType.text], asCopy: true)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        picker.shouldShowFileExtensions = true
        picker.modalPresentationStyle = .formSheet
        return picker
    }

    func updateUIViewController(_: UIDocumentPickerViewController, context _: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let completion: (URL) -> Void

        init(completion: @escaping (URL) -> Void) {
            self.completion = completion
        }

        func documentPicker(_: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            completion(url)
        }
    }
}
