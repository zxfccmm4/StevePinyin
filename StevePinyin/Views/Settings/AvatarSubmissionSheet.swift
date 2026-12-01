import SwiftUI

struct AvatarSubmissionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var themeName = ""
    @State private var urlLink = ""
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var didSucceed = false

    private var canSubmit: Bool {
        themeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false &&
            urlLink.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        SystemIconBadge(
                            systemImage: "person.crop.circle.badge.plus",
                            tint: StudioPalette.accentBlue,
                            size: 52,
                            style: .tinted
                        )

                        Text("Submit Your Avatar Pack")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)

                        Text("Share your creative avatar designs with the community")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                Section("Avatar Pack Submission") {
                    TextField("Enter theme name", text: $themeName)
                    TextField("Enter URL link", text: $urlLink)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Submission Guidelines") {
                    Label {
                        Text("Original creative work only")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(StudioPalette.accentBlue)
                    }

                    Label {
                        Text("High-quality avatar designs")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(StudioPalette.accentBlue)
                    }

                    Label {
                        Text("Compatible with iOS contacts")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(StudioPalette.accentBlue)
                    }
                }
            }
            .scrollEdgeEffectStyle(.soft, for: .all)
            .navigationTitle("Avatar Pack Submission")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .safeAreaBar(edge: .bottom) {
                GlassEffectContainer {
                    Button(action: submit) {
                        Text("Submit")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                    .tint(StudioPalette.accentBlue)
                    .disabled(!canSubmit)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .alert("Submission Status", isPresented: $showAlert) {
                Button("OK") {
                    if didSucceed {
                        dismiss()
                    }
                }
            } message: {
                Text(alertMessage)
            }
        }
    }

    private func submit() {
        HapticManager.medium()

        let subject = "Avatar Pack Submission"
        let body = "Theme Name: \(themeName)\nURL Link: \(urlLink)\n\nSubmitted via StevePinyin App"

        if let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let url = URL(string: "mailto:stevepinyin@hotmail.com?subject=\(encodedSubject)&body=\(encodedBody)")
        {
            openURL(url) { success in
                didSucceed = success
                alertMessage = success
                    ? String(localized: "Email client opened successfully.")
                    : String(localized: "Unable to open email client.")
                showAlert = true
            }
        }
    }
}
