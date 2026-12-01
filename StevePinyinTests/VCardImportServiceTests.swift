@preconcurrency import Contacts
import Foundation
import Testing
@testable import StevePinyin

private final class MockVCardContactStore: VCardContactStoring, @unchecked Sendable {
    var authStatus: CNAuthorizationStatus = .authorized
    var defaultContainerID: String
    var containerList: [VCardContainerDescriptor]
    var groupsByContainer: [String: [CNGroup]]
    var membersByGroupID: [String: [CNContact]]
    var readOnlyGroupContainerIDs: Set<String>
    var readOnlyContactContainerIDs: Set<String>
    var readOnlyDeleteGroupIDs: Set<String>
    var customGroupCreationError: Error?

    private(set) var addedBatches: [(containerID: String?, groupName: String?, count: Int)] = []
    private(set) var createdGroups: [(containerID: String?, name: String)] = []
    private(set) var deletedGroupIDs: [String] = []

    init(
        defaultContainerID: String,
        containers: [VCardContainerDescriptor],
        groupsByContainer: [String: [CNGroup]] = [:],
        membersByGroupID: [String: [CNContact]] = [:],
        readOnlyGroupContainerIDs: Set<String> = [],
        readOnlyContactContainerIDs: Set<String> = [],
        readOnlyDeleteGroupIDs: Set<String> = []
    ) {
        self.defaultContainerID = defaultContainerID
        self.containerList = containers
        self.groupsByContainer = groupsByContainer
        self.membersByGroupID = membersByGroupID
        self.readOnlyGroupContainerIDs = readOnlyGroupContainerIDs
        self.readOnlyContactContainerIDs = readOnlyContactContainerIDs
        self.readOnlyDeleteGroupIDs = readOnlyDeleteGroupIDs
    }

    private func readOnlyError() -> NSError {
        NSError(
            domain: CNErrorDomain,
            code: CNError.Code.parentContainerNotWritable.rawValue,
            userInfo: [NSLocalizedDescriptionKey: "Container is read-only"]
        )
    }

    func authorizationStatus() -> CNAuthorizationStatus {
        authStatus
    }

    func requestAccess() async throws -> Bool {
        authStatus.allowsContactDataAccess
    }

    func defaultContainerIdentifier() -> String {
        defaultContainerID
    }

    func containers() throws -> [VCardContainerDescriptor] {
        containerList
    }

    func groups(inContainerWithIdentifier containerIdentifier: String) throws -> [CNGroup] {
        groupsByContainer[containerIdentifier] ?? []
    }

    func createGroup(named name: String, inContainerWithIdentifier containerIdentifier: String?) throws -> CNGroup {
        if let customGroupCreationError {
            throw customGroupCreationError
        }
        let effectiveID = containerIdentifier ?? defaultContainerID
        if readOnlyGroupContainerIDs.contains(effectiveID) || (containerIdentifier == nil && readOnlyGroupContainerIDs.contains("__nil__")) {
            throw readOnlyError()
        }

        let group = CNMutableGroup()
        group.name = name
        let immutable = group.copy() as? CNGroup ?? group
        groupsByContainer[effectiveID, default: []].append(immutable)
        createdGroups.append((containerID: containerIdentifier, name: name))
        return immutable
    }

    func addContacts(
        _ contacts: [CNContact],
        toContainerWithIdentifier containerIdentifier: String?,
        group: CNGroup?
    ) throws {
        let effectiveID = containerIdentifier ?? defaultContainerID
        if readOnlyContactContainerIDs.contains(effectiveID) || (containerIdentifier == nil && readOnlyContactContainerIDs.contains("__nil__")) {
            throw readOnlyError()
        }

        if group != nil, readOnlyGroupContainerIDs.contains(effectiveID) {
            throw readOnlyError()
        }

        addedBatches.append((containerID: containerIdentifier, groupName: group?.name, count: contacts.count))
    }

    func enumerateContacts(keysToFetch: [CNKeyDescriptor], usingBlock block: (CNContact) -> Void) throws {}

    func unifiedContacts(inGroupWithIdentifier groupIdentifier: String, keysToFetch: [CNKeyDescriptor]) throws -> [CNContact] {
        membersByGroupID[groupIdentifier] ?? []
    }

    func deleteContacts(_ contacts: [CNContact], andGroup group: CNGroup?) throws {
        if let group {
            if readOnlyDeleteGroupIDs.contains(group.identifier) {
                throw readOnlyError()
            }
            deletedGroupIDs.append(group.identifier)
        }
    }
}

