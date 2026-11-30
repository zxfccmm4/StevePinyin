import SwiftUI

/// Floating Liquid Glass bottom action dock for the 4-step avatar wizard using refined native Apple Blue.
struct StepNavigationBar: View {
    @Binding var currentStep: ImportStep
    let canProceed: Bool
    let importMode: AvatarImportMode
    let onComplete: () -> Void
    let onCancel: () -> Void
    var hasSavedPackages: Bool = true
    var onOpenPackageLibrary: (() -> Void)? = nil
    var onImportPackageURL: (() -> Void)? = nil

    private var showsLibraryShortcutOnStepOne: Bool {
        currentStep == .selectPackage && canProceed && onOpenPackageLibrary != nil
    }

    private var isEmptyFirstInstallStepOne: Bool {
        currentStep == .selectPackage && !canProceed && !hasSavedPackages && onImportPackageURL != nil
    }

    private var isUnselectedWithSavedStepOne: Bool {
        currentStep == .selectPackage && !canProceed && hasSavedPackages && onOpenPackageLibrary != nil
    }

    private var hasLiveFallbackActionOnStepOne: Bool {
        isEmptyFirstInstallStepOne || isUnselectedWithSavedStepOne
    }

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                if currentStep != .selectPackage {
                    Button {
                        HapticManager.light()
                        withAnimation(.snappy(duration: 0.28)) {
                            currentStep = currentStep.previousStep ?? currentStep
                        }
                    } label: {
                        Label(NSLocalizedString("Back", comment: ""), systemImage: "chevron.left")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                } else if showsLibraryShortcutOnStepOne, let onOpenPackageLibrary {
                    Button {
                        HapticManager.light()
                        onOpenPackageLibrary()
                    } label: {
                        Image(systemName: "square.grid.2x2")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 36, height: 34)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .accessibilityLabel(NSLocalizedString("Package Library", comment: ""))
                }

                Button {
                    HapticManager.medium()
                    if isEmptyFirstInstallStepOne, let onImportPackageURL {
                        onImportPackageURL()
                    } else if isUnselectedWithSavedStepOne, let onOpenPackageLibrary {
                        onOpenPackageLibrary()
                    } else if currentStep == .reviewAndImport {
                        onComplete()
                    } else {
                        withAnimation(.snappy(duration: 0.28)) {
                            currentStep = currentStep.nextStep ?? currentStep
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: primaryButtonIcon)
                            .font(.subheadline.weight(.semibold))
                        Text(primaryButtonTitle)
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(.blue)
                .disabled(!canProceed && !hasLiveFallbackActionOnStepOne)
            }
        }
        .animation(.snappy(duration: 0.24), value: canProceed)
        .animation(.snappy(duration: 0.24), value: currentStep)
    }

    private var primaryButtonTitle: String {
        if isEmptyFirstInstallStepOne {
            return NSLocalizedString("Import Package", comment: "")
        }
        if isUnselectedWithSavedStepOne {
            return NSLocalizedString("Select Package", comment: "")
        }
        return currentStep == .reviewAndImport
            ? NSLocalizedString("Start Import", comment: "")
            : NSLocalizedString("Continue", comment: "")
    }

    private var primaryButtonIcon: String {
        if isEmptyFirstInstallStepOne {
            return "arrow.down.circle.fill"
        }
        if isUnselectedWithSavedStepOne {
            return "square.grid.2x2.fill"
        }
        return currentStep == .reviewAndImport ? "sparkles" : "arrow.right"
    }
}
