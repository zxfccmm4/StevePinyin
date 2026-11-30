import AppIntents
import Foundation

struct AddContactsPinyinIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_add_pinyin_title"
    static let description = IntentDescription("intent_add_pinyin_description")
    static let openAppWhenRun = false

    @Parameter(title: "intent_add_pinyin_param_format", default: .withTone)
    var format: PinyinFormatIntentValue

    init() {}

    init(format: PinyinFormatIntentValue = .withTone) {
        self.format = format
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let summary = try await StevePinyinIntentExecutionService()
            .addContactsPinyin(format: format.pinyinFormat)
        _ = try? await IntentDonationManager.shared.donate(intent: self)
        return .result(dialog: IntentDialog(stringLiteral: summary))
    }
}

struct EnableT9SearchIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_enable_t9_title"
    static let description = IntentDescription("intent_enable_t9_description")
    static let openAppWhenRun = false

    @Parameter(title: "intent_enable_t9_param_format", default: .plainNoSpace)
    var format: T9FormatIntentValue

    init() {}

    init(format: T9FormatIntentValue = .plainNoSpace) {
        self.format = format
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let summary = try await StevePinyinIntentExecutionService()
            .enableT9Search(format: format.pinyinFormat)
        _ = try? await IntentDonationManager.shared.donate(intent: self)
        return .result(dialog: IntentDialog(stringLiteral: summary))
    }
}

@AppIntent(schema: .system.searchInApp)
struct SearchContactsInAppIntent: ShowInAppSearchResultsIntent {
    static let title: LocalizedStringResource = "intent_search_contacts_title"
    static let description = IntentDescription("intent_search_contacts_description")
    static let openAppWhenRun = true
    static let searchScopes: [StringSearchScope] = [.general]

    @Parameter(title: "intent_search_contacts_param_criteria")
    var criteria: StringSearchCriteria

    init() {}

    init(criteria: StringSearchCriteria) {
        self.criteria = criteria
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRouter.shared.handleSearchInApp(query: criteria.term)
        return .result()
    }
}