private final class StubVCardURLProtocol: URLProtocol {
    nonisolated(unsafe) static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

@Suite("VCardImportService Read-Only Container Recovery Tests", .serialized)
struct VCardImportServiceTests {
    private static let sampleVCardData = """
    BEGIN:VCARD\r
    VERSION:3.0\r
    FN;CHARSET=UTF-8:\r
    N;CHARSET=UTF-8:;;;;\r
    TEL;TYPE=CELL:10086\r
    ORG;CHARSET=UTF-8:中国移动\r
    END:VCARD\r
    BEGIN:VCARD\r
    VERSION:3.0\r
    FN;CHARSET=UTF-8:\r
    N;CHARSET=UTF-8:;;;;\r
    TEL;TYPE=CELL:10010\r
    ORG;CHARSET=UTF-8:中国联通\r
    END:VCARD\r
    """.data(using: .utf8)!

    @Test("默认容器只读（CNError 207）时自动切换到可写 iCloud / 本地容器并写入同一容器的分组")
    func fallsBackFromReadOnlyDefaultContainerToWritableContainer() async throws {
        let mockStore = MockVCardContactStore(
            defaultContainerID: "exchange-default",
            containers: [
                VCardContainerDescriptor(identifier: "exchange-default", name: "Work Exchange", type: .exchange),
                VCardContainerDescriptor(identifier: "icloud-card", name: "Card", type: .cardDAV),
                VCardContainerDescriptor(identifier: "local-phone", name: "On My iPhone", type: .local),
            ],
            readOnlyGroupContainerIDs: ["exchange-default"],
            readOnlyContactContainerIDs: ["exchange-default"]
        )

        let service = VCardImportService(store: mockStore)
        let outcome = try await service.importContactsDetailed(from: Self.sampleVCardData)

        #expect(outcome.contacts.count == 2)
        #expect(outcome.importedToGroup == true)
        #expect(outcome.targetContainerIdentifier == "icloud-card")
        #expect(mockStore.createdGroups.count == 1)
        #expect(mockStore.createdGroups.first?.containerID == "icloud-card")
        #expect(mockStore.addedBatches.count == 1)
        #expect(mockStore.addedBatches.first?.containerID == "icloud-card")
        #expect(mockStore.addedBatches.first?.groupName == VCardImportService.groupName)
    }

    @Test("已有黄页分组位于只读容器时，跳过只读分组并改在可写容器创建分组导入")
    func skipsExistingGroupInReadOnlyContainer() async throws {
        let readOnlyGroup = CNMutableGroup()
        readOnlyGroup.name = VCardImportService.groupName

        let mockStore = MockVCardContactStore(
            defaultContainerID: "readonly-carddav",
            containers: [
                VCardContainerDescriptor(identifier: "readonly-carddav", name: "Subscribed", type: .cardDAV),
                VCardContainerDescriptor(identifier: "local-phone", name: "On My iPhone", type: .local),
            ],
            groupsByContainer: ["readonly-carddav": [readOnlyGroup.copy() as! CNGroup]],
            readOnlyGroupContainerIDs: ["readonly-carddav"],
            readOnlyContactContainerIDs: ["readonly-carddav"]
        )

        let service = VCardImportService(store: mockStore)
        let outcome = try await service.importContactsDetailed(from: Self.sampleVCardData)

        #expect(outcome.contacts.count == 2)
        #expect(outcome.importedToGroup == true)
        #expect(outcome.targetContainerIdentifier == "local-phone")
        #expect(mockStore.addedBatches.first?.containerID == "local-phone")
    }

    @Test("账户支持写入联系人但不支持创建 CNGroup 时降级为直接导入联系人")
    func fallsBackToUngroupedImportWhenGroupsUnsupported() async throws {
        let mockStore = MockVCardContactStore(
            defaultContainerID: "gmail-carddav",
            containers: [
                VCardContainerDescriptor(identifier: "gmail-carddav", name: "Gmail", type: .cardDAV),
            ],
            readOnlyGroupContainerIDs: ["gmail-carddav", "__nil__"],
            readOnlyContactContainerIDs: []
        )

        let service = VCardImportService(store: mockStore)
        let outcome = try await service.importContactsDetailed(from: Self.sampleVCardData)

        #expect(outcome.contacts.count == 2)
        #expect(outcome.importedToGroup == false)
        #expect(outcome.targetContainerIdentifier == "gmail-carddav")
        #expect(mockStore.addedBatches.first?.containerID == "gmail-carddav")
        #expect(mockStore.addedBatches.first?.groupName == nil)
    }

