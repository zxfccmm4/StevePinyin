@preconcurrency import Contacts
import Foundation

enum VCardImportError: LocalizedError {
    case permissionDenied
    case invalidServerResponse
    case serverStatusCode(Int)
    case emptyData
    case emptyFile
    case noContacts
    case noWritableContainer(Error?)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return String(localized: "Permission Denied")
        case .invalidServerResponse:
            return String(localized: "Invalid server response")
        case .serverStatusCode(let code):
            return String(format: String(localized: "Server error: status code %d"), code)
        case .emptyData:
            return String(localized: "no_data_received")
        case .emptyFile:
            return String(localized: "Empty File")
        case .noContacts:
            return String(localized: "No Contacts Found")
        case .noWritableContainer(let underlying):
            let base = String(localized: "vcard_error_no_writable_container")
            if let underlying {
                let nsError = underlying as NSError
                return "\(base)\n(\(nsError.domain) \(nsError.code): \(nsError.localizedDescription))"
            }
            return base
        }
    }
}

struct VCardContainerDescriptor: Equatable, Sendable {
    let identifier: String
    let name: String
    let type: CNContainerType
}

struct VCardImportOutcome: Sendable {
    let contacts: [CNContact]
    let importedToGroup: Bool
    let targetContainerIdentifier: String?
}

protocol VCardContactStoring: Sendable {
    func authorizationStatus() -> CNAuthorizationStatus
    func requestAccess() async throws -> Bool
    func defaultContainerIdentifier() -> String
    func containers() throws -> [VCardContainerDescriptor]
    func groups(inContainerWithIdentifier containerIdentifier: String) throws -> [CNGroup]
    func createGroup(named name: String, inContainerWithIdentifier containerIdentifier: String?) throws -> CNGroup
    func addContacts(
        _ contacts: [CNContact],
        toContainerWithIdentifier containerIdentifier: String?,
        group: CNGroup?
    ) throws
    func enumerateContacts(
        keysToFetch: [CNKeyDescriptor],
        usingBlock block: (CNContact) -> Void
    ) throws
    func unifiedContacts(
        inGroupWithIdentifier groupIdentifier: String,
        keysToFetch: [CNKeyDescriptor]
    ) throws -> [CNContact]
    func deleteContacts(_ contacts: [CNContact], andGroup group: CNGroup?) throws
}

final class SystemVCardContactStore: VCardContactStoring, @unchecked Sendable {
    private let store = CNContactStore()

    func authorizationStatus() -> CNAuthorizationStatus {
        CNContactStore.authorizationStatus(for: .contacts)
    }

    func requestAccess() async throws -> Bool {
        try await store.requestAccess(for: .contacts)
    }

    func defaultContainerIdentifier() -> String {
        store.defaultContainerIdentifier()
    }

    func containers() throws -> [VCardContainerDescriptor] {
        try store.containers(matching: nil).map {
            VCardContainerDescriptor(identifier: $0.identifier, name: $0.name, type: $0.type)
        }
    }

    func groups(inContainerWithIdentifier containerIdentifier: String) throws -> [CNGroup] {
        let predicate = CNGroup.predicateForGroupsInContainer(withIdentifier: containerIdentifier)
        return try store.groups(matching: predicate)
    }

    func createGroup(named name: String, inContainerWithIdentifier containerIdentifier: String?) throws -> CNGroup {
        try autoreleasepool {
            let newGroup = CNMutableGroup()
            newGroup.name = name
            let createRequest = CNSaveRequest()
            createRequest.add(newGroup, toContainerWithIdentifier: containerIdentifier)
            try store.execute(createRequest)

            if let containerIdentifier,
               let created = try groups(inContainerWithIdentifier: containerIdentifier).first(where: {
                   $0.identifier == newGroup.identifier || $0.name == name
               })
            {
                return created
            }

            let fallbackDefaultID = defaultContainerIdentifier()
            if fallbackDefaultID.isEmpty == false,
               let created = try? groups(inContainerWithIdentifier: fallbackDefaultID).first(where: {
                   $0.identifier == newGroup.identifier || $0.name == name
               })
            {
                return created
            }

            return newGroup.copy() as? CNGroup ?? newGroup
        }
    }

