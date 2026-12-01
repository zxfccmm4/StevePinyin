import ConfettiSwiftUI
import Contacts
import SwiftUI
import UIKit

private enum ContactsRoute: Hashable {
    case addPinyin
    case t9Search
    case processedList
    case importedVCards
    case cleanup
}

struct ContentView: View {
    @State private var viewModel = ContactsPinyinViewModel()
    @State private var vCardViewModel = ImportVCardViewModel()
    @State private var intentRouter = IntentRouter.shared
    @State private var navigationPath = NavigationPath()
    @Namespace private var zoomNamespace

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if viewModel.isProcessing {
                        ContactsProcessingView(
                            processedCount: viewModel.processedCount,
                            totalCount: viewModel.totalCount
                        )
                    } else {
                        if !viewModel.processedContacts.isEmpty {
                            processedSummaryBanner
                        }
                        coreBentoSection
                        vCardBentoSection
                        cleanupSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 32)
            }
            .systemCanvasScrollStyle()
            .disabled(vCardViewModel.isImporting || vCardViewModel.isLoading)
            .overlay {
                if vCardViewModel.isImporting || vCardViewModel.isLoading {
                    ZStack {
                        Color.black.opacity(0.24)
                            .ignoresSafeArea()

                        VStack(spacing: 14) {
                            ProgressView()
                                .controlSize(.large)

                            Text(
                                vCardViewModel.importPhase.isEmpty
                                    ? NSLocalizedString("Importing contacts...", comment: "")
                                    : vCardViewModel.importPhase
                            )
                            .font(.headline)

                            if vCardViewModel.importTotal > 0 {
                                Text("\(vCardViewModel.importProgress) / \(vCardViewModel.importTotal)")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(24)
                        .frame(maxWidth: 260)
                        .glassCard(cornerRadius: 24)
                    }
                }
            }
            .navigationTitle(String(localized: "Contacts Pinyin"))
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: ContactsRoute.self) { route in
                destinationView(for: route)
            }
        }
        .onAppear {
            viewModel.onAppear()
            consumePendingSearchIfNeeded()
        }
        .onChange(of: intentRouter.pendingContactSearchQuery) { _, _ in
            consumePendingSearchIfNeeded()
        }
        .confettiCannon(
            counter: $viewModel.counter,
            num: 80,
            openingAngle: Angle(degrees: 0),
            closingAngle: Angle(degrees: 360),
            radius: 200
        )
        .alert(String(localized: "Result"), isPresented: $viewModel.showAlert) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage)
        }
        .alert(NSLocalizedString("Import Result", comment: ""), isPresented: $vCardViewModel.showAlert) {
            if !vCardViewModel.importedContacts.isEmpty {
                Button(NSLocalizedString("Imported Contacts", comment: "")) {
                    navigationPath.append(ContactsRoute.importedVCards)
                }
            }
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(vCardViewModel.alertMessage)
        }
        .confirmationDialog(
            String(localized: "China Yellow Pages"),
            isPresented: $vCardViewModel.showChinaYellowPagesConfirmation,
            titleVisibility: .visible
        ) {
            Button(NSLocalizedString("Import", comment: "")) {
                vCardViewModel.startChinaYellowPagesImport(fromConfirmationDialog: true)
            }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(localized: "china_yellow_pages_confirm_message"))
        }
        .sheet(isPresented: $vCardViewModel.isFilePickerPresented) {
            DocumentPicker { url in
                Task { await vCardViewModel.importVCardFile(from: url) }
            }
        }
        .alert(
            NSLocalizedString("Import from URL", comment: ""),
            isPresented: $vCardViewModel.showURLInputAlert
        ) {
            TextField(NSLocalizedString("Enter vCards URL", comment: ""), text: $vCardViewModel.urlString)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button(NSLocalizedString("Import", comment: "")) {
                Task { await vCardViewModel.importFromEnteredURL() }
            }
            Button(String(localized: "Cancel"), role: .cancel) {}
        }
        .alert(
            viewModel.pendingCleanupAction?.confirmTitle ?? "",
            isPresented: $viewModel.showCleanupConfirmation
        ) {
            Button(viewModel.pendingCleanupAction?.confirmButtonTitle ?? "", role: .destructive) {
                viewModel.executeCleanupAction()
            }
            Button(String(localized: "Cancel"), role: .cancel) {
                viewModel.pendingCleanupAction = nil
            }
        } message: {
            Text(viewModel.pendingCleanupAction?.confirmMessage ?? "")
        }
        .fullScreenCover(isPresented: $viewModel.showDuplicateDetection) {
            NavigationStack {
                DuplicateDetectionView(showsDismissButton: true)
            }
            .zoomTransitionDestination(sourceID: "duplicateDetection", in: zoomNamespace)
        }
    }

    private var processedSummaryBanner: some View {
        PastelBentoTile(
            title: String(
                format: NSLocalizedString("Successfully processed %d contacts", comment: ""),
                viewModel.processedContacts.count
            ),
            subtitle: String(localized: "home_processed_summary_subtitle"),
            systemImage: "checkmark.seal.fill",
            tint: .blue,
            actionBadge: String(localized: "home_processed_summary_badge")
        ) {
            HapticManager.light()
            navigationPath.append(ContactsRoute.processedList)
        }
        .zoomTransitionSource(id: ContactsRoute.processedList, in: zoomNamespace)
    }

    /// Apple Shortcuts-style dual vibrant gradient showcase cards + Apple Health-style Duplicate card.
    private var coreBentoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    VibrantFeatureCard(
                        title: String(localized: "Add Pinyin"),
                        subtitle: String(localized: "home_add_pinyin_subtitle"),
                        systemImage: "wand.and.rays",
                        watermarkImage: "character.book.closed.fill",
                        gradient: StudioPalette.skyGradient
                    ) {
                        HapticManager.medium()
                        navigationPath.append(ContactsRoute.addPinyin)
                    }
                    .zoomTransitionSource(id: ContactsRoute.addPinyin, in: zoomNamespace)

                    VibrantFeatureCard(
                        title: String(localized: "T9 Search"),
                        subtitle: String(localized: "home_t9_search_subtitle"),
                        systemImage: "keyboard.fill",
                        watermarkImage: "circle.grid.3x3.fill",
                        gradient: StudioPalette.mintGradient
                    ) {
                        HapticManager.medium()
                        navigationPath.append(ContactsRoute.t9Search)
                    }
                    .zoomTransitionSource(id: ContactsRoute.t9Search, in: zoomNamespace)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            PastelBentoTile(
                title: String(localized: "Duplicate Detection"),
                subtitle: String(localized: "home_duplicate_detection_subtitle"),
                systemImage: "person.2.badge.gearshape.fill",
                tint: .orange,
                actionBadge: String(localized: "home_duplicate_detection_badge")
            ) {
                HapticManager.medium()
                viewModel.showDuplicateSheet()
            }
            .zoomTransitionSource(id: "duplicateDetection", in: zoomNamespace)
        }
    }

    /// Asymmetric Apple Health / Shortcuts Bento grid for vCard import workflows.
    private var vCardBentoSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitleHeader(NSLocalizedString("Import vCards", comment: "")) {
                if vCardViewModel.isImporting || vCardViewModel.isLoading {
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.mini)
                        if vCardViewModel.importTotal > 0 {
                            Text("\(vCardViewModel.importProgress)/\(vCardViewModel.importTotal)")
                                .font(.caption.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                } else if !vCardViewModel.importedContacts.isEmpty {
                    Button {
                        HapticManager.light()
                        navigationPath.append(ContactsRoute.importedVCards)
                    } label: {
                        Text(String(format: String(localized: "home_vcard_imported_count"), vCardViewModel.importedContacts.count))
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }

            VStack(spacing: 12) {
                PastelBentoTile(
                    title: String(localized: "China Yellow Pages"),
                    subtitle: String(localized: "home_yellow_pages_subtitle"),
                    systemImage: "phone.fill",
                    tint: Color(red: 1.0, green: 0.56, blue: 0.16),
                    actionBadge: String(localized: "home_yellow_pages_badge")
                ) {
                    HapticManager.medium()
                    vCardViewModel.presentChinaYellowPagesConfirmation()
                }

                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        CompactPastelCard(
                            title: String(localized: "From File"),
                            subtitle: String(localized: "home_from_file_subtitle"),
                            systemImage: "doc.text.fill",
                            tint: .indigo
                        ) {
                            HapticManager.medium()
                            vCardViewModel.presentFilePicker()
                        }

                        CompactPastelCard(
                            title: String(localized: "From URL"),
                            subtitle: String(localized: "home_from_url_subtitle"),
                            systemImage: "link",
                            tint: .cyan
                        ) {
                            HapticManager.medium()
                            vCardViewModel.presentURLInput()
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var cleanupSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitleHeader(String(localized: "Cleanup"))

            PastelBentoTile(
                title: String(localized: "Cleanup"),
                subtitle: String(localized: "home_cleanup_subtitle"),
                systemImage: "trash.fill",
                tint: .red
            ) {
                HapticManager.rigid()
                navigationPath.append(ContactsRoute.cleanup)
            }
            .zoomTransitionSource(id: ContactsRoute.cleanup, in: zoomNamespace)
        }
    }

    @ViewBuilder
    private func destinationView(for route: ContactsRoute) -> some View {
        switch route {
        case .addPinyin:
            ContactsPinyinFormatSelectionSheet(handleSelection: viewModel.handleSelection(format:))
                .zoomTransitionDestination(sourceID: ContactsRoute.addPinyin, in: zoomNamespace)
        case .t9Search:
            ContactsT9FormatSelectionSheet(handleT9Selection: viewModel.handleT9Selection(_:))
                .zoomTransitionDestination(sourceID: ContactsRoute.t9Search, in: zoomNamespace)
        case .processedList:
            ContactListView(
                processedContacts: $viewModel.processedContacts,
                searchText: $viewModel.searchText
            )
            .zoomTransitionDestination(
                sourceID: ContactsRoute.processedList,
                in: viewModel.processedContacts.isEmpty ? nil : zoomNamespace
            )
        case .importedVCards:
            ImportVCardView(viewModel: vCardViewModel)
        case .cleanup:
            CleanupSheet { action in
                viewModel.requestCleanupConfirmation(action)
            }
            .zoomTransitionDestination(sourceID: ContactsRoute.cleanup, in: zoomNamespace)
        }
    }

    private func consumePendingSearchIfNeeded() {
        guard let query = intentRouter.consumePendingSearchQuery() else { return }
        viewModel.searchText = query
        navigationPath.append(ContactsRoute.processedList)
    }
}

#Preview {
    ContentView()
}
