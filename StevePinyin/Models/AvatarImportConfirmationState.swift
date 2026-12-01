import Foundation

struct AvatarImportConfirmationState: Identifiable, Equatable {
    let id = UUID()
    let importMode: AvatarImportMode
    let contactCount: Int
    let uniqueAvatarCount: Int
    let packageName: String?
    let previewNames: [String]

    var title: String {
        String(localized: "Confirm Import")
    }

    var modeTitle: String {
        importMode.title
    }

    var primarySummary: String {
        String(
            format: String(localized: "Ready to update %d contacts with %d avatars."),
            contactCount,
            uniqueAvatarCount
        )
    }

    var packageSummary: String {
        packageName ?? String(localized: "Current avatar selection")
    }
}
