import Foundation
import Observation

/// Device-local persistence and debug-switch evaluator for the What's New sheet.
///
/// Always persists to local `UserDefaults` (never synced across devices via iCloud) so
/// every device displays the release highlights once after upgrading.
struct WhatsNewStore {
    static let defaultLastSeenVersionKey = "lastVersionPrompt"
    static let forcePreviewEnvironmentKey = "STEVEPINYIN_FORCE_WHATS_NEW"
    static let versionOverrideEnvironmentKey = "STEVEPINYIN_WHATS_NEW_VERSION"
    static let forcePreviewLaunchArguments: Set<String> = ["--force-whats-new", "-forceWhatsNew"]

    private let defaults: UserDefaults
    private let lastSeenVersionKey: String
    private let environment: [String: String]
    private let arguments: [String]
    private let bundleVersionProvider: () -> String

    init(
        defaults: UserDefaults = .standard,
        lastSeenVersionKey: String = WhatsNewStore.defaultLastSeenVersionKey,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        arguments: [String] = ProcessInfo.processInfo.arguments,
        bundleVersionProvider: @escaping () -> String = {
            Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        }
    ) {
        self.defaults = defaults
        self.lastSeenVersionKey = lastSeenVersionKey
        self.environment = environment
        self.arguments = arguments
        self.bundleVersionProvider = bundleVersionProvider
    }

    /// Effective app version used for matching and read tracking (supports debug override).
    var currentVersion: String {
        if let override = environment[Self.versionOverrideEnvironmentKey]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty {
            return override
        }
        return bundleVersionProvider().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Last version marked as seen on this device.
    var lastSeenVersion: String? {
        defaults.string(forKey: lastSeenVersionKey)
    }

    /// Development preview flag via `STEVEPINYIN_FORCE_WHATS_NEW=1` or `--force-whats-new`.
    var isForcePreviewEnabled: Bool {
        if let rawValue = environment[Self.forcePreviewEnvironmentKey]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(),
           ["1", "true", "yes", "on"].contains(rawValue) {
            return true
        }
        return arguments.contains { Self.forcePreviewLaunchArguments.contains($0) }
    }

    /// Returns `true` when What's New should auto-present for `version` (defaulting to current version).
    func shouldAutoPresent(for version: String? = nil) -> Bool {
        if isForcePreviewEnabled {
            return true
        }
        let targetVersion = (version ?? currentVersion).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetVersion.isEmpty else { return false }
        return lastSeenVersion != targetVersion
    }

    /// Marks `version` (defaulting to current version) as seen on this device.
    func markAsRead(version: String? = nil) {
        let targetVersion = (version ?? currentVersion).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetVersion.isEmpty else { return }
        defaults.set(targetVersion, forKey: lastSeenVersionKey)
    }

    /// Clears the device-local seen state (useful for testing or local debugging).
    func resetReadState() {
        defaults.removeObject(forKey: lastSeenVersionKey)
    }
}

/// Coordinates automatic & manual presentation of the What's New sheet across the app.
@Observable
@MainActor
final class WhatsNewCoordinator {
    static let shared = WhatsNewCoordinator()

    /// Recommended 0.35–0.5s buffer after onboarding/agreement or modal dismissal to prevent sheet overlap.
    nonisolated static let defaultPostTransitionDelay: Duration = .milliseconds(400)

    var isPresented: Bool = false
    private(set) var presentationMode: WhatsNewPresentationMode = .automatic
    private(set) var activeRelease: WhatsNewRelease
    private(set) var activeDisplayVersion: String
    private(set) var activeFeatures: [WhatsNewFeature]

    private let store: WhatsNewStore
    private let catalog: WhatsNewCatalog
    private let platform: WhatsNewPlatform
    private let postTransitionDelay: Duration
    private var suppressMarkReadOnNextDismiss = false
    private var hasCompletedAutomaticTriggerInSession = false

    init(
        store: WhatsNewStore = WhatsNewStore(),
        catalog: WhatsNewCatalog = .default,
        platform: WhatsNewPlatform = .current,
        postTransitionDelay: Duration = WhatsNewCoordinator.defaultPostTransitionDelay
    ) {
        self.store = store
        self.catalog = catalog
        self.platform = platform
        self.postTransitionDelay = postTransitionDelay

        let resolved = catalog.resolvedContent(for: store.currentVersion, platform: platform)
        let initialRelease = resolved?.release ?? WhatsNewRelease(
            version: store.currentVersion.isEmpty ? "3.0" : store.currentVersion,
            releaseNotesURL: WhatsNewCatalog.releasesBaseURL,
            features: []
        )
        self.activeRelease = initialRelease
        self.activeDisplayVersion = resolved?.displayVersion ?? initialRelease.version
        self.activeFeatures = resolved?.features ?? []
    }

    /// Evaluates whether What's New should auto-present.
    ///
    /// Pass `isOnboardingCompleted: false` or `isBlockedByModal: true` while a user agreement,
    /// onboarding flow, or higher-priority modal is on screen. Once completed, call again with
    /// `afterTransition: true` so presentation waits `postTransitionDelay` (400 ms) before appearing.
    func evaluateAutomaticPresentation(
        isOnboardingCompleted: Bool = true,
        isBlockedByModal: Bool = false,
        afterTransition: Bool = false
    ) async {
        guard isOnboardingCompleted, !isBlockedByModal else { return }
        guard !isPresented else { return }
        guard !hasCompletedAutomaticTriggerInSession else { return }
        guard store.shouldAutoPresent() else { return }

        if afterTransition {
            try? await Task.sleep(for: postTransitionDelay)
            guard !Task.isCancelled else { return }
            guard !isPresented else { return }
            guard store.shouldAutoPresent() else { return }
        }

        refreshResolvedContent()
        guard !activeFeatures.isEmpty else { return }

        hasCompletedAutomaticTriggerInSession = true
        presentationMode = .automatic
        isPresented = true
    }

    /// Opens the What's New sheet manually (from About / Settings or app menu), showing the close button.
    func presentManually() {
        refreshResolvedContent()
        guard !activeFeatures.isEmpty else { return }
        suppressMarkReadOnNextDismiss = false
        presentationMode = .manual
        isPresented = true
    }

    /// Dismisses the sheet via user action ("Continue" or "Close") and marks the version as read.
    func dismissByUser() {
        suppressMarkReadOnNextDismiss = false
        markCurrentVersionAsRead()
        isPresented = false
    }

    /// Programmatically hides the sheet (e.g. when a higher-priority App Intent takes over)
    /// without marking the version as read, allowing re-presentation once the modal finishes.
    func suspendForHigherPriorityFlow() {
        guard isPresented else { return }
        suppressMarkReadOnNextDismiss = true
        hasCompletedAutomaticTriggerInSession = false
        isPresented = false
    }

    /// Invoked from `.sheet(onDismiss:)` so interactive swipe-to-dismiss also records the version as read.
    func handleSheetDismissed() {
        if suppressMarkReadOnNextDismiss {
            suppressMarkReadOnNextDismiss = false
            return
        }
        markCurrentVersionAsRead()
    }

    func markCurrentVersionAsRead() {
        store.markAsRead(version: activeDisplayVersion)
    }

    private func refreshResolvedContent() {
        guard let resolved = catalog.resolvedContent(for: store.currentVersion, platform: platform) else {
            return
        }
        activeRelease = resolved.release
        activeDisplayVersion = resolved.displayVersion
        activeFeatures = resolved.features
    }
}
