import SwiftUI
import DevHubDomain
import DevHubUI

struct FooterView: View {
    @Environment(BuildStore.self) private var build
    @Environment(\.isPinnedWindow) private var isPinnedWindow

    private static let height: CGFloat = 28

    var body: some View {
        HStack(spacing: Space.s) {
            BuildStatusLabel(phase: build.state.phase)
            OperationsIndicator()
            UpdateIndicator()
            Spacer(minLength: Space.s)
            CommandLineToggle()
            OutputToggle()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .controlSize(.small)
            .keyboardShortcut("q")
            if isPinnedWindow == false {
                ResizeGrip()
            }
        }
        .padding(.horizontal, Space.gutter)
        .frame(height: Self.height)
        .background(PanelDragArea())
    }
}

#Preview {
    FooterView()
        .previewEnvironment()
}
