import SwiftUI

struct EditCompanyPinyinView: View {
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
                            source: .contact(contact.contact, fallbackText: contact.company),
                            size: 48,
                            tint: .blue
                        )
                        Text(contact.company)
                            .font(.headline)
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    TextField(NSLocalizedString("Enter company pinyin here", comment: ""), text: $pinyin)
                        .focused($isFocused)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                } header: {
                    Text(NSLocalizedString("Edit Company Pinyin", comment: ""))
                } footer: {
                    Text(NSLocalizedString("Enter the company pinyin for better sorting and searching experience", comment: ""))
                }
            }
            .navigationTitle(NSLocalizedString("Edit Company Pinyin", comment: ""))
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
