import SwiftUI

/// Sleek frameless 4-segment floating progress rail directly beneath the Large Title
/// (zero unnecessary card wrapper, echoing the Phonetic Glass Studio Dark/Light design).
struct StepProgressBar: View {
    let currentStep: ImportStep

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(ImportStep.allCases) { step in
                    let isReached = step.rawValue <= currentStep.rawValue
                    let isCurrent = step == currentStep
                    Capsule()
                        .fill(
                            isCurrent
                                ? StudioPalette.accentBlue
                                : (isReached ? StudioPalette.accentBlue.opacity(0.45) : StudioPalette.medallionFill)
                        )
                        .frame(height: 5)
                        .animation(.snappy(duration: 0.28), value: currentStep)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(currentStep.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.primary)

                Spacer(minLength: 8)

                Text(
                    String(
                        format: NSLocalizedString("Step %d of %d", comment: ""),
                        currentStep.rawValue + 1,
                        ImportStep.allCases.count
                    )
                )
                .font(.caption.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 2)
        }
    }
}

// MARK: - ImportStep short title extension

extension ImportStep {
    var shortTitle: String {
        switch self {
        case .selectPackage:
            return StepProgressBarStrings.package
        case .selectMode:
            return StepProgressBarStrings.mode
        case .configureSelection:
            return StepProgressBarStrings.config
        case .reviewAndImport:
            return StepProgressBarStrings.import
        }
    }
}

private enum StepProgressBarStrings {
    static let package = String(localized: "Package")
    static let mode = String(localized: "Mode")
    static let config = String(localized: "Config")
    static let `import` = String(localized: "Import")
}

#Preview {
    VStack(spacing: 16) {
        StepProgressBar(currentStep: .selectPackage)
        StepProgressBar(currentStep: .selectMode)
        StepProgressBar(currentStep: .configureSelection)
        StepProgressBar(currentStep: .reviewAndImport)
    }
    .padding()
    .background(StudioPalette.canvas)
}
