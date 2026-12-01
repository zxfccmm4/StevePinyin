//
//  PerformanceMonitor.swift
//  StevePinyin
//
//  MetricKit 性能监控服务
//

import Foundation
import MetricKit
import Observation
import os

// MARK: - 性能事件
struct PerformanceEvent: Identifiable, Sendable {
    let id = UUID()
    let title: String
    let detail: String
    let timestamp: Date
    let metadata: [String: String]

    init(title: String, detail: String, metadata: [String: String] = [:]) {
        self.title = title
        self.detail = detail
        self.timestamp = Date()
        self.metadata = metadata
    }
}

struct PerformanceThreshold {
    let durationLimit: TimeInterval
    let unitCount: Int
    let unitLabel: String

    func limit(for count: Int) -> TimeInterval {
        guard unitCount > 0 else { return durationLimit }
        return durationLimit * max(Double(count), 1) / Double(unitCount)
    }
}

// MARK: - 性能监控服务
@Observable
@MainActor
final class PerformanceMonitor {
    static let shared = PerformanceMonitor()
    nonisolated private static let syncLogger = Logger(subsystem: "com.stevezhou.StevePinyin", category: "Performance")
    nonisolated private static let syncSignpostLog = MXMetricManager.makeLogHandle(category: "Signpost")

    private let logger = Logger(subsystem: "com.stevezhou.StevePinyin", category: "Performance")
    private let signpostLog = MXMetricManager.makeLogHandle(category: "Signpost")
    private let metricManager = MetricManager()

    private var metricTask: Task<Void, Never>?
    private var diagnosticTask: Task<Void, Never>?

    var events: [PerformanceEvent] = []
    var metricReportCount = 0
    var diagnosticReportCount = 0
    var immediateEventCount = 0

    private init() {}

    // MARK: - 启动监控
    func startMonitoring() {
        guard metricTask == nil, diagnosticTask == nil else { return }

        record(title: "PerformanceMonitor", detail: String(localized: "perf_monitor_subscribed"))

        metricTask = Task { [weak self] in
            guard let self else { return }

            for await report in metricManager.metricReports {
                await MainActor.run {
                    self.metricReportCount += 1
                    self.record(
                        title: String(localized: "perf_metric_report_title"),
                        detail: String(format: String(localized: "perf_metric_report_received"), String(describing: type(of: report))),
                        metadata: ["report_count": "\(self.metricReportCount)"]
                    )
                }
            }
        }

        diagnosticTask = Task { [weak self] in
            guard let self else { return }

            for await report in metricManager.diagnosticReports {
                await MainActor.run {
                    self.diagnosticReportCount += 1
                    self.record(
                        title: String(localized: "perf_diagnostic_report_title"),
                        detail: String(format: String(localized: "perf_diagnostic_report_received"), String(describing: type(of: report))),
                        metadata: ["report_count": "\(self.diagnosticReportCount)"]
                    )
                }
            }
        }
    }

    // MARK: - 停止监控
    func stopMonitoring() {
        metricTask?.cancel()
        diagnosticTask?.cancel()
        metricTask = nil
        diagnosticTask = nil
    }

    // MARK: - 关键路径追踪
    func trackBatchImport<T>(
        contactCount: Int,
        operation: () async throws -> T
    ) async rethrows -> T {
        try await trackOperation(
            signpostName: "BatchAvatarImport",
            successTitle: String(localized: "perf_batch_import_success"),
            failureTitle: String(localized: "perf_batch_import_failure"),
            detail: String(format: String(localized: "perf_contacts_count_detail"), contactCount),
            count: contactCount,
            threshold: PerformanceThreshold(durationLimit: 30, unitCount: 100, unitLabel: String(localized: "perf_unit_100_contacts")),
            metadata: ["contact_count": "\(contactCount)"],
            operation: operation
        )
    }

    nonisolated static func trackAvatarMatching<T>(
        contactCount: Int,
        mode: AvatarImportMode,
        operation: () throws -> T
    ) rethrows -> T {
        try Self.trackSynchronousOperation(
            signpostName: "AvatarMatching",
            successTitle: String(localized: "perf_avatar_matching_success"),
            failureTitle: String(localized: "perf_avatar_matching_failure"),
            detail: String(format: String(localized: "perf_avatar_matching_detail"), mode.title, contactCount),
            count: contactCount,
            threshold: PerformanceThreshold(durationLimit: 5, unitCount: 100, unitLabel: String(localized: "perf_unit_100_contacts")),
            metadata: [
                "contact_count": "\(contactCount)",
                "mode": mode.rawValue,
            ],
            operation: operation
        )
    }

