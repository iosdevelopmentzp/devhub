import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsAnchorBar: View {
    let words: CodeHostWords
    let onSelect: (SettingsSectionID) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.s - 2) {
                ForEach(SettingsSectionID.allCases) { section in
                    SettingsAnchorChip(title: section.anchorTitle(words), systemImage: section.systemImage) {
                        onSelect(section)
                    }
                }
            }
            .padding(.horizontal, Space.gutter)
            .padding(.vertical, Space.s)
        }
        .background(Theme.base)
    }
}

#Preview {
    SettingsAnchorBar(words: .gitHub) { _ in }
        .frame(width: 640)
}
