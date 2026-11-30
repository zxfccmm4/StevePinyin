import SwiftUI

struct ContactsProcessingView: View {
    let processedCount: Int
    let totalCount: Int

    private var fraction: Double {
        guard totalCount > 0 else { return 0 }
        return min(max(Double(processedCount) / Double(totalCount), 0), 1)
    }

    var body: some View {
        GlassSectionCard(cornerRadius: 26, padding: 28) {
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .stroke(Color(.quaternarySystemFill), lineWidth: 12)
                        .frame(width: 132, height: 132)

                    Circle()
                        .trim(from: 0, to: CGFloat(fraction))
                        .stroke(
                            Color.accentColor.gradient,
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .frame(width: 132, height: 132)
                        .rotationEffect(.degrees(-90))
                        .animation(.snappy(duration: 0.3), value: fraction)

                    VStack(spacing: 2) {
                        Text("\(Int((fraction * 100).rounded()))%")
                            .font(.title.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(.primary)

                        Text("\(processedCount)/\(totalCount)")
                            .font(.caption.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(spacing: 6) {
                    Text(NSLocalizedString("Processing Contacts", comment: ""))
                        .font(.headline)

                    Text(NSLocalizedString("Please wait while we add pinyin to your contacts", comment: ""))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct ContactsPinyinFormatSelectionSheet: View {
    let handleSelection: (PinyinFormat) -> Void
    @State private var selectedOptionID: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(ContactsPinyinSectionStrings.selectPinyinFormatSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)

                GlassSectionCard(cornerRadius: 26, padding: 14) {
                    VStack(spacing: 4) {
                        ContactsFormatOptionButton(
                            id: "withTone",
                            title: ContactsPinyinSectionStrings.withToneMarks,
                            description: ContactsPinyinSectionStrings.withToneMarksDescription,
                            example: "Qiáo Bāng Zhǔ",
                            icon: "music.note",
                            gradient: [.orange, .pink],
                            isLoading: selectedOptionID == "withTone"
                        ) {
                            selectOption(id: "withTone") { handleSelection(.withTone) }
                        }

                        InsetRowDivider()

                        ContactsFormatOptionButton(
                            id: "plainLetter",
                            title: ContactsPinyinSectionStrings.plainLetters,
                            description: ContactsPinyinSectionStrings.plainLettersDescription,
                            example: "Qiao Bang Zhu",
                            icon: "textformat",
                            gradient: [.blue, .cyan],
                            isLoading: selectedOptionID == "plainLetter"
                        ) {
                            selectOption(id: "plainLetter") { handleSelection(.plainLetter) }
                        }

                        InsetRowDivider()

                        ContactsFormatOptionButton(
                            id: "firstLetter",
                            title: ContactsPinyinSectionStrings.firstLetters,
                            description: ContactsPinyinSectionStrings.firstLettersDescription,
                            example: "Q B Z",
                            icon: "text.quote",
                            gradient: [.purple, .indigo],
                            isLoading: selectedOptionID == "firstLetter"
                        ) {
                            selectOption(id: "firstLetter") { handleSelection(.firstLetter) }
                        }

                        InsetRowDivider()

                        ContactsFormatOptionButton(
                            id: "plainNoSpace",
                            title: ContactsPinyinSectionStrings.plainLettersNoSpace,
                            description: ContactsPinyinSectionStrings.plainLettersNoSpaceDescription,
                            example: "QiaoBangZhu",
                            icon: "character",
                            gradient: [.green, .mint],
                            isLoading: selectedOptionID == "plainNoSpace"
                        ) {
                            selectOption(id: "plainNoSpace") { handleSelection(.plainNoSpace) }
                        }

                        InsetRowDivider()

                        ContactsFormatOptionButton(
                            id: "firstNoSpace",
                            title: ContactsPinyinSectionStrings.firstLettersNoSpace,
                            description: ContactsPinyinSectionStrings.firstLettersNoSpaceDescription,
                            example: "QBZ",
                            icon: "textformat.size.smaller",
                            gradient: [.pink, .red],
                            isLoading: selectedOptionID == "firstNoSpace"
                        ) {
                            selectOption(id: "firstNoSpace") { handleSelection(.firstNoSpace) }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(ContactsPinyinSectionStrings.selectPinyinFormat)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func selectOption(id: String, action: @escaping () -> Void) {
        guard selectedOptionID == nil else { return }
        selectedOptionID = id
        HapticManager.medium()

        Task {
            try? await Task.sleep(for: .milliseconds(220))
            await MainActor.run {
                action()
            }

            try? await Task.sleep(for: .milliseconds(250))
            await MainActor.run {
                if selectedOptionID == id {
                    selectedOptionID = nil
                }
            }
        }
    }
}

struct ContactsT9FormatSelectionSheet: View {
    let handleT9Selection: (PinyinFormat) -> Void
    @State private var selectedOptionID: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(ContactsPinyinSectionStrings.selectT9SearchFormatSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)

                GlassSectionCard(cornerRadius: 26, padding: 14) {
                    VStack(spacing: 4) {
                        ContactsFormatOptionButton(
                            id: "plainNoSpace",
                            title: ContactsPinyinSectionStrings.plainLettersNoSpace,
                            description: ContactsPinyinSectionStrings.fullPinyinForT9Search,
                            example: "74262264948 · QiaoBangZhu",
                            icon: "textformat.abc",
                            gradient: [.green, .mint],
                            isLoading: selectedOptionID == "plainNoSpace"
                        ) {
                            selectOption(id: "plainNoSpace") { handleT9Selection(.plainNoSpace) }
                        }

                        InsetRowDivider()

                        ContactsFormatOptionButton(
                            id: "firstNoSpace",
                            title: ContactsPinyinSectionStrings.firstLettersNoSpace,
                            description: ContactsPinyinSectionStrings.initialLettersForT9Search,
                            example: "729 · QBZ",
                            icon: "textformat.size.smaller",
                            gradient: [.teal, .blue],
                            isLoading: selectedOptionID == "firstNoSpace"
                        ) {
                            selectOption(id: "firstNoSpace") { handleT9Selection(.firstNoSpace) }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(ContactsPinyinSectionStrings.selectT9SearchFormat)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func selectOption(id: String, action: @escaping () -> Void) {
        guard selectedOptionID == nil else { return }
        selectedOptionID = id
        HapticManager.medium()

        Task {
            try? await Task.sleep(for: .milliseconds(220))
            await MainActor.run {
                action()
            }

            try? await Task.sleep(for: .milliseconds(250))
            await MainActor.run {
                if selectedOptionID == id {
                    selectedOptionID = nil
                }
            }
        }
    }
}

private enum ContactsPinyinSectionStrings {
    static let selectPinyinFormat = String(localized: "Select Pinyin Format")
    static let selectPinyinFormatSubtitle = String(
        localized: "Choose how Chinese names should be transformed across your contacts."
    )
    static let withToneMarks = String(localized: "With Tone Marks")
    static let withToneMarksDescription = String(localized: "Preserves original tone marks")
    static let plainLetters = String(localized: "Plain Letters")
    static let plainLettersDescription = String(localized: "Simple pinyin with spaces")
    static let firstLetters = String(localized: "First Letters")
    static let firstLettersDescription = String(localized: "Initial letters with spaces")
    static let plainLettersNoSpace = String(localized: "Plain Letters (No Space)")
    static let plainLettersNoSpaceDescription = String(localized: "Continuous pinyin")
    static let firstLettersNoSpace = String(localized: "First Letters (No Space)")
    static let firstLettersNoSpaceDescription = String(localized: "Continuous initials")
    static let selectT9SearchFormat = String(localized: "Select T9 Search Format")
    static let selectT9SearchFormatSubtitle = String(
        localized: "Pick the indexing style that should power number-keyboard searching."
    )
    static let fullPinyinForT9Search = String(localized: "Full pinyin without spaces for T9 search")
    static let initialLettersForT9Search = String(localized: "Initial letters only for T9 search")
}

struct ContactsFormatOptionButton: View {
    let id: String
    let title: String
    let description: String
    let example: String
    let icon: String
    let gradient: [Color]
    let isLoading: Bool
    let action: () -> Void

    private var accent: Color {
        gradient.first ?? .blue
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                SystemIconBadge(
                    systemImage: icon,
                    tint: accent,
                    size: 34,
                    cornerRadius: 9
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)

                    Text(description)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(example)
                        .font(.caption.monospaced().weight(.medium))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accent.opacity(0.12), in: Capsule())
                        .padding(.top, 2)
                }

                Spacer(minLength: 8)

                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(accent)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 8)
            .contentShape(.rect)
        }
        .buttonStyle(TactileRowButtonStyle())
        .disabled(isLoading)
    }
}

#Preview {
    ContactsProcessingView(processedCount: 42, totalCount: 100)
        .padding()
        .background(Color(.systemGroupedBackground))
}
