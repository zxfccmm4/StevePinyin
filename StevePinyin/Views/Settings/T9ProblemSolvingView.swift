import SwiftUI

struct T9ProblemSolvingView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    introCard
                    screenshotSection
                    stepsSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .systemCanvasScrollStyle()
            .navigationTitle(NSLocalizedString("T9 Help", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("Done", comment: "")) {
                        dismiss()
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }
        }
    }

    private var introCard: some View {
        GlassSectionCard(cornerRadius: 24, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 14) {
                    SystemIconBadge(
                        systemImage: "keyboard",
                        tint: .primary,
                        size: 46,
                        style: .monochrome
                    )

                    VStack(alignment: .leading, spacing: 3) {
                        Text(NSLocalizedString("T9 Search Problem Solving", comment: ""))
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(NSLocalizedString("Problem Description", comment: ""))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(StudioPalette.accentCoralText)
                    }

                    Spacer(minLength: 0)
                }

                Text(NSLocalizedString("After enabling T9 search, contact names may appear as initials instead of full names on the contact info page.", comment: ""))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var screenshotSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(NSLocalizedString("T9 Help", comment: ""))

            GlassSectionCard(cornerRadius: 24, padding: 14) {
                Image("StevePinyinT9")
                    .resizable()
                    .scaledToFit()
                    .clipShape(ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true))
                    .overlay {
                        ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true)
                            .stroke(StudioPalette.surfaceBorder, lineWidth: 0.5)
                    }
            }
        }
    }

    private var stepsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(NSLocalizedString("Solution Steps", comment: ""))

            GlassSectionCard(cornerRadius: 24, padding: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(stepTexts.enumerated()), id: \.offset) { index, text in
                        T9StepRow(index: index + 1, text: text)

                        if index < stepTexts.count - 1 {
                            InsetRowDivider(leadingInset: 42)
                        }
                    }
                }
            }
        }
    }

    private var stepTexts: [String] {
        [
            NSLocalizedString("First, remove all pinyin in StevePinyin", comment: ""),
            NSLocalizedString("Go to Settings > Contacts > Short Name", comment: ""),
            NSLocalizedString("Turn off this option to show full contact names", comment: ""),
            NSLocalizedString("Return to StevePinyin, add pinyin and enable T9 search", comment: ""),
            NSLocalizedString("Now the names should display correctly", comment: ""),
        ]
    }
}

private struct T9StepRow: View {
    let index: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index)")
                .font(.footnote.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(StudioPalette.accentBlue)
                .frame(width: 28, height: 28)
                .background(StudioPalette.accentBlue.opacity(0.12), in: Circle())

            Text(text)
                .font(.body)
                .foregroundStyle(.primary)
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview {
    T9ProblemSolvingView()
}
