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
            .navigationTitle("Privacy Policy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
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
                    Text("Privacy Protection")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)

                    Text("Your data security is our top priority")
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
            SectionTitleHeader(String(localized: "Privacy Policy Overview"))

            GlassSectionCard(cornerRadius: 24, padding: 18) {
                Text("privacy_intro_text")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "Privacy Protection Features"))

            GlassSectionCard(cornerRadius: 24, padding: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    PrivacyFeatureRow(text: String(localized: "privacy_feature_1"), index: 1)
                    InsetRowDivider(leadingInset: 42)
                    PrivacyFeatureRow(text: String(localized: "privacy_feature_2"), index: 2)
                    InsetRowDivider(leadingInset: 42)
                    PrivacyFeatureRow(text: String(localized: "privacy_feature_3"), index: 3)
                }
            }
        }
    }

    private var commitmentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "Data Protection Commitment"))

            GlassSectionCard(cornerRadius: 24, padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    GlassInfoChip(
                        title: String(localized: "100% Local Processing"),
                        systemImage: "iphone",
                        tint: .green
                    )

                    Text("privacy_protection_text")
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
