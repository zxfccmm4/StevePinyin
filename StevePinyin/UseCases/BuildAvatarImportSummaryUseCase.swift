import Foundation

struct BuildAvatarImportSummaryUseCase {
    func execute(result: AvatarImportResult) -> String {
        String(
            format: String(localized: "Import complete\nSuccess: %d\nFailed: %d"),
            result.successCount,
            result.failureCount
        )
    }
}
