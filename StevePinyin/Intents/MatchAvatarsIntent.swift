//
//  MatchAvatarsIntent.swift
//  StevePinyin
//
//  App Intent - 匹配头像
//

import AppIntents
import Foundation

// MARK: - 匹配头像 Intent
struct MatchAvatarsIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_match_avatars_title"
    static let description = IntentDescription("intent_match_avatars_description")
    static let openAppWhenRun = false

    @Parameter(title: "intent_match_avatars_param_package")
    var package: AvatarPackageEntity?

    init() {}

    init(package: AvatarPackageEntity? = nil) {
        self.package = package
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let summary = try await StevePinyinIntentExecutionService()
            .prepareAvatarMatches(
                packageID: package?.id,
                mode: .sequential
            )

        await MainActor.run {
            IntentRouter.shared.handleMatchResult(
                matchedCount: summary.matchedCount,
                totalContacts: summary.totalContacts
            )
        }

        return .result(dialog: IntentDialog(stringLiteral: summary.dialog))
    }
}
