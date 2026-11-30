import SwiftUI

struct ImportModeSelectionSection: View {
    let selectedMode: AvatarImportMode
    let onSelectMode: (AvatarImportMode) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitleHeader(String(localized: "Choose Mode"))

            GlassSectionCard(cornerRadius: 26, padding: 14) {
                VStack(spacing: 4) {
                    ForEach(Array(AvatarImportMode.allCases.enumerated()), id: \.element) { index, mode in
                        ImportModeButton(
                            mode: mode,
                            isSelected: selectedMode == mode,
                            action: {
                                HapticManager.selection()
                                onSelectMode(mode)
                            }
                        )

                        if index < AvatarImportMode.allCases.count - 1 {
                            InsetRowDivider()
                        }
                    }
                }
            }
        }
    }
}
