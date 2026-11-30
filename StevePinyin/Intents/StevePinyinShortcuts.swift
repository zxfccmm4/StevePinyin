//
//  StevePinyinShortcuts.swift
//  StevePinyin
//
//  App Shortcuts 注册 - 快捷指令入口
//

import AppIntents

struct StevePinyinShortcuts: AppShortcutsProvider {
    static var shortcutTileColor: ShortcutTileColor { .blue }

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddContactsPinyinIntent(),
            phrases: [
                "Add contacts pinyin with \(.applicationName)",
                "Generate contact pinyin with \(.applicationName)",
            ],
            shortTitle: "shortcut_add_pinyin_short_title",
            systemImageName: "wand.and.rays"
        )

        AppShortcut(
            intent: EnableT9SearchIntent(),
            phrases: [
                "Enable T9 search with \(.applicationName)",
                "Enable dialer search with \(.applicationName)",
            ],
            shortTitle: "shortcut_enable_t9_short_title",
            systemImageName: "keyboard.badge.eye"
        )

        AppShortcut(
            intent: CheckDuplicateContactsIntent(scope: .balanced),
            phrases: [
                "Check duplicate contacts with \(.applicationName)",
            ],
            shortTitle: "shortcut_check_duplicates_short_title",
            systemImageName: "person.2.badge.minus"
        )

        AppShortcut(
            intent: ImportAvatarsIntent(mode: .sequential),
            phrases: [
                "Import avatars with \(.applicationName)",
            ],
            shortTitle: "shortcut_import_avatars_short_title",
            systemImageName: "person.crop.circle.badge.plus"
        )

        AppShortcut(
            intent: MatchAvatarsIntent(),
            phrases: [
                "Match avatars with \(.applicationName)",
            ],
            shortTitle: "shortcut_match_avatars_short_title",
            systemImageName: "arrow.triangle.2.circlepath"
        )
    }
}
