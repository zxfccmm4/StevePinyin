import SwiftUI

struct PrivacyPolicyView: View {
    var dismissAction: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    introCard
                    overviewSection
                    featuresSection
                    commitmentSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .systemCanvasScrollStyle()
            .navigationTitle(NSLocalizedString("Privacy Policy", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("Done", comment: "")) {
                        dismissAction()
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }
        }
    }

    private var introCard: some View {
        GlassSectionCard(cornerRadius: 24, padding: 18) {
            HStack(alignment: .center, spacing: 14) {
                SystemIconBadge(
                    systemImage: "lock.shield",
                    tint: .primary,
                    size: 46,
                    style: .monochrome
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(NSLocalizedString("Privacy Protection", comment: ""))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)

                    Text(NSLocalizedString("Your data security is our top priority", comment: ""))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
        }
    }

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(NSLocalizedString("Privacy Policy Overview", comment: ""))

            GlassSectionCard(cornerRadius: 24, padding: 18) {
                Text(NSLocalizedString("privacy_intro_text", comment: ""))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(NSLocalizedString("Privacy Protection Features", comment: ""))

            GlassSectionCard(cornerRadius: 24, padding: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    PrivacyFeatureRow(text: NSLocalizedString("privacy_feature_1", comment: ""), index: 1)
                    InsetRowDivider(leadingInset: 42)
                    PrivacyFeatureRow(text: NSLocalizedString("privacy_feature_2", comment: ""), index: 2)
                    InsetRowDivider(leadingInset: 42)
                    PrivacyFeatureRow(text: NSLocalizedString("privacy_feature_3", comment: ""), index: 3)
                }
            }
        }
    }

    private var commitmentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(NSLocalizedString("Data Protection Commitment", comment: ""))

            GlassSectionCard(cornerRadius: 24, padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    GlassInfoChip(
                        title: NSLocalizedString("100% Local Processing", comment: ""),
                        systemImage: "iphone",
                        tint: .green
                    )

                    Text(NSLocalizedString("privacy_protection_text", comment: ""))
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct PrivacyFeatureRow: View {
    let text: String
    let index: Int

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index)")
                .font(.footnote.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(StudioPalette.medallionInk)
                .frame(width: 28, height: 28)
                .background(StudioPalette.medallionFill, in: Circle())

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
    PrivacyPolicyView {}
}
