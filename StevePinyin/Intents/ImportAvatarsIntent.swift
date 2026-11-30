//
//  ImportAvatarsIntent.swift
//  StevePinyin
//
//  App Intent - 导入头像
//

import AppIntents
import Foundation

// MARK: - 导入头像 Intent
struct ImportAvatarsIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_import_avatars_title"
    static let description = IntentDescription("intent_import_avatars_description")
    static let openAppWhenRun = true

    @Parameter(title: "intent_import_avatars_param_mode")
    var mode: AvatarImportModeIntentValue

    @Parameter(title: "intent_import_avatars_param_package")
    var package: AvatarPackageEntity?

    init() {}

    init(mode: AvatarImportModeIntentValue, package: AvatarPackageEntity? = nil) {
        self.mode = mode
        self.package = package
    }

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            IntentRouter.shared.handleImportIntent(
                packageID: package?.id,
                matchMode: mode.importMode
            )
        }

        return .result(dialog: "intent_import_avatars_dialog")
    }
}
