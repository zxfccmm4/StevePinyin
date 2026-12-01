import Contacts
import Observation
import SwiftUI

@Observable
@MainActor
final class ImportVCardViewModel {
    var urlString = ""
    var isLoading = false
    var showAlert = false
    var alertMessage = ""
    var alertTone: ModernAlertTone = .info
    var importedContacts: [CNContact] = []
    var isFilePickerPresented = false
    var showDeleteConfirmation = false
    var showURLInputAlert = false
    var showChinaYellowPagesConfirmation = false
    var isImporting = false
    var importProgress = 0
    var importTotal = 0
    var importPhase: String = ""

    private let service: VCardImportService
    private let batchCoordinator: BatchTaskCoordinator
    private let bundledYellowPagesProvider: () -> Data?
    private let chinaYellowPagesURLs: [String]
    private var activeImportTask: Task<Void, Never>?

    nonisolated static let defaultChinaYellowPagesURLs = [
        "https://cdn.jsdelivr.net/gh/zxfccmm4/StevePinyin@main/%E5%85%A8%E9%83%A8.vcf",
        "https://fastly.jsdelivr.net/gh/zxfccmm4/StevePinyin@main/%E5%85%A8%E9%83%A8.vcf",
        "https://raw.githubusercontent.com/zxfccmm4/StevePinyin/refs/heads/main/%E5%85%A8%E9%83%A8.vcf",
    ]

    init(
        service: VCardImportService = VCardImportService(),
        batchCoordinator: BatchTaskCoordinator? = nil,
        chinaYellowPagesURLs: [String] = ImportVCardViewModel.defaultChinaYellowPagesURLs,
        bundledYellowPagesProvider: @escaping () -> Data? = {
            VCardImportService.bundledChinaYellowPagesData()
        }
    ) {
        self.service = service
        self.batchCoordinator = batchCoordinator ?? .shared
        self.chinaYellowPagesURLs = chinaYellowPagesURLs
        self.bundledYellowPagesProvider = bundledYellowPagesProvider
    }

    func cancelActiveImport() {
        activeImportTask?.cancel()
        activeImportTask = nil
    }

    func startChinaYellowPagesImport(fromConfirmationDialog: Bool = false) {
        guard !isImporting, !isLoading else { return }
        activeImportTask?.cancel()
        activeImportTask = Task { @MainActor [weak self] in
            guard let self else { return }
            await importChinaYellowPages(delayBeforeAlertForDialogDismissal: fromConfirmationDialog)
            activeImportTask = nil
        }
    }

    func presentFilePicker() {
        isFilePickerPresented = true
    }

    func presentDeleteConfirmation() {
        showDeleteConfirmation = true
    }

    func presentURLInput() {
        showURLInputAlert = true
    }

    func presentChinaYellowPagesConfirmation() {
        showChinaYellowPagesConfirmation = true
    }

