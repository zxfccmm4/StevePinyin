import SwiftUI

struct ImportAvatarsView: View {
    @State private var viewModel: ImportAvatarsViewModel
    @State private var intentRouter = IntentRouter.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("lastActiveView") private var lastActiveView = ""
    private let runsLiveTasks: Bool

    @State private var currentStep: ImportStep = .selectPackage
    @State private var expandedContactIds: Set<String> = []
    @State private var showingAllContactsSheet = false
    @State private var showManualSelectionSheet = false
    @State private var showDeleteAvatarsSheet = false
    @State private var showDeleteAllConfirmation = false
    @State private var showingImportPackageSheet = false
    @State private var importPackageZoomSourceID: String?
    @State private var downloadURLFieldVisible = false
    @Namespace private var zoomNamespace
    private let initialPackageID: String?
    private let initialImportMode: AvatarImportMode?

    @MainActor
    init(
        currentStep: ImportStep = .selectPackage,
        runsLiveTasks: Bool = true,
        initialPackageID: String? = nil,
        initialImportMode: AvatarImportMode? = nil
    ) {
        _viewModel = State(initialValue: ImportAvatarsViewModel(loadPackagesOnInit: false))
        _currentStep = State(initialValue: currentStep)
        self.runsLiveTasks = runsLiveTasks
        self.initialPackageID = initialPackageID
        self.initialImportMode = initialImportMode
    }

    init(
        viewModel: ImportAvatarsViewModel,
        currentStep: ImportStep = .selectPackage,
        runsLiveTasks: Bool = true,
        initialPackageID: String? = nil,
        initialImportMode: AvatarImportMode? = nil
    ) {
        _viewModel = State(initialValue: viewModel)
        _currentStep = State(initialValue: currentStep)
        self.runsLiveTasks = runsLiveTasks
        self.initialPackageID = initialPackageID
        self.initialImportMode = initialImportMode
    }

