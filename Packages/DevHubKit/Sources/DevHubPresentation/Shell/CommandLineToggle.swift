import SwiftUI
import DevHubDomain
import DevHubUI

struct CommandLineToggle: View {
    @Environment(OutputPanelState.self) private var output
    @Environment(CommandLineStore.self) private var commandLine
    @Environment(AppActions.self) private var appActions

    private var isShown: Bool {
        output.isVisible && output.mode == .commandLine
    }

    var body: some View {
        Button {
            if isShown {
                output.isVisible = false
            } else {
                appActions.showCommandLine()
            }
        } label: {
            HStack(spacing: Space.xs) {
                if commandLine.isRunning {
                    ProgressView()
                        .controlSize(.mini)
                }
                Image(systemName: "apple.terminal")
                Text("Command")
            }
        }
        .controlSize(.small)
        .keyboardShortcut("`", modifiers: .control)
        .hint("Show or hide the command line: run git log, git reflog or another command in the current checkout (⌃`)")
    }
}
