import SwiftUI

struct PerformanceDiagnosticsView: View {
    @State private var monitor = PerformanceMonitor.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                summarySection
                eventsSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(String(localized: "perf_view_title"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var summarySection: some View {
        GlassSectionCard(cornerRadius: 24, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    SystemIconBadge(
                        systemImage: "gauge.with.dots.needle.67percent",
                        tint: .primary,
                        size: 36,
                        style: .monochrome
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "perf_summary_heading"))
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(String(localized: "perf_summary_subheading"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    GlassMetricBadge(
                        title: String(localized: "perf_metric_immediate"),
                        value: "\(monitor.immediateEventCount)",
                        systemImage: "bolt.fill",
                        tint: .blue
                    )
                    GlassMetricBadge(
                        title: String(localized: "perf_metric_reports"),
                        value: "\(monitor.metricReportCount)",
                        systemImage: "chart.bar.fill",
                        tint: .primary
                    )
                    GlassMetricBadge(
                        title: String(localized: "perf_metric_diagnostics"),
                        value: "\(monitor.diagnosticReportCount)",
                        systemImage: "stethoscope",
                        tint: .primary
                    )
                }

                Button {
                    HapticManager.light()
                    monitor.recordSnapshot()
                } label: {
                    Label(String(localized: "perf_record_snapshot_button"), systemImage: "camera.metering.matrix")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(StudioPalette.accentBlue)
            }
        }
    }

    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitleHeader(String(localized: "perf_recent_events_header"))

            GlassSectionCard(cornerRadius: 24, padding: 14) {
                if monitor.events.isEmpty {
                    ContentUnavailableView(
                        String(localized: "perf_empty_title"),
                        systemImage: "waveform.path.ecg",
                        description: Text(String(localized: "perf_empty_description"))
                    )
                    .padding(.vertical, 12)
                } else {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(monitor.events) { event in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(event.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)

                                    Spacer(minLength: 8)

                                    Text(event.timestamp, style: .time)
                                        .font(.caption2)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }

                                Text(event.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)

                                if let within = event.metadata["within_threshold"] {
                                    let isWithin = within == "true"
                                    Text(isWithin ? String(localized: "perf_threshold_within") : String(localized: "perf_threshold_exceeded"))
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(isWithin ? StudioPalette.accentSuccess : StudioPalette.accentCoralText)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(
                                            (isWithin ? StudioPalette.accentSuccess : StudioPalette.accentCoral).opacity(0.12),
                                            in: Capsule()
                                        )
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                StudioPalette.surfaceElevated,
                                in: ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true)
                            )
                        }
                    }
                }
            }
        }
    }
}