    func addContacts(
        _ contacts: [CNContact],
        toContainerWithIdentifier containerIdentifier: String?,
        group: CNGroup?
    ) throws {
        guard contacts.isEmpty == false else { return }

        try autoreleasepool {
            let saveRequest = CNSaveRequest()
            for contact in contacts {
                let mutableContact = contact.makeMutableCopy()
                saveRequest.add(mutableContact, toContainerWithIdentifier: containerIdentifier)
                if let group {
                    saveRequest.addMember(mutableContact, to: group)
                }
            }
            try store.execute(saveRequest)
        }
    }

    func enumerateContacts(
        keysToFetch: [CNKeyDescriptor],
        usingBlock block: (CNContact) -> Void
    ) throws {
        let request = CNContactFetchRequest(keysToFetch: keysToFetch)
        try store.enumerateContacts(with: request) { contact, _ in
            block(contact)
        }
    }

    func unifiedContacts(
        inGroupWithIdentifier groupIdentifier: String,
        keysToFetch: [CNKeyDescriptor]
    ) throws -> [CNContact] {
        let predicate = CNContact.predicateForContactsInGroup(withIdentifier: groupIdentifier)
        return try store.unifiedContacts(matching: predicate, keysToFetch: keysToFetch)
    }

    func deleteContacts(_ contacts: [CNContact], andGroup group: CNGroup?) throws {
        try autoreleasepool {
            let saveRequest = CNSaveRequest()
            for contact in contacts {
                saveRequest.delete(contact.makeMutableCopy())
            }
            if let group {
                saveRequest.delete(group.makeMutableCopy())
            }
            try store.execute(saveRequest)
        }
    }
}

