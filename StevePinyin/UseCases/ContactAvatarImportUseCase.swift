import Contacts

struct AvatarImportProgress {
    let contactName: String
    let currentIndex: Int
    let totalCount: Int
    let progress: Double
}

struct AvatarImportResult {
    let successCount: Int
    let failureCount: Int
    let errors: [String]
}

final class ContactAvatarImportUseCase {
    // Keep image-bearing CNSaveRequest payloads and in-memory contact chunks small to avoid
    // contactsd XPC failures or jetsam OOM spikes on large address books.
    private static let writeBatchSize = 5
    private static let fetchChunkSize = 20
    private static let maxConcurrentDownloads = 4
    private static let maxCachedIconBytes = 16 * 1024 * 1024

    private struct PendingImportUpdate {
        let contactName: String
        let contact: CNMutableContact
    }

    private struct ImportBatchOutcome {
        let contactName: String
        let error: Error?
    }

    private struct ResolvedIconData: Sendable {
        let icon: Icon
        let result: Result<Data, Error>
    }

    private let contactService: any ContactServing
    private let imageDataResolver: any AvatarImageDataResolving
    private let delayNanoseconds: UInt64
    private let contactKeys: [CNKeyDescriptor] = [
        CNContactIdentifierKey as CNKeyDescriptor,
        CNContactGivenNameKey as CNKeyDescriptor,
        CNContactFamilyNameKey as CNKeyDescriptor,
        CNContactImageDataKey as CNKeyDescriptor,
        CNContactImageDataAvailableKey as CNKeyDescriptor,
        CNContactThumbnailImageDataKey as CNKeyDescriptor,
        CNContactOrganizationNameKey as CNKeyDescriptor,
    ]

    init(
        contactService: any ContactServing = ContactService.shared,
        imageDataResolver: any AvatarImageDataResolving = AvatarImageDataResolverUseCase(),
        delayNanoseconds: UInt64 = 0
    ) {
        self.contactService = contactService
        self.imageDataResolver = imageDataResolver
        self.delayNanoseconds = delayNanoseconds
    }

    func importAvatars(
        matches: [(CNContact, Icon)],
        progressHandler: @escaping @MainActor (AvatarImportProgress) -> Void
    ) async -> AvatarImportResult {
        guard !matches.isEmpty else {
            return AvatarImportResult(successCount: 0, failureCount: 0, errors: [])
        }

        return await PerformanceMonitor.shared.trackBatchImport(contactCount: matches.count) {
            await performImportAvatars(
                matches: matches,
                progressHandler: progressHandler
            )
        }
    }

