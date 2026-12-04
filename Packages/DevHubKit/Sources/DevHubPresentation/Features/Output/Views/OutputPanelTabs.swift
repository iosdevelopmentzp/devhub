import SwiftUI
import DevHubDomain
import DevHubUI

struct OutputPanelTabs: View {
    @Environment(OutputPanelState.self) private var output

    var body: some View {
        @Bindable var output = output
        Picker("Bottom panel", selection: $output.mode) {
            Text("Output").tag(OutputPanelMode.output)
            Text("Command Line").tag(OutputPanelMode.commandLine)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.small)
        .fixedSize()
        .hint("Output: every command DevHub runs (⇧⌘O). Command Line: run your own command in the current checkout (⌃`)")
    }
}

#Preview {
    OutputPanelTabs()
        .padding()
        .previewEnvironment()
}