    @Test("所有容器均只读时抛出明确的 noWritableContainer 错误")
    func throwsNoWritableContainerWhenAllContainersReadOnly() async {
        let mockStore = MockVCardContactStore(
            defaultContainerID: "readonly-only",
            containers: [
                VCardContainerDescriptor(identifier: "readonly-only", name: "MDM ReadOnly", type: .exchange),
            ],
            readOnlyGroupContainerIDs: ["readonly-only", "__nil__"],
            readOnlyContactContainerIDs: ["readonly-only", "__nil__"]
        )

        let service = VCardImportService(store: mockStore)

        do {
            _ = try await service.importContactsDetailed(from: Self.sampleVCardData)
            Issue.record("Expected VCardImportError.noWritableContainer to be thrown")
        } catch VCardImportError.noWritableContainer {
            // Expected
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("deleteVCardGroup 会跳过只读容器并删除可写容器中的黄页分组")
    func deleteVCardGroupSkipsReadOnlyGroupAndDeletesWritableGroup() async throws {
        let readOnlyGroup = CNMutableGroup()
        readOnlyGroup.name = VCardImportService.groupName
        let roImmutable = readOnlyGroup.copy() as! CNGroup

        let writableGroup = CNMutableGroup()
        writableGroup.name = VCardImportService.groupName
        let rwImmutable = writableGroup.copy() as! CNGroup

        let member = ContactFixtures.makeContact(familyName: "", givenName: "", organizationName: "中国移动")

        let mockStore = MockVCardContactStore(
            defaultContainerID: "readonly",
            containers: [
                VCardContainerDescriptor(identifier: "readonly", name: "ReadOnly", type: .exchange),
                VCardContainerDescriptor(identifier: "icloud", name: "Card", type: .cardDAV),
            ],
            groupsByContainer: [
                "readonly": [roImmutable],
                "icloud": [rwImmutable],
            ],
            membersByGroupID: [
                roImmutable.identifier: [],
                rwImmutable.identifier: [member],
            ],
            readOnlyDeleteGroupIDs: [roImmutable.identifier]
        )

        let service = VCardImportService(store: mockStore)
        let result = try await service.deleteVCardGroup()

        #expect(result.groupDeleted == true)
        #expect(result.contactsDeleted == 1)
        #expect(mockStore.deletedGroupIDs == [rwImmutable.identifier])
    }

    @Test("大批量 vCard 导入按 15 条分批并保留单批失败时的逐条回退")
    func splitsLargeImportIntoSmallBatches() async throws {
        let entries = (1 ... 18).map { index in
            """
            BEGIN:VCARD\r
            VERSION:3.0\r
            FN;CHARSET=UTF-8:\r
            N;CHARSET=UTF-8:;;;;\r
            TEL;TYPE=CELL:100\(String(format: "%02d", index))\r
            ORG;CHARSET=UTF-8:黄页机构\(index)\r
            END:VCARD\r
            """
        }.joined(separator: "\r\n")
        let data = Data(entries.utf8)

        let mockStore = MockVCardContactStore(
            defaultContainerID: "icloud-card",
            containers: [
                VCardContainerDescriptor(identifier: "icloud-card", name: "Card", type: .cardDAV),
            ]
        )

        let service = VCardImportService(store: mockStore)
        let outcome = try await service.importContactsDetailed(from: data)

        #expect(outcome.contacts.count == 18)
        #expect(mockStore.addedBatches.map(\.count) == [15, 3])
    }

    @Test("多源下载在主链接 TLS 失败时自动回退到备用镜像")
    func downloadDataFallsBackAcrossCandidateURLsOnTLSError() async throws {
        let primaryURL = URL(string: "https://primary.example.com/all.vcf")!
        let mirrorURL = URL(string: "https://mirror.example.com/all.vcf")!
        let expectedData = Self.sampleVCardData

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubVCardURLProtocol.self]
        let session = URLSession(configuration: configuration)

        var requestedHosts: [String] = []
        StubVCardURLProtocol.requestHandler = { request in
            let url = try #require(request.url)
            if let host = url.host {
                requestedHosts.append(host)
            }
            if url == primaryURL {
                throw URLError(.secureConnectionFailed)
            }
            let response = try #require(
                HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            )
            return (response, expectedData)
        }
        defer { StubVCardURLProtocol.requestHandler = nil }

        let mockStore = MockVCardContactStore(
            defaultContainerID: "icloud-card",
            containers: [
                VCardContainerDescriptor(identifier: "icloud-card", name: "Card", type: .cardDAV),
            ]
        )
        let service = VCardImportService(store: mockStore, session: session)

        let downloaded = try await service.downloadData(from: [primaryURL, mirrorURL])

        #expect(downloaded == expectedData)
        #expect(requestedHosts == ["primary.example.com", "mirror.example.com"])
    }

