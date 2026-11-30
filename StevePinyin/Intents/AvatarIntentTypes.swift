import AppIntents
import Foundation

enum AvatarImportModeIntentValue: String, AppEnum {
    case single
    case sequential
    case manual

    static var typeDisplayName: LocalizedStringResource { "intent_avatar_import_mode_type_name" }
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent_avatar_import_mode_type_name")

    static var caseDisplayRepresentations: [AvatarImportModeIntentValue: DisplayRepresentation] {
        [
            .single: DisplayRepresentation(title: "intent_avatar_mode_single_title", subtitle: "intent_avatar_mode_single_subtitle"),
            .sequential: DisplayRepresentation(title: "intent_avatar_mode_sequential_title", subtitle: "intent_avatar_mode_sequential_subtitle"),
            .manual: DisplayRepresentation(title: "intent_avatar_mode_manual_title", subtitle: "intent_avatar_mode_manual_subtitle"),
        ]
    }

    var importMode: AvatarImportMode {
        switch self {
        case .single:
            .single
        case .sequential:
            .sequential
        case .manual:
            .manual
        }
    }

    init(importMode: AvatarImportMode) {
        switch importMode {
        case .single:
            self = .single
        case .sequential:
            self = .sequential
        case .manual:
            self = .manual
        }
    }
}

enum PinyinFormatIntentValue: String, AppEnum {
    case withTone
    case plainLetter
    case plainNoSpace
    case firstLetter
    case firstNoSpace

    static var typeDisplayName: LocalizedStringResource { "intent_pinyin_format_type_name" }
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent_pinyin_format_type_name")

    static var caseDisplayRepresentations: [PinyinFormatIntentValue: DisplayRepresentation] {
        [
            .withTone: DisplayRepresentation(title: "intent_pinyin_format_with_tone_title", subtitle: "intent_pinyin_format_with_tone_subtitle"),
            .plainLetter: DisplayRepresentation(title: "intent_pinyin_format_plain_letter_title", subtitle: "intent_pinyin_format_plain_letter_subtitle"),
            .plainNoSpace: DisplayRepresentation(title: "intent_pinyin_format_plain_no_space_title", subtitle: "intent_pinyin_format_plain_no_space_subtitle"),
            .firstLetter: DisplayRepresentation(title: "intent_pinyin_format_first_letter_title", subtitle: "intent_pinyin_format_first_letter_subtitle"),
            .firstNoSpace: DisplayRepresentation(title: "intent_pinyin_format_first_no_space_title", subtitle: "intent_pinyin_format_first_no_space_subtitle"),
        ]
    }

    var pinyinFormat: PinyinFormat {
        switch self {
        case .withTone: .withTone
        case .plainLetter: .plainLetter
        case .plainNoSpace: .plainNoSpace
        case .firstLetter: .firstLetter
        case .firstNoSpace: .firstNoSpace
        }
    }
}

enum T9FormatIntentValue: String, AppEnum {
    case plainNoSpace
    case firstNoSpace

    static var typeDisplayName: LocalizedStringResource { "intent_t9_format_type_name" }
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent_t9_format_type_name")

    static var caseDisplayRepresentations: [T9FormatIntentValue: DisplayRepresentation] {
        [
            .plainNoSpace: DisplayRepresentation(title: "intent_t9_format_plain_no_space_title", subtitle: "intent_t9_format_plain_no_space_subtitle"),
            .firstNoSpace: DisplayRepresentation(title: "intent_t9_format_first_no_space_title", subtitle: "intent_t9_format_first_no_space_subtitle"),
        ]
    }

    var pinyinFormat: PinyinFormat {
        switch self {
        case .plainNoSpace: .plainNoSpace
        case .firstNoSpace: .firstNoSpace
        }
    }
}

enum DuplicateDetectionScopeIntentValue: String, AppEnum {
    case balanced
    case names
    case contactMethods
    case all

    static var typeDisplayName: LocalizedStringResource { "intent_duplicate_scope_type_name" }
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent_duplicate_scope_type_name")

    static var caseDisplayRepresentations: [DuplicateDetectionScopeIntentValue: DisplayRepresentation] {
        [
            .balanced: DisplayRepresentation(title: "intent_duplicate_scope_balanced_title", subtitle: "intent_duplicate_scope_balanced_subtitle"),
            .names: DisplayRepresentation(title: "intent_duplicate_scope_names_title", subtitle: "intent_duplicate_scope_names_subtitle"),
            .contactMethods: DisplayRepresentation(title: "intent_duplicate_scope_contact_methods_title", subtitle: "intent_duplicate_scope_contact_methods_subtitle"),
            .all: DisplayRepresentation(title: "intent_duplicate_scope_all_title", subtitle: "intent_duplicate_scope_all_subtitle"),
        ]
    }

    var duplicateTypes: Set<DuplicateType> {
        switch self {
        case .balanced:
            [.exactName, .samePhone, .sameEmail]
        case .names:
            [.exactName, .similarName]
        case .contactMethods:
            [.samePhone, .sameEmail]
        case .all:
            Set(DuplicateType.allCases)
        }
    }
}

enum StevePinyinIntentError: LocalizedError {
    case contactAccessDenied
    case noAvatarPackageAvailable
    case selectedPackageMissing
    case modeRequiresInAppReview

    var errorDescription: String? {
        switch self {
        case .contactAccessDenied:
            return NSLocalizedString("Contacts permission is required before this shortcut can run.", comment: "")
        case .noAvatarPackageAvailable:
            return NSLocalizedString("Please add an avatar package in StevePinyin first.", comment: "")
        case .selectedPackageMissing:
            return NSLocalizedString("The selected avatar package could not be found.", comment: "")
        case .modeRequiresInAppReview:
            return NSLocalizedString("This mode needs in-app review before matching can run.", comment: "")
        }
    }
}
