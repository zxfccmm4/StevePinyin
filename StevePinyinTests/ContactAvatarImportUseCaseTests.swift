import Foundation
import Testing
@preconcurrency import Contacts
@testable import StevePinyin

private enum ContactAvatarImportTestError: Error {
    case resolveFailed
    case batchFetchFailed
    case batchUpdateFailed
}

@Suite(.serialized)
struct ContactAvatarImportUseCaseTests {
    @Test("Empty matches return an empty import result")
    func emptyMatchesReturnEmptyResult() async {
        let sut = ContactAvatarImportUseCase(
            contactService: MockContactService(),
            imageDataResolver: MockAvatarImageDataResolver(result: .success(Data([0x01]))),
            delayNanoseconds: 0
        )

        let result = await sut.importAvatars(matches: []) { _ in }

        #expect(result.successCount == 0)
        #expect(result.failureCount == 0)
        #expect(result.errors.isEmpty)
    }

    @Test("Successful import updates the fetched contact image data")
    func successfulImportUpdatesContact() async throws {
        let storedContact = ContactFixtures.makeContact(familyName: "张", givenName: "三")
        let icon = Icon(name: "avatar", url: "https://example.com/avatar.png")
        let imageData = Data([0x01, 0x02, 0x03])
        let mockService = MockContactService(
            unifiedContacts: [storedContact.stableIdentifier: storedContact]
        )
        let resolver = MockAvatarImageDataResolver(result: .success(imageData))
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )
        var progressUpdates: [AvatarImportProgress] = []

        let result = await sut.importAvatars(matches: [(storedContact, icon)]) { progress in
            progressUpdates.append(progress)
        }

        #expect(result.successCount == 1)
        #expect(result.failureCount == 0)
        #expect(result.errors.isEmpty)
        #expect(progressUpdates.count == 1)
        #expect(progressUpdates.first?.currentIndex == 1)
        #expect(progressUpdates.first?.contactName == "三 张")

        let updatedContacts = await mockService.updatedContactsSnapshot()
        let updatedContact = try #require(updatedContacts.first)
        #expect(updatedContact.imageData == imageData)
        #expect(await mockService.unifiedContactsFetchCountSnapshot() == 1)
        #expect(await mockService.unifiedContactFetchCountSnapshot() == 0)

