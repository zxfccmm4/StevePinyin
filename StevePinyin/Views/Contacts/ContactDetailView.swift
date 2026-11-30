import Contacts
import SwiftUI
import UIKit

struct ContactDetailView: View {
    @Binding var contact: ContactResult
    @Binding var processedContacts: [ContactResult]
    @State private var isEditing = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    private let updatePinyinUseCase = UpdateContactPinyinUseCase()

    private var isCompanyOnly: Bool {
        contact.name.isEmpty && !contact.company.isEmpty
    }

    private var activePinyin: String {
        isCompanyOnly ? contact.companyPinyin : contact.pinyin
    }

    private var primaryDisplayName: String {
        isCompanyOnly ? contact.company : contact.name
    }

    func updatePinyin(_ newPinyin: String) {
        isEditing = false
        let trimmedPinyin = newPinyin.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPinyin.isEmpty else { return }

        Task { @MainActor in
            do {
                let result = try await updatePinyinUseCase.execute(contact: contact, newPinyin: trimmedPinyin)
                contact.pinyin = result.pinyin
                contact.companyPinyin = result.companyPinyin

                if let index = processedContacts.firstIndex(where: { $0.id == contact.id }) {
                    processedContacts[index].pinyin = result.pinyin
                    processedContacts[index].companyPinyin = result.companyPinyin
                }

                alertMessage = NSLocalizedString("Successfully updated pinyin", comment: "")
                showAlert = true
            } catch {
                alertMessage = String(format: NSLocalizedString("Error updating pinyin: %@", comment: ""), error.localizedDescription)
                showAlert = true
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    AvatarThumbnailView(
                        source: .contact(contact.contact, fallbackText: primaryDisplayName),
                        size: 96,
                        tint: .blue
                    )

                    VStack(spacing: 4) {
                        Text(primaryDisplayName)
                            .font(.title2.weight(.bold))
                            .multilineTextAlignment(.center)

                        if !isCompanyOnly, !contact.company.isEmpty {
                            Text(contact.company)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

                GlassSectionCard(cornerRadius: 24, padding: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(
                                isCompanyOnly
                                    ? NSLocalizedString("Company Pinyin", comment: "")
                                    : NSLocalizedString("Pinyin", comment: "")
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                            Spacer()

                            Button {
                                HapticManager.light()
                                isEditing = true
                            } label: {
                                Label(NSLocalizedString("Edit", comment: ""), systemImage: "pencil")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.glass)
                            .buttonBorderShape(.capsule)
                        }

                        Text(activePinyin.isEmpty ? NSLocalizedString("No pinyin", comment: "") : activePinyin)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(activePinyin.isEmpty ? .secondary : .primary)
                            .textSelection(.enabled)

                        Text(NSLocalizedString("Used for contact sorting and searching", comment: ""))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                if !contact.name.isEmpty || !contact.company.isEmpty {
                    GlassSectionCard(cornerRadius: 24, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            if !contact.name.isEmpty {
                                detailFieldRow(
                                    label: String(localized: "name_label"),
                                    value: contact.name
                                )
                            }

                            if !contact.name.isEmpty, !contact.company.isEmpty {
                                Divider()
                            }

                            if !contact.company.isEmpty {
                                detailFieldRow(
                                    label: String(localized: "company_label"),
                                    value: contact.company
                                )
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(NSLocalizedString("Contact Details", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if !activePinyin.isEmpty {
                GlassEffectContainer {
                    Button {
                        UIPasteboard.general.string = activePinyin
                        HapticManager.success()
                    } label: {
                        Label(NSLocalizedString("Copy Pinyin", comment: ""), systemImage: "doc.on.doc")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)
            }
        }
        .sheet(isPresented: $isEditing) {
            if isCompanyOnly {
                EditCompanyPinyinView(contact: contact, pinyin: contact.companyPinyin, onSave: updatePinyin)
            } else {
                EditPersonPinyinSheet(contact: contact, pinyin: contact.pinyin, onSave: updatePinyin)
            }
        }
        .alert(NSLocalizedString("Result", comment: ""), isPresented: $showAlert) {
            Button(NSLocalizedString("OK", comment: ""), role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private func detailFieldRow(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct EditPersonPinyinSheet: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isFocused: Bool
    @State private var pinyin: String
    let contact: ContactResult
    let onSave: (String) -> Void

    init(contact: ContactResult, pinyin: String, onSave: @escaping (String) -> Void) {
        self.contact = contact
        _pinyin = State(initialValue: pinyin)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        AvatarThumbnailView(
                            source: .contact(contact.contact, fallbackText: contact.name),
                            size: 48,
                            tint: .blue
                        )
                        Text(contact.name)
                            .font(.headline)
                    }
                    .padding(.vertical, 2)
                }

                Section(NSLocalizedString("Edit Pinyin", comment: "")) {
                    TextField(NSLocalizedString("Enter pinyin here", comment: ""), text: $pinyin)
                        .focused($isFocused)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle(NSLocalizedString("Edit Pinyin", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("Cancel", comment: "")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("Save Changes", comment: "")) {
                        HapticManager.medium()
                        let updated = pinyin
                        dismiss()
                        onSave(updated)
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(pinyin.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { isFocused = true }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