    @Test("应用包内嵌中国黄页 vCard 资产可完整解析")
    func bundledChinaYellowPagesAssetIsValidAndParseable() throws {
        let data = try #require(VCardImportService.bundledChinaYellowPagesData())
        let contacts = try CNContactVCardSerialization.contacts(with: data)
        #expect(contacts.count >= 190)
    }

    @Test("所有远端镜像均 TLS 失败时，中国黄页自动回退至内置离线数据并成功导入")
    @MainActor
    func chinaYellowPagesFallsBackToBundledDataWhenAllRemoteMirrorsFail() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubVCardURLProtocol.self]
        let session = URLSession(configuration: configuration)

        StubVCardURLProtocol.requestHandler = { _ in
            throw URLError(.secureConnectionFailed)
        }
        defer { StubVCardURLProtocol.requestHandler = nil }

        let mockStore = MockVCardContactStore(
            defaultContainerID: "icloud-card",
            containers: [
                VCardContainerDescriptor(identifier: "icloud-card", name: "Card", type: .cardDAV),
            ]
        )
        let service = VCardImportService(store: mockStore, session: session)
        let coordinator = BatchTaskCoordinator()
        let viewModel = ImportVCardViewModel(
            service: service,
            batchCoordinator: coordinator,
            chinaYellowPagesURLs: [
                "https://blocked-mirror-1.example.com/all.vcf",
                "https://blocked-mirror-2.example.com/all.vcf",
            ],
            bundledYellowPagesProvider: { Self.sampleVCardData }
        )

        await viewModel.importChinaYellowPages()

        #expect(viewModel.isImporting == false)
        #expect(viewModel.importedContacts.count == 2)
        #expect(viewModel.alertTone == .success)
        #expect(viewModel.showAlert == true)
        #expect(mockStore.addedBatches.count == 1)
    }

    @Test("创建分组遇到非 207 权限错误（如受限访问 CNError 100）时仍能回退为无分组导入")
    func fallsBackToUngroupedImportWhenGroupCreationThrowsAuthorizationDenied() async throws {
        let mockStore = MockVCardContactStore(
            defaultContainerID: "icloud-card",
            containers: [
                VCardContainerDescriptor(identifier: "icloud-card", name: "Card", type: .cardDAV),
            ]
        )
        mockStore.customGroupCreationError = NSError(
            domain: CNErrorDomain,
            code: CNError.Code.authorizationDenied.rawValue,
            userInfo: [NSLocalizedDescriptionKey: "Group creation denied under limited access"]
        )

        let service = VCardImportService(store: mockStore)
        let outcome = try await service.importContactsDetailed(from: Self.sampleVCardData)

        #expect(outcome.contacts.count == 2)
        #expect(outcome.importedToGroup == false)
        #expect(mockStore.addedBatches.first?.groupName == nil)
    }

    @Test("GitHubMirrorURLResolver 为 GitHub raw 链接生成 jsDelivr 镜像候选且不篡改其他域名")
    func gitHubMirrorResolverGeneratesFallbackMirrors() throws {
        let rawURL = try #require(
            URL(string: "https://raw.githubusercontent.com/zxfccmm4/StevePinyin/refs/heads/main/icon/lanqiu.png")
        )
        let candidates = GitHubMirrorURLResolver.candidateURLs(for: rawURL)
        #expect(candidates.map(\.absoluteString) == [
            "https://raw.githubusercontent.com/zxfccmm4/StevePinyin/refs/heads/main/icon/lanqiu.png",
            "https://cdn.jsdelivr.net/gh/zxfccmm4/StevePinyin@main/icon/lanqiu.png",
            "https://fastly.jsdelivr.net/gh/zxfccmm4/StevePinyin@main/icon/lanqiu.png",
        ])

        let customURL = try #require(URL(string: "https://example.com/custom/pack.json"))
        #expect(GitHubMirrorURLResolver.candidateURLs(for: customURL) == [customURL])
    }
}
