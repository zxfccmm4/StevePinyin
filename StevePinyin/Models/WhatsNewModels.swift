import Foundation
import SwiftUI

/// Platform scope for filtering release highlights.
enum WhatsNewPlatform: String, CaseIterable, Hashable, Sendable {
    case all
    case desktop
    case mobile

    static var current: WhatsNewPlatform {
        #if os(macOS)
        .desktop
        #else
        .mobile
        #endif
    }

    func matches(_ target: WhatsNewPlatform) -> Bool {
        self == .all || self == target
    }
}

/// Semantic accent color for each What's New feature icon.
enum WhatsNewFeatureAccent: String, CaseIterable, Hashable, Sendable {
    case blue
    case teal
    case indigo
    case orange
    case green

    var color: Color {
        switch self {
        case .blue: .blue
        case .teal: .teal
        case .indigo: .indigo
        case .orange: .orange
        case .green: .green
        }
    }
}

/// How the What's New sheet was presented.
enum WhatsNewPresentationMode: Equatable, Sendable {
    /// Shown automatically after installation or version upgrade (no top-right close button).
    case automatic
    /// Opened manually from About / Settings or app menu (shows top-right close button).
    case manual
}

/// A single curated highlight displayed in the What's New sheet.
struct WhatsNewFeature: Identifiable, Hashable, Sendable {
    let id: String
    let symbolName: String
    let accent: WhatsNewFeatureAccent
    let title: String
    let summary: String
    let platform: WhatsNewPlatform

    init(
        id: String,
        symbolName: String,
        accent: WhatsNewFeatureAccent,
        title: String,
        summary: String,
        platform: WhatsNewPlatform = .all
    ) {
        self.id = id
        self.symbolName = symbolName
        self.accent = accent
        self.title = title
        self.summary = summary
        self.platform = platform
    }
}

/// Versioned release metadata and feature highlights.
struct WhatsNewRelease: Identifiable, Hashable, Sendable {
    var id: String { version }

    let version: String
    let releaseNotesURL: URL
    let features: [WhatsNewFeature]

    func features(for platform: WhatsNewPlatform = .current) -> [WhatsNewFeature] {
        features.filter { $0.platform.matches(platform) }
    }
}

/// Ordered catalog of releases (newest first) with automatic fallback to the latest entry.
struct WhatsNewCatalog: Sendable {
    static let releasesBaseURL = URL(string: "https://github.com/zxfccmm4/StevePinyin/releases")!

    /// Release entries ordered from newest to oldest.
    let releases: [WhatsNewRelease]

    init(releases: [WhatsNewRelease]) {
        self.releases = releases
    }

    /// Resolves the release entry for `version`, falling back to the latest release when unmatched.
    func release(for version: String) -> WhatsNewRelease? {
        let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            if let exact = releases.first(where: { $0.version == trimmed }) {
                return exact
            }
            let normalizedTarget = Self.normalizeVersion(trimmed)
            if !normalizedTarget.isEmpty,
               let normalized = releases.first(where: { Self.normalizeVersion($0.version) == normalizedTarget }) {
                return normalized
            }
        }
        return releases.first
    }

    /// Resolves a release and its platform-filtered highlights for the target app version.
    func resolvedContent(
        for version: String,
        platform: WhatsNewPlatform = .current
    ) -> (release: WhatsNewRelease, displayVersion: String, features: [WhatsNewFeature])? {
        guard let matched = release(for: version) else {
            return nil
        }

        let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayVersion = trimmed.isEmpty ? matched.version : trimmed
        let filtered = matched.features(for: platform)
        let resolvedFeatures = filtered.isEmpty ? matched.features : filtered
        return (matched, displayVersion, resolvedFeatures)
    }

    private static func normalizeVersion(_ raw: String) -> [Int] {
        let core = raw.split(separator: "-", maxSplits: 1).first.map(String.init) ?? raw
        let parts = core.split(separator: ".").compactMap { Int($0) }
        guard !parts.isEmpty else { return [] }
        var normalized = parts
        while normalized.count > 1 && normalized.last == 0 {
            normalized.removeLast()
        }
        return normalized
    }

    /// Default curated catalog shipped with StevePinyin.
    static var `default`: WhatsNewCatalog {
        WhatsNewCatalog(releases: [
            WhatsNewRelease(
                version: "3.0.4",
                releaseNotesURL: releasesBaseURL,
                features: [
                    WhatsNewFeature(
                        id: "v3.0.4-offline-yellow-pages",
                        symbolName: "person.text.rectangle.fill",
                        accent: .orange,
                        title: String(localized: "whats_new_v3_latest_yellow_pages_title"),
                        summary: String(localized: "whats_new_v3_latest_yellow_pages_summary"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "v3.0.4-resilient-avatar-import",
                        symbolName: "person.crop.circle.badge.checkmark",
                        accent: .indigo,
                        title: String(localized: "whats_new_v3_latest_avatar_title"),
                        summary: String(localized: "whats_new_v3_latest_avatar_summary"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "v3.0.4-liquid-glass-interactions",
                        symbolName: "sparkles",
                        accent: .blue,
                        title: String(localized: "whats_new_v3_latest_glass_title"),
                        summary: String(localized: "whats_new_v3_latest_glass_summary"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "v3.0.4-pinyin-t9-duplicates",
                        symbolName: "character.book.closed.fill",
                        accent: .teal,
                        title: String(localized: "whats_new_v3_latest_pinyin_title"),
                        summary: String(localized: "whats_new_v3_latest_pinyin_summary"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "v3.0.4-localization-privacy",
                        symbolName: "lock.shield.fill",
                        accent: .green,
                        title: String(localized: "whats_new_v3_latest_localization_title"),
                        summary: String(localized: "whats_new_v3_latest_localization_summary"),
                        platform: .all
                    )
                ]
            ),
            WhatsNewRelease(
                version: "3.0",
                releaseNotesURL: releasesBaseURL,
                features: [
                    WhatsNewFeature(
                        id: "v3.0-pinyin-annotation",
                        symbolName: "character.book.closed.fill",
                        accent: .blue,
                        title: String(localized: "whats_new_v3_pinyin_title"),
                        summary: String(localized: "whats_new_v3_pinyin_summary"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "v3.0-t9-dialer-index",
                        symbolName: "circle.grid.3x3.circle.fill",
                        accent: .teal,
                        title: String(localized: "whats_new_v3_t9_title"),
                        summary: String(localized: "whats_new_v3_t9_summary"),
                        platform: .mobile
                    ),
                    WhatsNewFeature(
                        id: "v3.0-smart-avatar-import",
                        symbolName: "person.crop.circle.badge.checkmark",
                        accent: .indigo,
                        title: String(localized: "whats_new_v3_avatar_title"),
                        summary: String(localized: "whats_new_v3_avatar_summary"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "v3.0-duplicates-yellow-pages",
                        symbolName: "person.2.badge.gearshape.fill",
                        accent: .orange,
                        title: String(localized: "whats_new_v3_duplicates_title"),
                        summary: String(localized: "whats_new_v3_duplicates_summary"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "v3.0-local-privacy-shortcuts",
                        symbolName: "lock.shield.fill",
                        accent: .green,
                        title: String(localized: "whats_new_v3_privacy_title"),
                        summary: String(localized: "whats_new_v3_privacy_summary"),
                        platform: .all
                    )
                ]
            )
        ])
    }
}