    private func performImportAvatars(
        matches: [(CNContact, Icon)],
        progressHandler: @escaping @MainActor (AvatarImportProgress) -> Void
    ) async -> AvatarImportResult {
        // Deduplicate by contact identifier so a single CNSaveRequest never updates the same contact twice.
        var seenIdentifiers = Set<String>()
        let uniqueMatches = matches.filter { contact, _ in
            seenIdentifiers.insert(contact.stableIdentifier).inserted
        }
        guard uniqueMatches.isEmpty == false else {
            return AvatarImportResult(successCount: 0, failureCount: 0, errors: [])
        }

        let totalMatches = uniqueMatches.count
        var successCount = 0
        var failureCount = 0
        var errors: [String] = []
        var pendingUpdates: [PendingImportUpdate] = []
        var throttler = ProgressThrottler(interval: .milliseconds(80))
        var processedIndex = 0

        // Bounded per-run icon cache avoids re-downloading shared icons while capping RAM.
        let runImageCache = NSCache<NSString, NSData>()
        runImageCache.totalCostLimit = Self.maxCachedIconBytes
        var failedIcons: [Icon: Error] = [:]

        func cacheKey(for icon: Icon) -> NSString {
            "\(icon.url)|\(icon.name)" as NSString
        }

        func flushPendingUpdates() async {
            let outcomes = await executeBestEffortUpdateBatch(&pendingUpdates)

            for outcome in outcomes {
                if let error = outcome.error {
                    failureCount += 1
                    errors.append(String(
                        format: NSLocalizedString("Failed to process contact %@: %@", comment: ""),
                        outcome.contactName,
                        error.localizedDescription
                    ))
                } else {
                    successCount += 1
                    if delayNanoseconds > 0 {
                        try? await Task.sleep(nanoseconds: delayNanoseconds)
                    }
                }
            }
        }

        for chunk in uniqueMatches.chunked(into: Self.fetchChunkSize) {
            if Task.isCancelled { break }

            let chunkIconsToFetch = Array(Set(chunk.map(\.1))).filter { icon in
                runImageCache.object(forKey: cacheKey(for: icon)) == nil && failedIcons[icon] == nil
            }
            if chunkIconsToFetch.isEmpty == false {
                let resolvedChunkIcons = await resolveImageData(for: chunkIconsToFetch)
                for (icon, result) in resolvedChunkIcons {
                    switch result {
                    case .success(let data):
                        runImageCache.setObject(data as NSData, forKey: cacheKey(for: icon), cost: max(data.count, 1))
                    case .failure(let error):
                        failedIcons[icon] = error
                    }
                }
            }

            let contactResultsByIdentifier = await resolveContacts(for: chunk.map(\.0))

            for (contact, icon) in chunk {
                if Task.isCancelled { break }
                processedIndex += 1
                let contactName = Self.getContactDisplayName(contact)
                let isLast = (processedIndex == totalMatches)
                if throttler.shouldEmit(force: isLast) {
                    let progress = AvatarImportProgress(
                        contactName: contactName,
                        currentIndex: processedIndex,
                        totalCount: totalMatches,
                        progress: Double(processedIndex) / Double(totalMatches)
                    )
                    await progressHandler(progress)
                }

                do {
                    let fullContact = try contactResultsByIdentifier[contact.stableIdentifier]?.get()
                        ?? {
                            throw NSError(
                                domain: "AvatarError",
                                code: 6,
                                userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Contact data could not be loaded", comment: "")]
                            )
                        }()

                    let imageData: Data
                    if let cached = runImageCache.object(forKey: cacheKey(for: icon)) as Data? {
                        imageData = cached
                    } else if let failedError = failedIcons[icon] {
                        throw failedError
                    } else {
                        let fetched = try await imageDataResolver.imageData(for: icon)
                        runImageCache.setObject(fetched as NSData, forKey: cacheKey(for: icon), cost: max(fetched.count, 1))
                        imageData = fetched
                    }

                    guard !imageData.isEmpty else {
                        failureCount += 1
                        errors.append(String(format: NSLocalizedString("Could not get valid image data: %@", comment: ""), contactName))
                        continue
                    }

                    let mutableContact: CNMutableContact = autoreleasepool {
                        let copy = fullContact.makeMutableCopy()
                        copy.imageData = imageData
                        return copy
                    }
                    pendingUpdates.append(.init(contactName: contactName, contact: mutableContact))

                    if pendingUpdates.count == Self.writeBatchSize {
                        await flushPendingUpdates()
                    }
                } catch {
                    failureCount += 1
                    errors.append(String(format: NSLocalizedString("Failed to process contact %@: %@", comment: ""), contactName, error.localizedDescription))
                }
            }

            await flushPendingUpdates()
        }

        await flushPendingUpdates()

        return AvatarImportResult(
            successCount: successCount,
            failureCount: failureCount,
            errors: errors
        )
    }

    static func getContactDisplayName(_ contact: CNContact) -> String {
        let name = [contact.safeGivenName, contact.safeFamilyName]
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        let hasOrganization = contact.safeOrganizationName.isEmpty == false

        if hasOrganization {
            return contact.safeOrganizationName
        } else if !name.isEmpty {
            return name
        } else {
            return NSLocalizedString("Unknown Contact", comment: "")
        }
    }