    func trackAvatarMatching<T>(
        contactCount: Int,
        mode: AvatarImportMode,
        operation: () async throws -> T
    ) async rethrows -> T {
        try await trackOperation(
            signpostName: "AvatarMatching",
            successTitle: String(localized: "perf_avatar_matching_success"),
            failureTitle: String(localized: "perf_avatar_matching_failure"),
            detail: String(format: String(localized: "perf_avatar_matching_detail"), mode.title, contactCount),
            count: contactCount,
            threshold: PerformanceThreshold(durationLimit: 5, unitCount: 100, unitLabel: String(localized: "perf_unit_100_contacts")),
            metadata: [
                "contact_count": "\(contactCount)",
                "mode": mode.rawValue,
            ],
            operation: operation
        )
    }

    nonisolated static func trackSynchronousOperation<T>(
        signpostName: StaticString,
        successTitle: String,
        failureTitle: String,
        detail: String,
        count: Int,
        threshold: PerformanceThreshold?,
        metadata: [String: String] = [:],
        operation: () throws -> T
    ) rethrows -> T {
        let signpostID = OSSignpostID(log: syncSignpostLog)
        let start = Date()

        mxSignpost(.begin, log: syncSignpostLog, name: signpostName, signpostID: signpostID)

        do {
            let value = try operation()
            let duration = Date().timeIntervalSince(start)

            mxSignpost(.end, log: syncSignpostLog, name: signpostName, signpostID: signpostID)
            recordSynchronousEvent(
                title: successTitle,
                detail: measuredDetail(base: detail, duration: duration, count: count, threshold: threshold),
                metadata: measuredMetadata(metadata, duration: duration, threshold: threshold?.limit(for: count))
            )

            return value
        } catch {
            let duration = Date().timeIntervalSince(start)

            mxSignpost(.end, log: syncSignpostLog, name: signpostName, signpostID: signpostID)
            var failureMetadata = measuredMetadata(metadata, duration: duration, threshold: threshold?.limit(for: count))
            failureMetadata["error"] = error.localizedDescription
            recordSynchronousEvent(
                title: failureTitle,
                detail: String(format: String(localized: "perf_failure_detail"), detail, error.localizedDescription),
                metadata: failureMetadata
            )

            throw error
        }
    }

    func trackDuplicateDetection<T>(
        typeCount: Int,
        operation: () async throws -> T
    ) async rethrows -> T {
        try await trackOperation(
            signpostName: "DuplicateDetection",
            successTitle: String(localized: "perf_duplicate_detection_success"),
            failureTitle: String(localized: "perf_duplicate_detection_failure"),
            detail: String(format: String(localized: "perf_duplicate_rules_detail"), typeCount),
            count: max(typeCount, 1),
            threshold: PerformanceThreshold(durationLimit: 3, unitCount: 1, unitLabel: String(localized: "perf_unit_detection_run")),
            metadata: ["type_count": "\(typeCount)"],
            operation: operation
        )
    }

    func trackAvatarPackageLoading<T>(
        source: String,
        operation: () async throws -> T
    ) async rethrows -> T {
        try await trackOperation(
            signpostName: "AvatarPackageLoading",
            successTitle: String(localized: "perf_package_loading_success"),
            failureTitle: String(localized: "perf_package_loading_failure"),
            detail: source,
            count: 1,
            threshold: PerformanceThreshold(durationLimit: 1, unitCount: 1, unitLabel: String(localized: "perf_unit_package_load")),
            metadata: ["source": source],
            operation: operation
        )
    }

    func trackPinyinMaintenance<T>(
        actionName: String,
        format: String? = nil,
        operation: () async throws -> T
    ) async rethrows -> T {
        var metadata = ["action": actionName]
        if let format {
            metadata["format"] = format
        }
        return try await trackOperation(
            signpostName: "ContactsPinyinMaintenance",
            successTitle: String(format: String(localized: "perf_action_success"), actionName),
            failureTitle: String(format: String(localized: "perf_action_failure"), actionName),
            detail: format.map { String(format: String(localized: "perf_format_detail"), $0) } ?? actionName,
            count: 1,
            threshold: PerformanceThreshold(durationLimit: 10, unitCount: 1, unitLabel: String(localized: "perf_unit_maintenance_run")),
            metadata: metadata,
            operation: operation
        )
    }

    func trackVCardImport<T>(
        source: String,
        operation: () async throws -> T
    ) async rethrows -> T {
        try await trackOperation(
            signpostName: "VCardImport",
            successTitle: String(localized: "perf_vcard_import_success"),
            failureTitle: String(localized: "perf_vcard_import_failure"),
            detail: source,
            count: 1,
            threshold: PerformanceThreshold(durationLimit: 8, unitCount: 1, unitLabel: String(localized: "perf_unit_vcard_import")),
            metadata: ["source": source],
            operation: operation
        )
    }

