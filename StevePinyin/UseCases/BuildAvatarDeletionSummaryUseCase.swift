import Foundation

struct BuildAvatarDeletionSummaryUseCase {
    func execute(result: AvatarDeletionResult) -> String {
        var alertMessage = String(
            format: String(localized: "Successfully deleted %d contact avatars"),
            result.successCount
        )

        if result.failureCount > 0 {
            alertMessage += String(
                format: String(localized: "\nFailed %d"),
                result.failureCount
            )
        }

        return alertMessage
    }
}
