import SwiftUI

struct FeatureHeroMetric: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let symbol: String
    let tint: Color
}

struct FeatureHeroCard: View {
    let eyebrow: String?
    let title: String
    let subtitle: String
    let symbol: String
    let gradient: [Color]
    let metrics: [FeatureHeroMetric]

    private var primaryTint: Color {
        gradient.first ?? .blue
    }

    var body: some View {
        GlassSectionCard(cornerRadius: 26, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 14) {
                    SystemIconBadge(
                        systemImage: symbol,
                        tint: primaryTint,
                        size: 46,
                        cornerRadius: 14
                    )

                    VStack(alignment: .leading, spacing: 3) {
                        if let eyebrow, eyebrow.isEmpty == false {
                            Text(eyebrow)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(primaryTint)
                        }

                        Text(title)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)

                        Text(subtitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                if metrics.isEmpty == false {
                    HStack(spacing: 10) {
                        ForEach(metrics) { metric in
                            GlassMetricBadge(
                                title: metric.title,
                                value: metric.value,
                                systemImage: metric.symbol,
                                tint: metric.tint
                            )
                        }
                    }
                }
            }
        }
    }
}
