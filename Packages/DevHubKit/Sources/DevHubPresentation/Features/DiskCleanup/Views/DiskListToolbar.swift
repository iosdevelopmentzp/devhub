import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskListToolbar: View {
    let onSelect: (DiskCleanupPreset) -> Void

    var body: some View {
        ScreenToolbar {
            Text("Select")
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(.secondary)
                .fixedSize()
            Button("Recommended") { onSelect(.recommended) }
                .buttonStyle(LinkButtonStyle(.accent))
                .fixedSize()
                .hint("Leftovers that nothing uses: DerivedData of deleted projects, unavailable simulators, simulator logs")
            Button("All Safe") { onSelect(.safe) }
                .buttonStyle(LinkButtonStyle(.accent))
                .fixedSize()
                .hint("Everything that a tool makes or downloads again. Not archives, simulator data or runtimes")
            Button("None") { onSelect(.none) }
                .buttonStyle(LinkButtonStyle(.accent))
                .fixedSize()
                .hint("Clears the selection")
        } trailing: {
            TabSearchField()
        }
    }
}

#Preview {
    DiskListToolbar(onSelect: { _ in })
        .frame(width: 640)
        .previewEnvironment()
}