    func importChinaYellowPages(delayBeforeAlertForDialogDismissal: Bool = false) async {
        guard !isImporting, !isLoading else { return }
        let startedAt = ContinuousClock.now
        let urls = chinaYellowPagesURLs.compactMap(URL.init(string:))

        isImporting = true
        importProgress = 0
        importTotal = 0
        importPhase = String(localized: "Downloading...")

        let taskID = batchCoordinator.beginTask(
            title: String(localized: "China Yellow Pages"),
            subtitle: importPhase,
            totalCount: 0
        ) { [weak self] in
            self?.cancelActiveImport()
        }

        func endImportState() {
            isImporting = false
            importPhase = ""
            batchCoordinator.finishTask(id: taskID)
        }

        func presentAlertSafely(_ message: String, tone: ModernAlertTone = .error) async {
            if delayBeforeAlertForDialogDismissal {
                let elapsed = startedAt.duration(to: ContinuousClock.now)
                let minimumDialogSettle: Duration = .milliseconds(400)
                if elapsed < minimumDialogSettle {
                    try? await Task.sleep(for: minimumDialogSettle - elapsed)
                }
            }
            presentAlert(message, tone: tone)
        }

        guard await ensureContactAccess(delayBeforeAlert: delayBeforeAlertForDialogDismissal, startedAt: startedAt) else {
            endImportState()
            return
        }

        do {
            let data: Data
            if urls.isEmpty {
                if let bundledData = bundledYellowPagesProvider(), !bundledData.isEmpty {
                    data = bundledData
                } else {
                    endImportState()
                    await presentAlertSafely(String(localized: "invalid_china_url"))
                    return
                }
            } else {
                do {
                    data = try await service.downloadData(from: urls, timeoutPerAttempt: 6)
                } catch is CancellationError {
                    endImportState()
                    return
                } catch {
                    if let bundledData = bundledYellowPagesProvider(), !bundledData.isEmpty {
                        data = bundledData
                    } else if case VCardImportError.emptyData = error {
                        endImportState()
                        await presentAlertSafely(String(localized: "no_data_received"), tone: .info)
                        return
                    } else {
                        endImportState()
                        await presentAlertSafely(
                            String(format: String(localized: "china_download_failed"), error.localizedDescription)
                        )
                        return
                    }
                }
            }

            try Task.checkCancellation()
            importPhase = String(localized: "Importing contacts...")
            batchCoordinator.updateTask(id: taskID, processedCount: 0, totalCount: 0, subtitle: importPhase)

            let outcome = try await service.importContactsDetailedWithProgress(from: data) { [weak self] current, total in
                self?.importProgress = current
                self?.importTotal = total
                self?.batchCoordinator.updateTask(
                    id: taskID,
                    processedCount: current,
                    totalCount: total,
                    subtitle: self?.importPhase
                )
            }

            endImportState()
            if delayBeforeAlertForDialogDismissal {
                let elapsed = startedAt.duration(to: ContinuousClock.now)
                let minimumDialogSettle: Duration = .milliseconds(400)
                if elapsed < minimumDialogSettle {
                    try? await Task.sleep(for: minimumDialogSettle - elapsed)
                }
            }
            showImportSuccess(outcome)
        } catch is CancellationError {
            endImportState()
            return
        } catch VCardImportError.emptyData {
            endImportState()
            await presentAlertSafely(String(localized: "no_data_received"), tone: .info)
        } catch VCardImportError.noContacts {
            endImportState()
            await presentAlertSafely(String(localized: "No Contacts Found"), tone: .info)
        } catch VCardImportError.permissionDenied {
            endImportState()
            await presentAlertSafely(String(localized: "Permission Denied"), tone: .permission)
        } catch let error as VCardImportError {
            endImportState()
            await presentAlertSafely(error.localizedDescription, tone: .error)
        } catch {
            endImportState()
            await presentAlertSafely(String(format: String(localized: "Import Failed"), error.localizedDescription))
        }
    }

    func importFromEnteredURL() async {
        let trimmedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL), !trimmedURL.isEmpty else {
            presentAlert(String(localized: "Invalid URL"))
            return
        }