    var body: some View {
        NavigationStack {
            stepScaffold
                .toolbar { toolbarContent }
        }
        .confirmationDialog(
            String(localized: "delete_all_avatars_confirm_title"),
            isPresented: $showDeleteAllConfirmation,
            titleVisibility: .visible
        ) {
            Button(String(localized: "delete_all_avatars_confirm_button"), role: .destructive) {
                Task { await viewModel.deleteAllContactAvatars() }
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert(String(localized: "Import Result"), isPresented: $viewModel.showingAlert) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(combinedAlertMessage)
        }
        .importAvatarSheets(
            viewModel: viewModel,
            packageZoomNamespace: currentStep == .selectPackage ? zoomNamespace : nil
        )
        .sheet(
            isPresented: $showingImportPackageSheet,
            onDismiss: {
                importPackageZoomSourceID = nil
            }
        ) {
            ImportPackageView(
                viewModel: viewModel,
                isPresented: $showingImportPackageSheet
            )
            .zoomTransitionDestination(
                sourceID: importPackageZoomSourceID ?? "importPackageButton",
                in: (currentStep == .selectPackage && importPackageZoomSourceID != nil) ? zoomNamespace : nil
            )
        }
        .sheet(isPresented: $showManualSelectionSheet) {
            ManualSelectionSheet(viewModel: viewModel)
                .zoomTransitionDestination(
                    sourceID: "manualSelectionCard",
                    in: currentStep == .configureSelection ? zoomNamespace : nil
                )
        }
        .sheet(isPresented: $showDeleteAvatarsSheet) {
            DeleteAvatarsSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $showingAllContactsSheet) {
            ImportAllContactsSheet(
                contacts: viewModel.contacts,
                initialFilter: .withoutAvatar
            )
            .zoomTransitionDestination(
                sourceID: "allContactsPreviewCard",
                in: currentStep == .reviewAndImport ? zoomNamespace : nil
            )
        }
        .task {
            guard runsLiveTasks else { return }
            viewModel.loadSavedPackagesIfNeeded()
            applyInitialIntentConfigurationIfNeeded()
            consumeRouterIntentConfigurationIfNeeded()

            if await viewModel.requestContactAccess() {
                try? await viewModel.loadContacts()
            }
        }
        .onChange(of: intentRouter.pendingAvatarImportMode) { _, _ in
            consumeRouterIntentConfigurationIfNeeded()
        }
        .onChange(of: scenePhase) { _, phase in
            handleScenePhaseChange(phase)
        }
    }

    private var stepScaffold: some View {
        ScrollView {
            VStack(spacing: 16) {
                if currentStep != .selectPackage || !viewModel.savedPackages.isEmpty {
                    StepProgressBar(currentStep: currentStep)
                }
                stepContent
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(String(localized: "tab_import_avatars"))
        .navigationBarTitleDisplayMode(.large)
        .overlay {
            if viewModel.isLoading {
                ImportAvatarsLoadingOverlay(viewModel: viewModel)
            }
        }
        .safeAreaBar(edge: .bottom) {
            StepNavigationBar(
                currentStep: $currentStep,
                canProceed: isNextEnabled,
                importMode: viewModel.importMode,
                onComplete: { viewModel.startMatching() },
                onCancel: { dismiss() },
                hasSavedPackages: !viewModel.savedPackages.isEmpty,
                onOpenPackageLibrary: { viewModel.showingPackageSelector = true },
                onImportPackageURL: {
                    importPackageZoomSourceID = nil
                    showingImportPackageSheet = true
                }
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button {
                    showDeleteAvatarsSheet = true
                } label: {
                    Label("Delete Avatars", systemImage: "person.crop.circle.badge.minus")
                }

                Button(role: .destructive) {
                    showDeleteAllConfirmation = true
                } label: {
                    Label(String(localized: "delete_all_avatars_menu_item"), systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
            }
        }
    }

    private func handleScenePhaseChange(_ phase: ScenePhase) {
        guard runsLiveTasks, phase == .active else { return }
        lastActiveView = "ImportAvatarsView"
        guard !viewModel.isLoading, !viewModel.isMatching else { return }
        Task {
            try? await viewModel.loadContacts(forceReload: true)
        }
    }

    private var combinedAlertMessage: String {
        guard !viewModel.importErrors.isEmpty else { return viewModel.alertMessage }
        let details = viewModel.importErrors.prefix(5).map { "• \($0)" }.joined(separator: "\n")
        return "\(viewModel.alertMessage)\n\n\(details)"
    }

    private func applyInitialIntentConfigurationIfNeeded() {
        guard initialPackageID != nil || initialImportMode != nil else { return }
        viewModel.configureFromIntent(
            packageID: initialPackageID,
            importMode: initialImportMode ?? viewModel.importMode
        )
        if initialImportMode != nil {
            currentStep = .configureSelection
        }
    }

    private func consumeRouterIntentConfigurationIfNeeded() {
        guard let config = intentRouter.consumePendingAvatarImportConfiguration() else { return }
        if config.packageID == "browse" {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                viewModel.showingPackageSelector = true
            }
            return
        }
        viewModel.configureFromIntent(packageID: config.packageID, importMode: config.mode)
        currentStep = .configureSelection
    }

    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case .selectPackage:
            ImportAvatarPackageSection(
                viewModel: viewModel,
                zoomNamespace: zoomNamespace,
                onImportPackageURL: {
                    importPackageZoomSourceID = "importPackageButton"
                    showingImportPackageSheet = true
                }
            )
        case .selectMode:
            ImportModeSelectionSection(
                selectedMode: viewModel.importMode,
                onSelectMode: { viewModel.importMode = $0 }
            )
        case .configureSelection:
            ImportAvatarSelectionSection(
                state: ImportAvatarSelectionSectionState(
                    importMode: viewModel.importMode,
                    selectedPackage: viewModel.currentPackage,
                    selectedUniformIcon: viewModel.selectedUniformIcon,
                    urlString: viewModel.urlString,
                    contactsCount: viewModel.contacts.count,
                    contactsNeedingSelectionCount: viewModel.contactsNeedingSelection.count,
                    manualSelectionsCount: viewModel.manualSelections.count,
                    isMatching: viewModel.isMatching
                ),
                downloadURLFieldVisible: $downloadURLFieldVisible,
                showManualSelectionSheet: $showManualSelectionSheet,
                zoomNamespace: zoomNamespace,
                setURLString: { viewModel.urlString = $0 },
                showPackageSelector: { viewModel.showingPackageSelector = true },
                selectUniformIcon: { viewModel.selectedUniformIcon = $0 },
                startMatching: { viewModel.startMatching() },
                downloadPackageAction: { await viewModel.downloadPackage() }
            )
        case .reviewAndImport:
            ImportContactsPreviewSection(
                viewModel: viewModel,
                expandedContactIds: $expandedContactIds,
                showingAllContactsSheet: $showingAllContactsSheet,
                zoomNamespace: zoomNamespace
            )
        }
    }

    private var isNextEnabled: Bool {
        switch currentStep {
        case .selectPackage:
            !viewModel.selectedPackages.isEmpty || viewModel.currentPackage != nil
        case .selectMode:
            true
        case .configureSelection:
            switch viewModel.importMode {
            case .single:
                viewModel.selectedUniformIcon != nil
            case .sequential:
                viewModel.selectedPackage != nil
            case .manual:
                true
            }
        case .reviewAndImport:
            !viewModel.contacts.isEmpty
        }
    }
}
