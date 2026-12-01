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
    private var activeImportTask: Task<Void, Never>?
    private let chinaYellowPagesURLs = [
        "https://cdn.jsdelivr.net/gh/zxfccmm4/StevePinyin@main/%E5%85%A8%E9%83%A8.vcf",
        "https://fastly.jsdelivr.net/gh/zxfccmm4/StevePinyin@main/%E5%85%A8%E9%83%A8.vcf",
        "https://raw.githubusercontent.com/zxfccmm4/StevePinyin/refs/heads/main/%E5%85%A8%E9%83%A8.vcf",
    ]

    init(
        service: VCardImportService = VCardImportService(),
        batchCoordinator: BatchTaskCoordinator? = nil
    ) {
        self.service = service
        self.batchCoordinator = batchCoordinator ?? .shared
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

    func importChinaYellowPages() async {
        guard !isImporting, !isLoading else { return }
        let urls = chinaYellowPagesURLs.compactMap(URL.init(string:))
        guard !urls.isEmpty else {
            presentAlert(String(localized: "invalid_china_url"))
            return
        }

        isImporting = true
        importProgress = 0
        importTotal = 0
        importPhase = NSLocalizedString("Downloading...", comment: "")

        let taskID = batchCoordinator.beginTask(
            title: NSLocalizedString("China Yellow Pages", comment: ""),
            subtitle: importPhase,
            totalCount: 0
        )

        func endImportState() {
            isImporting = false
            batchCoordinator.finishTask(id: taskID)
        }

        guard await ensureContactAccess() else {
            endImportState()
            return
        }

        do {
            let data: Data
            do {
                data = try await service.downloadData(from: urls)
            } catch is CancellationError {
                endImportState()
                return
            } catch VCardImportError.emptyData {
                endImportState()
                presentAlert(String(localized: "no_data_received"), tone: .info)
                return
            } catch {
                endImportState()
                presentAlert(String(format: String(localized: "china_download_failed"), error.localizedDescription))
                return
            }

            importPhase = NSLocalizedString("Importing contacts...", comment: "")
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
            showImportSuccess(outcome)
        } catch is CancellationError {
            endImportState()
            return
        } catch VCardImportError.emptyData {
            endImportState()
            presentAlert(String(localized: "no_data_received"), tone: .info)
        } catch VCardImportError.noContacts {
            endImportState()
            presentAlert(localized("No Contacts Found"), tone: .info)
        } catch VCardImportError.permissionDenied {
            endImportState()
            presentAlert(localized("Permission Denied"), tone: .permission)
        } catch let error as VCardImportError {
            endImportState()
            presentAlert(error.localizedDescription, tone: .error)
        } catch {
            endImportState()
            presentAlert(localizedFormat("Import Failed", error.localizedDescription))
        }
    }

    func importFromEnteredURL() async {
        let trimmedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL), !trimmedURL.isEmpty else {
            presentAlert(localized("Invalid URL"))
            return
        }

        await importFromRemoteURL(
            url,
            emptyDataMessage: localized("No Data"),
            downloadFailureMessage: { error in
                localizedFormat("Download Failed", error.localizedDescription)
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
            presentAlert(localized("Empty File"), tone: .info)
        } catch VCardImportError.noContacts {
            presentAlert(localized("No Contacts Found"), tone: .info)
        } catch VCardImportError.permissionDenied {
            presentAlert(localized("Permission Denied"), tone: .permission)
        } catch let error as VCardImportError {
            presentAlert(error.localizedDescription, tone: .error)
        } catch {
            presentAlert(localizedFormat("Import Failed", error.localizedDescription))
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
                    localizedFormat("Successfully deleted %d contacts", deletedCount),
                    tone: .success
                )
            } else {
                presentAlert(localized("No matching contacts found"), tone: .info)
            }
        } catch {
            presentAlert(
                localizedFormat("Delete failed: %@", error.localizedDescription),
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
                data = try await service.downloadData(from: url)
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
            presentAlert(localized("No Contacts Found"), tone: .info)
        } catch VCardImportError.permissionDenied {
            presentAlert(localized("Permission Denied"), tone: .permission)
        } catch let error as VCardImportError {
            presentAlert(error.localizedDescription, tone: .error)
        } catch {
            presentAlert(localizedFormat("Import Failed", error.localizedDescription))
        }
    }

    private func ensureContactAccess() async -> Bool {
        let status = CNContactStore.authorizationStatus(for: .contacts)

        switch status {
        case .authorized, .limited:
            return true
        case .notDetermined:
            do {
                let granted = try await service.requestAccess()
                if !granted {
                    presentAlert(localized("Permission Denied"), tone: .permission)
                }
                return granted
            } catch {
                presentAlert(localizedFormat("Access Error", error.localizedDescription), tone: .error)
                return false
            }
        case .denied, .restricted:
            presentAlert(localized("Permission Denied"), tone: .permission)
            return false
        @unknown default:
            presentAlert(localized("Permission Denied"), tone: .permission)
            return false
        }
    }

    private func showImportSuccess(_ outcome: VCardImportOutcome) {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            importedContacts = outcome.contacts
        }
        if outcome.importedToGroup {
            presentAlert(localizedFormat("Import Success", outcome.contacts.count), tone: .success)
        } else {
            let base = localizedFormat("Successfully imported %d contacts", outcome.contacts.count)
            let note = String(localized: "vcard_import_no_group_fallback_note")
            presentAlert("\(base)\n\(note)", tone: .success)
        }
    }

    private func presentAlert(_ message: String, tone: ModernAlertTone = .error) {
        alertMessage = message
        alertTone = tone
        showAlert = true
    }

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    private func localizedFormat(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: NSLocalizedString(key, comment: ""), arguments: arguments)
    }
}