actor VCardImportService {
    static let groupName = "StevePinyin vCards"

    private struct ResolvedDestination {
        let containerIdentifier: String?
        let group: CNGroup?
    }

    private let store: any VCardContactStoring
    private let session: URLSession

    init(
        store: any VCardContactStoring = SystemVCardContactStore(),
        session: URLSession = .shared
    ) {
        self.store = store
        self.session = session
    }

    func authorizationStatus() -> CNAuthorizationStatus {
        store.authorizationStatus()
    }

    func requestAccess() async throws -> Bool {
        try await store.requestAccess()
    }

    func downloadData(from urls: [URL], timeoutPerAttempt: TimeInterval = 8) async throws -> Data {
        guard let firstURL = urls.first else {
            throw URLError(.badURL)
        }

        var lastError: Error?
        for url in urls {
            try Task.checkCancellation()
            do {
                return try await downloadData(from: url, timeoutInterval: timeoutPerAttempt)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lastError = error
            }
        }

        throw lastError ?? URLError(.cannotLoadFromNetwork, userInfo: [NSURLErrorFailingURLErrorKey: firstURL])
    }

    func downloadData(from url: URL, timeoutInterval: TimeInterval = 30) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = timeoutInterval
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw VCardImportError.invalidServerResponse
        }

        guard (200 ... 299).contains(httpResponse.statusCode) else {
            throw VCardImportError.serverStatusCode(httpResponse.statusCode)
        }

        guard !data.isEmpty else {
            throw VCardImportError.emptyData
        }

        return data
    }

    static func bundledChinaYellowPagesData(bundle: Bundle = .main) -> Data? {
        let candidateURL = bundle.url(forResource: "ChinaYellowPages", withExtension: "vcf")
            ?? bundle.url(forResource: "ChinaYellowPages", withExtension: "vcf", subdirectory: "Resources")
        guard let url = candidateURL,
              let data = try? Data(contentsOf: url),
              data.isEmpty == false else {
            return nil
        }
        return data
    }

    func importContacts(from data: Data) async throws -> [CNContact] {
        try await importContactsDetailed(from: data).contacts
    }

    func importContactsDetailed(from data: Data) async throws -> VCardImportOutcome {
        try await PerformanceMonitor.shared.trackVCardImport(
            source: String(format: String(localized: "perf_source_vcard_data"), data.count)
        ) {
            try await performImport(from: data, batchSize: 15, progressHandler: nil)
        }
    }

    func importContactsWithProgress(
        from data: Data,
        progressHandler: @escaping @MainActor (Int, Int) -> Void
    ) async throws -> [CNContact] {
        try await importContactsDetailedWithProgress(from: data, progressHandler: progressHandler).contacts
    }

    func importContactsDetailedWithProgress(
        from data: Data,
        progressHandler: @escaping @MainActor (Int, Int) -> Void
    ) async throws -> VCardImportOutcome {
        try await PerformanceMonitor.shared.trackVCardImport(
            source: String(format: String(localized: "perf_source_vcard_batch"), data.count)
        ) {
            try await performImport(from: data, batchSize: 15, progressHandler: progressHandler)
        }
    }

    func importContacts(fromFileURL fileURL: URL) async throws -> [CNContact] {
        try await importContactsDetailed(fromFileURL: fileURL).contacts
    }

    func importContactsDetailed(fromFileURL fileURL: URL) async throws -> VCardImportOutcome {
        let hasSecurityScope = fileURL.startAccessingSecurityScopedResource()
        defer {
            if hasSecurityScope {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }
        let data = try Data(contentsOf: fileURL)
        guard !data.isEmpty else {
            throw VCardImportError.emptyFile
        }
        return try await importContactsDetailed(from: data)
    }

    func deleteEmptyNameContacts() throws -> Int {
        try ensureAuthorized()

        let keysToFetch = [
            CNContactGivenNameKey,
            CNContactFamilyNameKey,
            CNContactOrganizationNameKey,
            CNContactPhoneNumbersKey,
            CNContactUrlAddressesKey,
        ] as [CNKeyDescriptor]

        var contactsToDelete: [CNContact] = []

        try store.enumerateContacts(keysToFetch: keysToFetch) { contact in
            let hasEmptyName = contact.givenName.isEmpty && contact.familyName.isEmpty
            var conditionCount = 0

            if !contact.organizationName.isEmpty { conditionCount += 1 }
            if !contact.phoneNumbers.isEmpty { conditionCount += 1 }
            if !contact.urlAddresses.isEmpty { conditionCount += 1 }

            if hasEmptyName && conditionCount >= 2 {
                contactsToDelete.append(contact)
            }
        }

        guard !contactsToDelete.isEmpty else {
            return 0
        }

        do {
            try store.deleteContacts(contactsToDelete, andGroup: nil)
            return contactsToDelete.count
        } catch {
            guard Self.isContainerWriteRestriction(error) else {
                throw error
            }

            var deletedCount = 0
            var lastError: Error?
            for contact in contactsToDelete {
                do {
                    try store.deleteContacts([contact], andGroup: nil)
                    deletedCount += 1
                } catch {
                    lastError = error
                }
            }

            if deletedCount == 0, let lastError {
                throw lastError
            }
            return deletedCount
        }
    }

    func deleteVCardGroup() throws -> (groupDeleted: Bool, contactsDeleted: Int) {
        try ensureAuthorized()

        let matchingGroups = try findAllVCardGroups()
        guard matchingGroups.isEmpty == false else {
            return (false, 0)
        }

        let keysToFetch = [CNContactIdentifierKey] as [CNKeyDescriptor]
        var totalContactsDeleted = 0
        var deletedAnyGroup = false
        var lastRestrictionError: Error?

        for group in matchingGroups {
            let members = try store.unifiedContacts(inGroupWithIdentifier: group.identifier, keysToFetch: keysToFetch)
            do {
                try store.deleteContacts(members, andGroup: group)
                deletedAnyGroup = true
                totalContactsDeleted += members.count
            } catch {
                if Self.isContainerWriteRestriction(error) {
                    lastRestrictionError = error
                    continue
                }
                throw error
            }
        }

        if deletedAnyGroup {
            return (true, totalContactsDeleted)
        }

        if let lastRestrictionError {
            throw VCardImportError.noWritableContainer(lastRestrictionError)
        }

        return (false, 0)
    }

    private func performImport(
        from data: Data,
        batchSize: Int,
        progressHandler: (@MainActor (Int, Int) -> Void)?
    ) async throws -> VCardImportOutcome {
        guard !data.isEmpty else {
            throw VCardImportError.emptyData
        }

        try ensureAuthorized()

        let contacts: [CNContact] = try autoreleasepool {
            try CNContactVCardSerialization.contacts(with: data)
        }
        guard !contacts.isEmpty else {
            throw VCardImportError.noContacts
        }

        let totalCount = contacts.count
        let firstBatchEnd = min(batchSize, totalCount)
        let firstBatch = Array(contacts[0 ..< firstBatchEnd])
        var throttler = ProgressThrottler(interval: .milliseconds(80))

        if let progressHandler {
            await progressHandler(0, totalCount)
        }

        try Task.checkCancellation()
        let (destination, savedFirstBatch) = try saveFirstBatchResolvingWritableDestination(firstBatch)

        var importedContacts: [CNContact] = []
        importedContacts.reserveCapacity(totalCount)
        importedContacts.append(contentsOf: savedFirstBatch)

        if let progressHandler, throttler.shouldEmit(force: firstBatchEnd == totalCount) {
            await progressHandler(firstBatchEnd, totalCount)
        }

        var activeGroup = destination.group

        if firstBatchEnd < totalCount {
            for batchStart in stride(from: firstBatchEnd, to: totalCount, by: batchSize) {
                try Task.checkCancellation()
                let batchEnd = min(batchStart + batchSize, totalCount)
                let batch = Array(contacts[batchStart ..< batchEnd])

                do {
                    let savedBatch = try saveBatchBestEffort(
                        batch,
                        toContainerWithIdentifier: destination.containerIdentifier,
                        group: activeGroup
                    )
                    importedContacts.append(contentsOf: savedBatch)
                } catch {
                    if activeGroup != nil {
                        activeGroup = nil
                        let savedBatch = try saveBatchBestEffort(
                            batch,
                            toContainerWithIdentifier: destination.containerIdentifier,
                            group: nil
                        )
                        importedContacts.append(contentsOf: savedBatch)
                    } else {
                        throw error
                    }
                }

                if let progressHandler, throttler.shouldEmit(force: batchEnd == totalCount) {
                    await progressHandler(batchEnd, totalCount)
                }
            }
        }

        return VCardImportOutcome(
            contacts: importedContacts,
            importedToGroup: destination.group != nil && activeGroup != nil,
            targetContainerIdentifier: destination.containerIdentifier
        )
    }

    /// Resolves a writable container (preferring one that supports the vCard group) and commits the first batch.
    /// Handles read-only containers (CNError 207), accounts that forbid CNGroup writes (Exchange / Gmail CardDAV /
    /// iOS 18+ limited Contacts access), and transient batch failures by falling back across containers,
    /// ungrouped writes, and per-contact best-effort saves.
    private func saveFirstBatchResolvingWritableDestination(
        _ firstBatch: [CNContact]
    ) throws -> (destination: ResolvedDestination, savedContacts: [CNContact]) {
        let candidates = prioritizedContainerIdentifiers()
        var lastRestrictionError: Error?
        var lastOtherError: Error?

        // Phase 1: Try to save contacts into a writable container that supports the "StevePinyin vCards" group.
        for containerID in candidates {
            var newlyCreatedGroup: CNGroup?
            do {
                let (group, createdNew) = try resolveOrCreateVCardGroup(inContainerWithIdentifier: containerID)
                if createdNew {
                    newlyCreatedGroup = group
                }
                let saved = try saveBatchBestEffort(
                    firstBatch,
                    toContainerWithIdentifier: containerID,
                    group: group
                )
                return (ResolvedDestination(containerIdentifier: containerID, group: group), saved)
            } catch {
                if let newlyCreatedGroup {
                    try? store.deleteContacts([], andGroup: newlyCreatedGroup)
                }
                if Self.isContainerWriteRestriction(error) {
                    lastRestrictionError = error
                } else {
                    lastOtherError = error
                }
                continue
            }
        }

        // Phase 2: Some accounts (Exchange / Gmail CardDAV) or limited Contacts access reject CNGroup creation
        // even when adding contacts directly is permitted. Fall back to writing contacts without a group.
        var ungroupedCandidates = candidates
        if ungroupedCandidates.contains(where: { $0 == nil }) == false {
            ungroupedCandidates.append(nil)
        }

        for containerID in ungroupedCandidates {
            do {
                let saved = try saveBatchBestEffort(
                    firstBatch,
                    toContainerWithIdentifier: containerID,
                    group: nil
                )
                return (ResolvedDestination(containerIdentifier: containerID, group: nil), saved)
            } catch {
                if Self.isContainerWriteRestriction(error) {
                    lastRestrictionError = error
                } else {
                    lastOtherError = error
                }
                continue
            }
        }

        if let lastRestrictionError {
            throw VCardImportError.noWritableContainer(lastRestrictionError)
        }
        if let lastOtherError {
            if Self.isLimitedOrAuthorizationFailure(lastOtherError, status: store.authorizationStatus()) {
                throw VCardImportError.noWritableContainer(lastOtherError)
            }
            throw lastOtherError
        }
        throw VCardImportError.noWritableContainer(nil)
    }

    private func saveBatchBestEffort(
        _ batch: [CNContact],
        toContainerWithIdentifier containerIdentifier: String?,
        group: CNGroup?
    ) throws -> [CNContact] {
        do {
            try store.addContacts(
                batch,
                toContainerWithIdentifier: containerIdentifier,
                group: group
            )
            return batch
        } catch {
            guard batch.count > 1, !Self.isContainerWriteRestriction(error) else {
                throw error
            }

            var saved: [CNContact] = []
            saved.reserveCapacity(batch.count)
            var lastError: Error = error

            for contact in batch {
                do {
                    try store.addContacts(
                        [contact],
                        toContainerWithIdentifier: containerIdentifier,
                        group: group
                    )
                    saved.append(contact)
                } catch {
                    lastError = error
                    if Self.isContainerWriteRestriction(error) && saved.isEmpty {
                        throw error
                    }
                }
            }

            if saved.isEmpty {
                throw lastError
            }
            return saved
        }
    }

    private func prioritizedContainerIdentifiers() -> [String?] {
        let defaultID = store.defaultContainerIdentifier().trimmingCharacters(in: .whitespacesAndNewlines)
        let allContainers = (try? store.containers()) ?? []

        var ordered: [String?] = []
        var seen = Set<String>()

        func appendIfNew(_ identifier: String) {
            guard identifier.isEmpty == false, seen.insert(identifier).inserted else { return }
            ordered.append(identifier)
        }

        // 1. Default container first so standard iCloud / On My iPhone setups behave as expected.
        if defaultID.isEmpty == false {
            appendIfNew(defaultID)
        }

        // 2. Remaining containers sorted by likelihood of supporting both contacts and CNGroup writes.
        let sortedOthers = allContainers
            .filter { $0.identifier != defaultID }
            .sorted { lhs, rhs in
                containerPriority(lhs) < containerPriority(rhs)
            }

        for container in sortedOthers {
            appendIfNew(container.identifier)
        }

        // 3. Fallback to nil (system default) when container enumeration returns nothing (e.g. limited access).
        if ordered.isEmpty {
            ordered.append(nil)
        }

        return ordered
    }

    private func containerPriority(_ container: VCardContainerDescriptor) -> Int {
        switch container.type {
        case .cardDAV:
            let lowerName = container.name.lowercased()
            if lowerName == "card" || lowerName.contains("icloud") {
                return 0
            }
            return 2
        case .local:
            return 1
        case .exchange:
            return 3
        case .unassigned:
            return 4
        @unknown default:
            return 5
        }
    }

    private func resolveOrCreateVCardGroup(
        inContainerWithIdentifier containerIdentifier: String?
    ) throws -> (group: CNGroup, createdNew: Bool) {
        if let containerIdentifier {
            let existingGroups = (try? store.groups(inContainerWithIdentifier: containerIdentifier)) ?? []
            if let existing = existingGroups.first(where: { $0.name == Self.groupName }) {
                return (existing, false)
            }
        }

        let created = try store.createGroup(named: Self.groupName, inContainerWithIdentifier: containerIdentifier)
        return (created, true)
    }

    private func findAllVCardGroups() throws -> [CNGroup] {
        let containers = try store.containers()
        var found: [CNGroup] = []
        for container in containers {
            let groups = try store.groups(inContainerWithIdentifier: container.identifier)
            found.append(contentsOf: groups.filter { $0.name == Self.groupName })
        }
        return found
    }

    private func ensureAuthorized() throws {
        guard store.authorizationStatus().allowsContactDataAccess else {
            throw VCardImportError.permissionDenied
        }
    }

    static func isContainerWriteRestriction(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == CNErrorDomain,
           let code = CNError.Code(rawValue: nsError.code)
        {
            switch code {
            case .parentContainerNotWritable,
                 .recordNotWritable,
                 .noAccessableWritableContainers,
                 .policyViolation,
                 .containmentScope,
                 .featureNotAvailable:
                return true
            default:
                break
            }
        }

        let description = nsError.localizedDescription.lowercased()
        if description.contains("read-only") || description.contains("read only") {
            return true
        }

        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? Error {
            return isContainerWriteRestriction(underlying)
        }

        return false
    }

    private static func isLimitedOrAuthorizationFailure(_ error: Error, status: CNAuthorizationStatus) -> Bool {
        if #available(iOS 18.0, *), status == .limited {
            return true
        }
        let nsError = error as NSError
        if nsError.domain == CNErrorDomain,
           nsError.code == CNError.Code.authorizationDenied.rawValue
        {
            return true
        }
        return false
    }
}
