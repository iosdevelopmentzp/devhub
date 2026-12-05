import SwiftUI
import DevHubDomain
import DevHubUI

struct ListeningPortsToolbar: View {
    let countText: String
    let isLoading: Bool
    let onRefresh: () -> Void

    var body: some View {
        ScreenToolbar {
            Text(countText)
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .fixedSize()
        } trailing: {
            TabSearchField()
            IconButton(systemImage: "arrow.clockwise", help: "Read the open ports again (lsof)", action: onRefresh)
                .disabled(isLoading)
        }
    }
}

#Preview {
    ListeningPortsToolbar(countText: "5 ports", isLoading: false, onRefresh: {})
        .frame(width: 640)
        .previewEnvironment()
}
