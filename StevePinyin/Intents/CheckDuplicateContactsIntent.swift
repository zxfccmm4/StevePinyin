//
//  CheckDuplicateContactsIntent.swift
//  StevePinyin
//
//  App Intent - 检查重复联系人
//

import AppIntents
import Foundation

// MARK: - 检查重复联系人 Intent
struct CheckDuplicateContactsIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_check_duplicates_title"
    static let description = IntentDescription("intent_check_duplicates_description")
    static let openAppWhenRun = true

    @Parameter(title: "intent_check_duplicates_param_scope")
    var scope: DuplicateDetectionScopeIntentValue

    init() {}

    init(scope: DuplicateDetectionScopeIntentValue) {
        self.scope = scope
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let summary = try await StevePinyinIntentExecutionService()
            .detectDuplicates(scope: scope)

        await MainActor.run {
            IntentRouter.shared.handleDuplicateCheckResult(groups: summary.groups)
        }

        return .result(dialog: IntentDialog(stringLiteral: summary.dialog))
    }
}