        await importFromRemoteURL(
            url,
            emptyDataMessage: String(localized: "No Data"),
            downloadFailureMessage: { error in
                String(format: String(localized: "Download Failed"), error.localizedDescription)
            }
        )
    }

    func importVCardFile(from fileURL: URL) async {
        isLoading = true
        defer { isLoading = false }

        guard await ensureContactAccess() else { return }

        do {
            let outcome = try await service.importContactsDetailed(fromFileURL: fileURL)
            showImportSuccess(outcome)
        } catch VCardImportError.emptyFile {
            presentAlert(String(localized: "Empty File"), tone: .info)
        } catch VCardImportError.noContacts {
            presentAlert(String(localized: "No Contacts Found"), tone: .info)
        } catch VCardImportError.permissionDenied {
            presentAlert(String(localized: "Permission Denied"), tone: .permission)
        } catch let error as VCardImportError {
            presentAlert(error.localizedDescription, tone: .error)
        } catch {
            presentAlert(String(format: String(localized: "Import Failed"), error.localizedDescription))
        }
    }

    func deleteEmptyNameContacts() async {
        withAnimation(.spring(response: 0.8, dampingFraction: 0.9)) {
            importedContacts.removeAll()
        }

        isLoading = true
        defer { isLoading = false }

        guard await ensureContactAccess() else { return }

        do {
            let deletedCount = try await service.deleteEmptyNameContacts()
            if deletedCount > 0 {
                presentAlert(
                    String(format: String(localized: "Successfully deleted %d contacts"), deletedCount),
                    tone: .success
                )
            } else {
                presentAlert(String(localized: "No matching contacts found"), tone: .info)
            }
        } catch {
            presentAlert(
                String(format: String(localized: "Delete failed: %@"), error.localizedDescription),
                tone: .error
            )
        }
    }

    private func importFromRemoteURL(
        _ url: URL,
        emptyDataMessage: String,
        downloadFailureMessage: (Error) -> String
    ) async {
        isLoading = true
        defer { isLoading = false }

        guard await ensureContactAccess() else { return }

        do {
            let data: Data
            do {
                let candidateURLs = GitHubMirrorURLResolver.candidateURLs(for: url)
                data = try await service.downloadData(from: candidateURLs, timeoutPerAttempt: 15)
            } catch VCardImportError.emptyData {
                presentAlert(emptyDataMessage, tone: .info)
                return
            } catch {
                presentAlert(downloadFailureMessage(error))
                return
            }

            let outcome = try await service.importContactsDetailed(from: data)
            showImportSuccess(outcome)
        } catch VCardImportError.emptyData {
            presentAlert(emptyDataMessage, tone: .info)
        } catch VCardImportError.noContacts {
            presentAlert(String(localized: "No Contacts Found"), tone: .info)
        } catch VCardImportError.permissionDenied {
            presentAlert(String(localized: "Permission Denied"), tone: .permission)
        } catch let error as VCardImportError {
            presentAlert(error.localizedDescription, tone: .error)
        } catch {
            presentAlert(String(format: String(localized: "Import Failed"), error.localizedDescription))
        }
    }

    private func ensureContactAccess(
        delayBeforeAlert: Bool = false,
        startedAt: ContinuousClock.Instant? = nil
    ) async -> Bool {
        func showAccessAlert(_ message: String, tone: ModernAlertTone) async {
            if delayBeforeAlert, let startedAt {
                let elapsed = startedAt.duration(to: ContinuousClock.now)
                let minimumDialogSettle: Duration = .milliseconds(400)
                if elapsed < minimumDialogSettle {
                    try? await Task.sleep(for: minimumDialogSettle - elapsed)
                }
            }
            presentAlert(message, tone: tone)
        }

        let status = await service.authorizationStatus()

        switch status {
        case .authorized, .limited:
            return true
        case .notDetermined:
            do {
                let granted = try await service.requestAccess()
                if !granted {
                    await showAccessAlert(String(localized: "Permission Denied"), tone: .permission)
                }
                return granted
            } catch {
                await showAccessAlert(String(format: String(localized: "Access Error"), error.localizedDescription), tone: .error)
                return false
            }
        case .denied, .restricted:
            await showAccessAlert(String(localized: "Permission Denied"), tone: .permission)
            return false
        @unknown default:
            await showAccessAlert(String(localized: "Permission Denied"), tone: .permission)
            return false
        }
    }

    private func showImportSuccess(_ outcome: VCardImportOutcome) {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            importedContacts = outcome.contacts
        }
        if outcome.importedToGroup {
            presentAlert(String(format: String(localized: "Import Success"), outcome.contacts.count), tone: .success)
        } else {
            let base = String(format: String(localized: "Successfully imported %d contacts"), outcome.contacts.count)
            let note = String(localized: "vcard_import_no_group_fallback_note")
            presentAlert("\(base)\n\(note)", tone: .success)
        }
    }

    private func presentAlert(_ message: String, tone: ModernAlertTone = .error) {
        alertMessage = message
        alertTone = tone
        showAlert = true
    }
}
