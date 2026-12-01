import Foundation

struct ValidateAvatarImportConfigurationUseCase {
    func validate(
        importMode: AvatarImportMode,
        selectedPackage: IconPackage?,
        selectedUniformIcon: Icon?
    ) -> String? {
        switch importMode {
        case .single:
            if selectedUniformIcon == nil {
                return String(localized: "Please select an avatar first")
            }
        case .sequential, .manual:
            if selectedPackage == nil {
                return String(localized: "Please select at least one avatar package")
            }
        }

        return nil
    }
}
