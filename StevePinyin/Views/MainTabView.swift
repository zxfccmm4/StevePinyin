import SwiftUI

struct MainTabView: View {
    @Binding var selectedTab: Int
    @State private var showingDuplicateDetectionFromIntent = false
    @State private var intentRouter = IntentRouter.shared
    @State private var batchCoordinator = BatchTaskCoordinator.shared
    @State private var whatsNewCoordinator = WhatsNewCoordinator.shared

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab(String(localized: "tab_contacts"), systemImage: "person.text.rectangle", value: 0) {
                ContentView()
            }

            Tab(String(localized: "tab_import_avatars"), systemImage: "person.crop.artframe", value: 1) {
                ImportAvatarsView()
            }

            Tab(String(localized: "tab_about"), systemImage: "gearshape", value: 2) {
                NavigationStack {
                    AboutView {
                        whatsNewCoordinator.presentManually()
                    }
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .defaultTabBarPlacement(.tabBar)
        .tabBarMinimizeBehavior(.onScrollDown)
        .tint(.blue)
        .overlay(alignment: .bottom) {
            GlassEffectContainer {
                if let task = batchCoordinator.activeTask {
                    BatchProgressAccessoryBar(
                        task: task,
                        canCancel: batchCoordinator.canCancelActiveTask,
                        onCancel: { batchCoordinator.cancelActiveTask() }
                    )
                    .glassCard(cornerRadius: 22)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 64)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.snappy(duration: 0.25), value: batchCoordinator.activeTask?.id)
        }
        .sheet(
            isPresented: $whatsNewCoordinator.isPresented,
            onDismiss: {
                whatsNewCoordinator.handleSheetDismissed()
            }
        ) {
            WhatsNewView(
                release: whatsNewCoordinator.activeRelease,
                displayVersion: whatsNewCoordinator.activeDisplayVersion,
                features: whatsNewCoordinator.activeFeatures,
                presentationMode: whatsNewCoordinator.presentationMode,
                onContinue: {
                    whatsNewCoordinator.dismissByUser()
                },
                onClose: {
                    whatsNewCoordinator.dismissByUser()
                }
            )
        }
        .fullScreenCover(
            isPresented: $showingDuplicateDetectionFromIntent,
            onDismiss: {
                Task {
                    await whatsNewCoordinator.evaluateAutomaticPresentation(
                        isOnboardingCompleted: true,
                        isBlockedByModal: false,
                        afterTransition: true
                    )
                }
            }
        ) {
            NavigationStack {
                DuplicateDetectionView(showsDismissButton: true)
            }
        }
        .task {
            if let target = intentRouter.navigationTarget {
                await Task.yield()
                handleNavigation(target: target)
            } else {
                await whatsNewCoordinator.evaluateAutomaticPresentation(
                    isOnboardingCompleted: true,
                    isBlockedByModal: showingDuplicateDetectionFromIntent
                )
            }
        }
        .onChange(of: intentRouter.navigationTarget) { _, target in
            if let target {
                handleNavigation(target: target)
            }
        }
    }

    private func handleNavigation(target: NavigationTarget) {
        switch target {
        case .importAvatars:
            selectedTab = 1
            PerformanceMonitor.shared.record(
                title: "IntentNavigation",
                detail: String(localized: "perf_nav_import_avatars")
            )

        case .matchResults:
            selectedTab = 1
            PerformanceMonitor.shared.record(
                title: "IntentNavigation",
                detail: String(localized: "perf_nav_match_results")
            )

        case .duplicateContacts(let duplicates):
            selectedTab = 0
            if whatsNewCoordinator.isPresented {
                whatsNewCoordinator.suspendForHigherPriorityFlow()
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    showingDuplicateDetectionFromIntent = true
                }
            } else {
                Task { @MainActor in
                    await Task.yield()
                    showingDuplicateDetectionFromIntent = true
                }
            }
            PerformanceMonitor.shared.record(
                title: "IntentNavigation",
                detail: String(format: String(localized: "perf_nav_duplicate_contacts"), duplicates.count)
            )

        case .searchContacts(let query):
            selectedTab = 0
            PerformanceMonitor.shared.record(
                title: "IntentNavigation",
                detail: String(format: String(localized: "perf_nav_search_contacts"), query)
            )

        case .settings:
            selectedTab = 2
            PerformanceMonitor.shared.record(
                title: "IntentNavigation",
                detail: String(localized: "perf_nav_settings")
            )
        }

        intentRouter.clearNavigation()
    }
}

extension MainTabView {
    init() {
        self._selectedTab = .constant(0)
    }
}

private struct BatchProgressAccessoryBar: View {
    let task: ActiveBatchTask
    let canCancel: Bool
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ProgressView(value: task.fractionCompleted)
                .progressViewStyle(.circular)
                .controlSize(.small)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(task.title)
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)

                    if task.totalCount > 0 {
                        Text(task.percentageText)
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }

                if !task.subtitle.isEmpty {
                    Text(rateFormattedSubtitle)
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            if canCancel {
                Button(NSLocalizedString("Cancel", comment: ""), action: onCancel)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    private var rateFormattedSubtitle: String {
        if task.itemsPerSecond >= 1 {
            return "\(task.subtitle) · \(Int(task.itemsPerSecond.rounded()))/s"
        }
        return task.subtitle
    }
}

#Preview {
    MainTabView()
}
