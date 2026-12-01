import Foundation
import Testing
import UIKit
@testable import StevePinyin

@Suite("What's New 数据模型与触发逻辑")
struct WhatsNewTests {
    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suiteName = "WhatsNewTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    @Test("按版本匹配条目，未匹配时自动兜底到最新一组特性")
    func resolvesExactNormalizedAndFallbackReleases() throws {
        let latest = WhatsNewRelease(
            version: "3.1",
            releaseNotesURL: URL(string: "https://example.com/releases/3.1")!,
            features: [
                WhatsNewFeature(id: "f-latest", symbolName: "sparkles", accent: .indigo, title: "Latest", summary: "New")
            ]
        )
        let older = WhatsNewRelease(
            version: "3.0",
            releaseNotesURL: URL(string: "https://example.com/releases/3.0")!,
            features: [
                WhatsNewFeature(id: "f-old", symbolName: "star.fill", accent: .blue, title: "Old", summary: "Prev")
            ]
        )
        let catalog = WhatsNewCatalog(releases: [latest, older])

        #expect(catalog.release(for: "3.0")?.version == "3.0")
        #expect(catalog.release(for: "3.0.0")?.version == "3.0")

        let fallback = try #require(catalog.resolvedContent(for: "3.2.5", platform: .mobile))
        #expect(fallback.release.version == "3.1")
        #expect(fallback.displayVersion == "3.2.5")
        #expect(fallback.features.map(\.id) == ["f-latest"])
    }

    @Test("特性列表按平台筛选 all / desktop / mobile")
    func filtersFeaturesByPlatform() {
        let release = WhatsNewRelease(
            version: "3.0",
            releaseNotesURL: WhatsNewCatalog.releasesBaseURL,
            features: [
                WhatsNewFeature(id: "all", symbolName: "sparkles", accent: .blue, title: "All", summary: "All", platform: .all),
                WhatsNewFeature(id: "mobile", symbolName: "iphone", accent: .teal, title: "Mobile", summary: "Mobile", platform: .mobile),
                WhatsNewFeature(id: "desktop", symbolName: "desktopcomputer", accent: .orange, title: "Desktop", summary: "Desktop", platform: .desktop),
            ]
        )

        #expect(release.features(for: .mobile).map(\.id) == ["all", "mobile"])
        #expect(release.features(for: .desktop).map(\.id) == ["all", "desktop"])
        #expect(release.features(for: .all).map(\.id) == ["all"])
    }

    @Test("默认目录提供 4–5 条精选亮点且所有 SF Symbols 有效")
    func defaultCatalogProvidesCuratedValidFeatures() throws {
        let versionsToVerify = ["3.0.4", "3.0"]
        for version in versionsToVerify {
            let resolved = try #require(WhatsNewCatalog.default.resolvedContent(for: version, platform: .mobile))
            #expect(resolved.release.version == version)
            #expect((4 ... 5).contains(resolved.features.count))
            #expect(resolved.release.releaseNotesURL.scheme == "https")

            let distinctAccents = Set(resolved.features.map(\.accent))
            #expect(distinctAccents.count == resolved.features.count)

            for feature in resolved.features {
                #expect(!feature.title.isEmpty)
                #expect(!feature.summary.isEmpty)
                #expect(UIImage(systemName: feature.symbolName) != nil, "Invalid SF Symbol: \(feature.symbolName)")
            }
        }
    }

    @Test("已读状态按版本在本地存储记录，版本升级后再次弹出")
    func localStoreTracksVersionChanges() {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let storeV30 = WhatsNewStore(
            defaults: defaults,
            environment: [:],
            arguments: [],
            bundleVersionProvider: { "3.0" }
        )

        #expect(storeV30.shouldAutoPresent())
        storeV30.markAsRead()
        #expect(storeV30.lastSeenVersion == "3.0")
        #expect(!storeV30.shouldAutoPresent())

        let storeV31 = WhatsNewStore(
            defaults: defaults,
            environment: [:],
            arguments: [],
            bundleVersionProvider: { "3.1" }
        )
        #expect(storeV31.shouldAutoPresent())
    }

    @Test("调试环境变量与启动参数可强制预览并覆盖版本号")
    func debugSwitchesForcePreviewAndOverrideVersion() {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set("3.0", forKey: WhatsNewStore.defaultLastSeenVersionKey)

        let envStore = WhatsNewStore(
            defaults: defaults,
            environment: [
                WhatsNewStore.forcePreviewEnvironmentKey: "1",
                WhatsNewStore.versionOverrideEnvironmentKey: "3.9.0",
            ],
            arguments: [],
            bundleVersionProvider: { "3.0" }
        )
        #expect(envStore.isForcePreviewEnabled)
        #expect(envStore.currentVersion == "3.9.0")
        #expect(envStore.shouldAutoPresent())

        let argStore = WhatsNewStore(
            defaults: defaults,
            environment: [:],
            arguments: ["StevePinyin", "--force-whats-new"],
            bundleVersionProvider: { "3.0" }
        )
        #expect(argStore.isForcePreviewEnabled)
        #expect(argStore.shouldAutoPresent())
    }

    @Test("引导页或阻塞弹窗未完成时不弹出，完成后延迟 0.35–0.5s 弹出，关闭即标记已读")
    @MainActor
    func coordinatorRespectsOnboardingDelayAndRecordsReadOnDismiss() async {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = WhatsNewStore(
            defaults: defaults,
            environment: [:],
            arguments: [],
            bundleVersionProvider: { "3.0" }
        )
        #expect(WhatsNewCoordinator.defaultPostTransitionDelay >= .milliseconds(350))
        #expect(WhatsNewCoordinator.defaultPostTransitionDelay <= .milliseconds(500))

        let coordinator = WhatsNewCoordinator(
            store: store,
            catalog: .default,
            platform: .mobile,
            postTransitionDelay: .milliseconds(40)
        )

        // Blocked while onboarding is still active.
        await coordinator.evaluateAutomaticPresentation(isOnboardingCompleted: false)
        #expect(!coordinator.isPresented)
        #expect(store.lastSeenVersion == nil)

        // After onboarding finishes, waits postTransitionDelay then presents in automatic mode.
        let clock = ContinuousClock()
        let elapsed = await clock.measure {
            await coordinator.evaluateAutomaticPresentation(
                isOnboardingCompleted: true,
                isBlockedByModal: false,
                afterTransition: true
            )
        }
        #expect(elapsed >= .milliseconds(35))
        #expect(coordinator.isPresented)
        #expect(coordinator.presentationMode == .automatic)
        // Not marked read until user actually dismisses or taps Continue.
        #expect(store.lastSeenVersion == nil)

        // Programmatic interruption does not falsely mark as read.
        coordinator.suspendForHigherPriorityFlow()
        coordinator.handleSheetDismissed()
        #expect(!coordinator.isPresented)
        #expect(store.lastSeenVersion == nil)

        // Re-evaluating after interruption presents again.
        await coordinator.evaluateAutomaticPresentation(isOnboardingCompleted: true)
        #expect(coordinator.isPresented)

        // Interactive swipe-dismiss or Continue records version as read.
        coordinator.dismissByUser()
        coordinator.handleSheetDismissed()
        #expect(!coordinator.isPresented)
        #expect(store.lastSeenVersion == "3.0")

        // Manual replay opens with .manual mode (shows close button).
        coordinator.presentManually()
        #expect(coordinator.isPresented)
        #expect(coordinator.presentationMode == .manual)
    }
}
