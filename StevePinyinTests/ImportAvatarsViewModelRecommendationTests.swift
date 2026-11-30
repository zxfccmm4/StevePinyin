import Testing
@preconcurrency import Contacts
@testable import StevePinyin

@MainActor
struct ImportAvatarsViewModelRecommendationTests {
    @Test("刷新头像推荐会缓存每个待选联系人的候选")
    func refreshAvatarRecommendationsCachesCandidates() throws {
        let viewModel = ImportAvatarsViewModel()
        let contact = ContactFixtures.makeContact(
            familyName: "Zhou",
            givenName: "Steve",
            organizationName: "Apple"
        )
        let icons = [
            Icon(name: "Moon", url: "system:moon.fill"),
            Icon(name: "Steve Apple profile", url: "https://example.com/steve-apple.png"),
        ]

        viewModel.contactsNeedingSelection = [contact]
        viewModel.matchPreviewIcons = icons

        viewModel.refreshAvatarRecommendations()

        let recommendations = viewModel.avatarRecommendations(forContact: contact)
        #expect(recommendations.count == 2)
        #expect(recommendations.first?.icon.name == "Steve Apple profile")
        #expect(viewModel.bestAvatarRecommendation(forContact: contact)?.icon.name == "Steve Apple profile")
    }

    @Test("一键应用推荐会同步手动选择和匹配结果")
    func applyBestRecommendationUpdatesManualSelection() throws {
        let viewModel = ImportAvatarsViewModel()
        let contact = ContactFixtures.makeContact(
            familyName: "Zhou",
            givenName: "Steve",
            organizationName: "Apple"
        )
        let icons = [
            Icon(name: "Moon", url: "system:moon.fill"),
            Icon(name: "Steve Apple profile", url: "https://example.com/steve-apple.png"),
        ]

        viewModel.contactsNeedingSelection = [contact]
        viewModel.matchPreviewIcons = icons
        viewModel.refreshAvatarRecommendations()

        viewModel.applyBestAvatarRecommendation(forContact: contact)

        #expect(viewModel.manualSelections[contact.stableIdentifier]?.name == "Steve Apple profile")
        #expect(viewModel.matchedContacts.count == 1)
        #expect(viewModel.matchedContacts.first?.0.stableIdentifier == contact.stableIdentifier)
        #expect(viewModel.matchedContacts.first?.1.name == "Steve Apple profile")
    }

    @Test("contactsFetchKeys 包含智能推荐所需的昵称与拼音字段")
    func contactsFetchKeysIncludeRecommendationKeys() {
        let viewModel = ImportAvatarsViewModel(loadPackagesOnInit: false)
        let keyStrings = Set(viewModel.contactsFetchKeys.compactMap { $0 as? String })

        #expect(keyStrings.contains(CNContactNicknameKey))
        #expect(keyStrings.contains(CNContactPhoneticGivenNameKey))
        #expect(keyStrings.contains(CNContactPhoneticFamilyNameKey))
        #expect(keyStrings.contains(CNContactPhoneticOrganizationNameKey))
    }

    @Test("匹配预览确认排队后在页面关闭回调中展示导入确认页")
    func queueImportConfirmationDefersPresentationUntilDismiss() {
        let viewModel = ImportAvatarsViewModel(loadPackagesOnInit: false)
        let contact = ContactFixtures.makeContact(familyName: "Zhou", givenName: "Steve")
        let icon = Icon(name: "Star", url: "system:star.fill")

        viewModel.queueImportConfirmation(matches: [(contact, icon)])
        #expect(viewModel.importConfirmationState == nil)
        #expect(viewModel.pendingImportConfirmationMatches?.count == 1)

        viewModel.presentPendingImportConfirmationIfNeeded()
        #expect(viewModel.pendingImportConfirmationMatches == nil)
        #expect(viewModel.importConfirmationState?.contactCount == 1)
    }

    @Test("真实最小字段集 CNContact 运行头像推荐不会触发 CNPropertyNotFetchedException")
    func realPartiallyFetchedContactDoesNotCrashRecommendations() async throws {
        let store = CNContactStore()
        guard CNContactStore.authorizationStatus(for: .contacts).allowsContactDataAccess else {
            return
        }

        let mutable = CNMutableContact()
        mutable.familyName = "PartialKey"
        mutable.givenName = "Safety"
        let addRequest = CNSaveRequest()
        addRequest.add(mutable, toContainerWithIdentifier: nil)
        try store.execute(addRequest)
        let createdID = mutable.identifier
        defer {
            if let existing = try? store.unifiedContact(
                withIdentifier: createdID,
                keysToFetch: [CNContactIdentifierKey as CNKeyDescriptor]
            ) {
                let deleteRequest = CNSaveRequest()
                deleteRequest.delete(existing.makeMutableCopy())
                try? store.execute(deleteRequest)
            }
        }

        let minimalKeys: [CNKeyDescriptor] = [
            CNContactIdentifierKey as CNKeyDescriptor,
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactImageDataAvailableKey as CNKeyDescriptor,
        ]
        let partialContact = try store.unifiedContact(withIdentifier: createdID, keysToFetch: minimalKeys)
        let icons = [
            Icon(name: "Safety Badge", url: "system:shield.fill"),
            Icon(name: "Moon", url: "system:moon.fill"),
        ]

        let viewModel = ImportAvatarsViewModel(loadPackagesOnInit: false)
        viewModel.contactsNeedingSelection = [partialContact]
        viewModel.matchPreviewIcons = icons
        viewModel.refreshAvatarRecommendations()

        #expect(viewModel.avatarRecommendations(forContact: partialContact).count == 2)
        #expect(ContactResult(from: partialContact).name == "PartialKeySafety")
    }
}