        let requestedIcons = await resolver.requestedIconsSnapshot()
        #expect(requestedIcons == [icon])
    }

    @Test("Resolver failures are collected as import errors")
    func resolverFailuresAreCollected() async {
        let storedContact = ContactFixtures.makeContact(familyName: "张", givenName: "三")
        let mockService = MockContactService(
            unifiedContacts: [storedContact.stableIdentifier: storedContact]
        )
        let resolver = MockAvatarImageDataResolver(result: .failure(ContactAvatarImportTestError.resolveFailed))
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )

        let result = await sut.importAvatars(
            matches: [(storedContact, Icon(name: "avatar", url: "https://example.com/avatar.png"))]
        ) { _ in }

        #expect(result.successCount == 0)
        #expect(result.failureCount == 1)
        #expect(result.errors.count == 1)

        let updatedContacts = await mockService.updatedContactsSnapshot()
        #expect(updatedContacts.isEmpty)
    }

    @Test("Duplicate icons are resolved once per import batch")
    func duplicateIconsAreResolvedOncePerImportBatch() async throws {
        let firstContact = ContactFixtures.makeContact(familyName: "张", givenName: "三")
        let secondContact = ContactFixtures.makeContact(familyName: "李", givenName: "四")
        let sharedIcon = Icon(name: "avatar", url: "https://example.com/avatar.png")
        let imageData = Data([0x0A, 0x0B, 0x0C])
        let mockService = MockContactService(
            unifiedContacts: [
                firstContact.stableIdentifier: firstContact,
                secondContact.stableIdentifier: secondContact,
            ]
        )
        let resolver = MockAvatarImageDataResolver(result: .success(imageData))
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )

        let result = await sut.importAvatars(
            matches: [
                (firstContact, sharedIcon),
                (secondContact, sharedIcon),
            ]
        ) { _ in }

        #expect(result.successCount == 2)
        #expect(result.failureCount == 0)

        let updatedContacts = await mockService.updatedContactsSnapshot()
        #expect(updatedContacts.count == 2)
        #expect(updatedContacts.allSatisfy { $0.imageData == imageData })
        #expect(await mockService.unifiedContactsFetchCountSnapshot() == 1)
        #expect(await mockService.unifiedContactFetchCountSnapshot() == 0)

        let requestedIcons = await resolver.requestedIconsSnapshot()
        #expect(requestedIcons == [sharedIcon])
    }

    @Test("Import falls back to single-contact saves when batch save fails")
    func importFallsBackToSingleUpdatesWhenBatchWriteFails() async {
        let firstContact = ContactFixtures.makeContact(familyName: "张", givenName: "三")
        let secondContact = ContactFixtures.makeContact(familyName: "李", givenName: "四")
        let sharedIcon = Icon(name: "avatar", url: "https://example.com/avatar.png")
        let imageData = Data([0x0A, 0x0B, 0x0C])
        let mockService = MockContactService(
            unifiedContacts: [
                firstContact.stableIdentifier: firstContact,
                secondContact.stableIdentifier: secondContact,
            ],
            batchUpdateError: ContactAvatarImportTestError.batchUpdateFailed
        )
        let resolver = MockAvatarImageDataResolver(result: .success(imageData))
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )

        let result = await sut.importAvatars(
            matches: [
                (firstContact, sharedIcon),
                (secondContact, sharedIcon),
            ]
        ) { _ in }

        #expect(result.successCount == 2)
        #expect(result.failureCount == 0)

        let updatedContacts = await mockService.updatedContactsSnapshot()
        #expect(updatedContacts.count == 2)
        #expect(updatedContacts.allSatisfy { $0.imageData == imageData })
        #expect(await mockService.unifiedContactsFetchCountSnapshot() == 1)
        #expect(await mockService.unifiedContactFetchCountSnapshot() == 0)
    }

    @Test("Import falls back to per-contact fetches when batch contact lookup fails")
    func importFallsBackToSingleFetchesWhenBatchLookupFails() async {
        let firstContact = ContactFixtures.makeContact(familyName: "张", givenName: "三")
        let secondContact = ContactFixtures.makeContact(familyName: "李", givenName: "四")
        let sharedIcon = Icon(name: "avatar", url: "https://example.com/avatar.png")
        let imageData = Data([0x0A, 0x0B, 0x0C])
        let mockService = MockContactService(
            unifiedContacts: [
                firstContact.stableIdentifier: firstContact,
                secondContact.stableIdentifier: secondContact,
            ],
            batchFetchError: ContactAvatarImportTestError.batchFetchFailed
        )
        let resolver = MockAvatarImageDataResolver(result: .success(imageData))
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )

        let result = await sut.importAvatars(
            matches: [
                (firstContact, sharedIcon),
                (secondContact, sharedIcon),
            ]
        ) { _ in }

        #expect(result.successCount == 2)
        #expect(result.failureCount == 0)
        #expect(await mockService.unifiedContactsFetchCountSnapshot() == 1)
        #expect(await mockService.unifiedContactFetchCountSnapshot() == 2)
    }

    @Test("Duplicate contact entries in matches are deduplicated before saving")
    func duplicateContactsAreDeduplicatedBeforeSaving() async {
        let contact = ContactFixtures.makeContact(familyName: "王", givenName: "五")
        let iconA = Icon(name: "a", url: "https://example.com/a.png")
        let iconB = Icon(name: "b", url: "https://example.com/b.png")
        let imageData = Data([0x01, 0x02, 0x03])
        let mockService = MockContactService(
            unifiedContacts: [contact.stableIdentifier: contact]
        )
        let resolver = MockAvatarImageDataResolver(result: .success(imageData))
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )

        let result = await sut.importAvatars(matches: [(contact, iconA), (contact, iconB)]) { _ in }

        #expect(result.successCount == 1)
        #expect(result.failureCount == 0)
        #expect(await mockService.updatedContactsSnapshot().count == 1)
    }

    @Test("Large avatar imports fetch contacts in bounded streaming chunks and reuse shared icons")
    func largeImportFetchesInBoundedChunksAndReusesSharedIcons() async {
        let contacts = (1 ... 25).map { idx in
            ContactFixtures.makeContact(familyName: "测", givenName: "试\(idx)")
        }
        let sharedIcon = Icon(name: "shared", url: "https://example.com/shared.png")
        let imageData = Data([0x11, 0x22, 0x33])
        let contactsByID = Dictionary(
            contacts.map { ($0.stableIdentifier, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let mockService = MockContactService(unifiedContacts: contactsByID)
        let resolver = MockAvatarImageDataResolver(result: .success(imageData))
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )

        let result = await sut.importAvatars(matches: contacts.map { ($0, sharedIcon) }) { _ in }

        #expect(result.successCount == 25)
        #expect(result.failureCount == 0)
        #expect(await mockService.unifiedContactsFetchCountSnapshot() == 2)
        #expect(await resolver.requestedIconsSnapshot() == [sharedIcon])
    }

    @Test("normalizeAvatarImageData rejects invalid bytes instead of forwarding raw corrupt payload")
    func normalizeAvatarImageDataRejectsCorruptData() {
        let garbage = Data("not-an-image".utf8)
        #expect(throws: Error.self) {
            _ = try AvatarImageDataResolverUseCase.normalizeAvatarImageData(garbage)
        }
    }

    @Test("Concurrent delayed multi-icon imports resolve each icon once and preserve exact per-contact payloads")
    func concurrentDelayedMultiIconImportsPreservePayloadsWithoutPrematureGroupExit() async throws {
        let totalContacts = 24
        let contacts = (0 ..< totalContacts).map { idx in
            ContactFixtures.makeContact(familyName: "并", givenName: "发\(idx)")
        }
        let icons = (0 ..< totalContacts).map { idx in
            Icon(name: "icon-\(idx)", url: "https://example.com/icon-\(idx).png")
        }
        let failingIndices: Set<Int> = [3, 9, 15, 22]

        var expectedPayloadByContactID: [String: Data] = [:]
        var outcomesByIcon: [Icon: Result<Data, Error>] = [:]
        for idx in 0 ..< totalContacts {
            if failingIndices.contains(idx) {
                outcomesByIcon[icons[idx]] = .failure(ContactAvatarImportTestError.resolveFailed)
            } else {
                let payload = Data("payload-\(idx)".utf8)
                outcomesByIcon[icons[idx]] = .success(payload)
                expectedPayloadByContactID[contacts[idx].stableIdentifier] = payload
            }
        }

        let contactsByID = Dictionary(
            contacts.map { ($0.stableIdentifier, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let mockService = MockContactService(unifiedContacts: contactsByID)
        let resolver = DelayedPerIconAvatarImageDataResolver(outcomes: outcomesByIcon, delayMilliseconds: 4)
        let sut = ContactAvatarImportUseCase(
            contactService: mockService,
            imageDataResolver: resolver,
            delayNanoseconds: 0
        )

        let matches = zip(contacts, icons).map { ($0, $1) }
        let result = await sut.importAvatars(matches: matches) { _ in }

        #expect(result.successCount == totalContacts - failingIndices.count)
        #expect(result.failureCount == failingIndices.count)

        let requestCounts = await resolver.requestCountsSnapshot()
        for icon in icons {
            #expect(requestCounts[icon] == 1)
        }

        let updatedContacts = await mockService.updatedContactsSnapshot()
        #expect(updatedContacts.count == expectedPayloadByContactID.count)
        for updated in updatedContacts {
            let expected = try #require(expectedPayloadByContactID[updated.stableIdentifier])
            #expect(updated.imageData == expected)
        }
    }
}

private actor DelayedPerIconAvatarImageDataResolver: AvatarImageDataResolving {
    private let outcomes: [Icon: Result<Data, Error>]
    private let delayMilliseconds: Int
    private var requestCounts: [Icon: Int] = [:]

    init(outcomes: [Icon: Result<Data, Error>], delayMilliseconds: Int) {
        self.outcomes = outcomes
        self.delayMilliseconds = delayMilliseconds
    }

    func imageData(for icon: Icon) async throws -> Data {
        requestCounts[icon, default: 0] += 1
        try? await Task.sleep(for: .milliseconds(delayMilliseconds))
        guard let outcome = outcomes[icon] else {
            throw ContactAvatarImportTestError.resolveFailed
        }
        return try outcome.get()
    }

    func requestCountsSnapshot() -> [Icon: Int] {
        requestCounts
    }
}