    func trackOperation<T>(
        signpostName: StaticString,
        successTitle: String,
        failureTitle: String,
        detail: String,
        count: Int,
        threshold: PerformanceThreshold?,
        metadata: [String: String] = [:],
        operation: () async throws -> T
    ) async rethrows -> T {
        let signpostID = OSSignpostID(log: signpostLog)
        let start = Date()

        mxSignpost(.begin, log: signpostLog, name: signpostName, signpostID: signpostID)

        do {
            let value = try await operation()
            let duration = Date().timeIntervalSince(start)

            mxSignpost(.end, log: signpostLog, name: signpostName, signpostID: signpostID)
            record(
                title: successTitle,
                detail: measuredDetail(base: detail, duration: duration, count: count, threshold: threshold),
                metadata: measuredMetadata(metadata, duration: duration, threshold: threshold?.limit(for: count))
            )

            return value
        } catch {
            let duration = Date().timeIntervalSince(start)

            mxSignpost(.end, log: signpostLog, name: signpostName, signpostID: signpostID)
            var failureMetadata = measuredMetadata(metadata, duration: duration, threshold: threshold?.limit(for: count))
            failureMetadata["error"] = error.localizedDescription
            record(
                title: failureTitle,
                detail: String(format: String(localized: "perf_failure_detail"), detail, error.localizedDescription),
                metadata: failureMetadata
            )

            throw error
        }
    }

    // MARK: - 记录事件
    func record(title: String, detail: String, metadata: [String: String] = [:]) {
        logger.info("\(title, privacy: .public): \(detail, privacy: .public)")

        let event = PerformanceEvent(title: title, detail: detail, metadata: metadata)
        events.insert(event, at: 0)

        if events.count > 200 {
            events = Array(events.prefix(200))
        }

        immediateEventCount += 1
    }

    // MARK: - 记录快照
    func recordSnapshot() {
        record(
            title: String(localized: "perf_snapshot_title"),
            detail: String(
                format: String(localized: "perf_snapshot_detail"),
                events.count,
                metricReportCount,
                diagnosticReportCount
            ),
            metadata: [
                "event_count": "\(events.count)",
                "metric_report_count": "\(metricReportCount)",
                "diagnostic_report_count": "\(diagnosticReportCount)",
            ]
        )
    }

    #if DEBUG
    func resetForTesting() {
        stopMonitoring()
        events.removeAll()
        metricReportCount = 0
        diagnosticReportCount = 0
        immediateEventCount = 0
    }
    #endif

    private func measuredDetail(
        base: String,
        duration: TimeInterval,
        count: Int,
        threshold: PerformanceThreshold?
    ) -> String {
        Self.measuredDetail(base: base, duration: duration, count: count, threshold: threshold)
    }

    private func measuredMetadata(
        _ metadata: [String: String],
        duration: TimeInterval,
        threshold: TimeInterval?
    ) -> [String: String] {
        Self.measuredMetadata(metadata, duration: duration, threshold: threshold)
    }

    nonisolated private static func recordSynchronousEvent(
        title: String,
        detail: String,
        metadata: [String: String]
    ) {
        syncLogger.info("\(title, privacy: .public): \(detail, privacy: .public)")

        if Thread.isMainThread {
            MainActor.assumeIsolated {
                PerformanceMonitor.shared.record(
                    title: title,
                    detail: detail,
                    metadata: metadata
                )
            }
        } else {
            Task { @MainActor in
                PerformanceMonitor.shared.record(
                    title: title,
                    detail: detail,
                    metadata: metadata
                )
            }
        }
    }

    nonisolated private static func measuredDetail(
        base: String,
        duration: TimeInterval,
        count: Int,
        threshold: PerformanceThreshold?
    ) -> String {
        let formattedDur = formattedDuration(duration)
        guard let threshold else {
            return String(format: String(localized: "perf_measured_duration_only"), base, formattedDur)
        }

        let limit = threshold.limit(for: count)
        let status = duration <= limit
            ? String(localized: "perf_status_within_threshold")
            : String(localized: "perf_status_exceeded_threshold")
        return String(
            format: String(localized: "perf_measured_with_threshold"),
            base,
            formattedDur,
            formattedDuration(limit),
            threshold.unitLabel,
            status
        )
    }

    nonisolated private static func measuredMetadata(
        _ metadata: [String: String],
        duration: TimeInterval,
        threshold: TimeInterval?
    ) -> [String: String] {
        var result = metadata
        result["duration_ms"] = "\(Int((duration * 1000).rounded()))"

        if let threshold {
            result["threshold_ms"] = "\(Int((threshold * 1000).rounded()))"
            result["within_threshold"] = duration <= threshold ? "true" : "false"
        }

        return result
    }

    private func formattedDuration(_ duration: TimeInterval) -> String {
        Self.formattedDuration(duration)
    }

    nonisolated private static func formattedDuration(_ duration: TimeInterval) -> String {
        if duration < 1 {
            return "\(Int((duration * 1000).rounded()))ms"
        }

        return String(format: "%.2fs", duration)
    }
}