    private func resolveContacts(for contacts: [CNContact]) async -> [String: Result<CNContact, Error>] {
        let identifiers = Array(Set(contacts.map(\.stableIdentifier)))
        guard identifiers.isEmpty == false else { return [:] }

        do {
            let fetchedContacts = try await contactService.fetchUnifiedContacts(
                identifiers: identifiers,
                keys: contactKeys
            )
            var results = identifiers.reduce(into: [String: Result<CNContact, Error>]()) { partialResult, identifier in
                if let contact = fetchedContacts[identifier] {
                    partialResult[identifier] = .success(contact)
                }
            }

            let missingIdentifiers = identifiers.filter { results[$0] == nil }
            if missingIdentifiers.isEmpty {
                return results
            }

            for identifier in missingIdentifiers {
                do {
                    let contact = try await contactService.fetchUnifiedContact(
                        identifier: identifier,
                        keys: contactKeys
                    )
                    results[identifier] = .success(contact)
                } catch {
                    results[identifier] = .failure(error)
                }
            }

            return results
        } catch {
            var results: [String: Result<CNContact, Error>] = [:]

            for identifier in identifiers {
                do {
                    let contact = try await contactService.fetchUnifiedContact(
                        identifier: identifier,
                        keys: contactKeys
                    )
                    results[identifier] = .success(contact)
                } catch {
                    results[identifier] = .failure(error)
                }
            }

            return results
        }
    }

    private func executeBestEffortUpdateBatch(
        _ pendingBatch: inout [PendingImportUpdate]
    ) async -> [ImportBatchOutcome] {
        guard pendingBatch.isEmpty == false else { return [] }

        let batch = pendingBatch
        pendingBatch.removeAll(keepingCapacity: true)

        do {
            try await contactService.updateContacts(batch.map(\.contact))
            return batch.map { ImportBatchOutcome(contactName: $0.contactName, error: nil) }
        } catch {
            var outcomes: [ImportBatchOutcome] = []
            outcomes.reserveCapacity(batch.count)

            for item in batch {
                do {
                    try await contactService.updateContact(item.contact)
                    outcomes.append(ImportBatchOutcome(contactName: item.contactName, error: nil))
                } catch {
                    outcomes.append(ImportBatchOutcome(contactName: item.contactName, error: error))
                }
            }

            return outcomes
        }
    }

    private func resolveImageData(for icons: [Icon]) async -> [Icon: Result<Data, Error>] {
        let uniqueIcons = Array(Set(icons))
        guard uniqueIcons.isEmpty == false else { return [:] }

        let resolver = imageDataResolver

        // Work around Swift 6.3/6.4 LLVM DSE miscompilation (swiftlang/swift#92698, #93208)
        // where TaskGroup children returning a tuple from do/catch lose their result and can
        // crash in swift::AsyncTask::completeFuture -> __cxa_pure_virtual under -O.
        return await withTaskGroup(of: ResolvedIconData.self) { group in
            var nextIndex = 0
            let initialBatchCount = min(Self.maxConcurrentDownloads, uniqueIcons.count)

            while nextIndex < initialBatchCount {
                let icon = uniqueIcons[nextIndex]
                nextIndex += 1
                group.addTask {
                    await Self.fetchIconData(for: icon, using: resolver)
                }
            }

            var resolvedData: [Icon: Result<Data, Error>] = [:]
            resolvedData.reserveCapacity(uniqueIcons.count)

            for await item in group {
                resolvedData[item.icon] = item.result
                if nextIndex < uniqueIcons.count, Task.isCancelled == false {
                    let nextIcon = uniqueIcons[nextIndex]
                    nextIndex += 1
                    group.addTask {
                        await Self.fetchIconData(for: nextIcon, using: resolver)
                    }
                }
            }
            return resolvedData
        }
    }

    private static func fetchIconData(
        for icon: Icon,
        using resolver: any AvatarImageDataResolving
    ) async -> ResolvedIconData {
        let result: Result<Data, Error>
        do {
            let data = try await resolver.imageData(for: icon)
            result = .success(data)
        } catch {
            result = .failure(error)
        }
        return ResolvedIconData(icon: icon, result: result)
    }
}
