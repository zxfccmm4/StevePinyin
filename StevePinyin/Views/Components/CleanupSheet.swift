import SwiftUI

struct CleanupSheet: View {
    let onAction: (CleanupAction) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(CleanupSheetStrings.heroDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitleHeader(CleanupSheetStrings.targeted)

                    GlassSectionCard(cornerRadius: 24, padding: 14) {
                        VStack(spacing: 4) {
                            GlassRowButton(
                                title: CleanupSheetStrings.cleanPinyin,
                                subtitle: CleanupSheetStrings.cleanPinyinDescription,
                                systemImage: "textformat.abc",
                                tint: .blue
                            ) {
                                HapticManager.medium()
                                dismiss()
                                onAction(.removePinyinOnly)
                            }

                            InsetRowDivider()

                            GlassRowButton(
                                title: CleanupSheetStrings.cleanT9Search,
                                subtitle: CleanupSheetStrings.cleanT9SearchDescription,
                                systemImage: "keyboard.badge.ellipsis",
                                tint: .green
                            ) {
                                HapticManager.medium()
                                dismiss()
                                onAction(.removeT9Only)
                            }

                            InsetRowDivider()

                            GlassRowButton(
                                title: CleanupSheetStrings.removeAll,
                                subtitle: CleanupSheetStrings.removeAllDescription,
                                systemImage: "arrow.counterclockwise",
                                tint: .orange
                            ) {
                                HapticManager.warning()
                                dismiss()
                                onAction(.removeAll)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitleHeader(CleanupSheetStrings.reset)

                    GlassSectionCard(cornerRadius: 24, padding: 14) {
                        VStack(spacing: 4) {
                            GlassRowButton(
                                title: CleanupSheetStrings.cleanupNoPhoneContacts,
                                subtitle: CleanupSheetStrings.cleanupNoPhoneContactsDescription,
                                systemImage: "phone.down",
                                tint: .red,
                                isDestructive: true
                            ) {
                                HapticManager.warning()
                                dismiss()
                                onAction(.cleanupNoPhone)
                            }

                            InsetRowDivider()

                            GlassRowButton(
                                title: CleanupSheetStrings.deleteVCardsGroup,
                                subtitle: CleanupSheetStrings.deleteVCardsGroupDescription,
                                systemImage: "folder.badge.minus",
                                tint: .red,
                                isDestructive: true
                            ) {
                                HapticManager.rigid()
                                dismiss()
                                onAction(.deleteVCardGroup)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .systemCanvasScrollStyle()
        .navigationTitle(CleanupSheetStrings.cleanup)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private enum CleanupSheetStrings {
    static let cleanup = String(localized: "Cleanup")
    static let cleanPinyin = String(localized: "Clean Pinyin")
    static let cleanPinyinDescription = String(localized: "Remove phonetic pinyin from all contacts")
    static let cleanT9Search = String(localized: "Clean T9 Search")
    static let cleanT9SearchDescription = String(localized: "Remove T9 search nicknames from all contacts")
    static let cleanupNoPhoneContacts = String(localized: "Cleanup No-Phone Contacts")
    static let cleanupNoPhoneContactsDescription = String(localized: "Delete contacts without phone numbers")
    static let deleteVCardsGroup = String(localized: "Delete vCards Group")
    static let deleteVCardsGroupDescription = String(localized: "Delete StevePinyin vCards group and its contacts")
    static let removeAll = String(localized: "Remove All")
    static let removeAllDescription = String(localized: "Remove all pinyin and T9 search data")
    static let heroDescription = String(localized: "Choose what to remove or reset from your contact database.")
    static let targeted = String(localized: "Targeted")
    static let reset = String(localized: "Reset")
}
