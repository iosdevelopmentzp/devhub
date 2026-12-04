import SwiftUI
import DevHubDomain
import DevHubUI

struct CommandLineInputField: View {
    @Environment(CommandLineStore.self) private var commandLine

    let model: CommandLineModel

    @FocusState private var isFocused: Bool

    var body: some View {
        @Bindable var commandLine = commandLine
        HStack(spacing: 8) {
            Text("$")
                .font(.callout.monospaced().weight(.semibold))
                .foregroundStyle(.secondary)
            TextField("Command, for example git reflog -20", text: $commandLine.draft)
                .textFieldStyle(.plain)
                .font(.callout.monospaced())
                .focused($isFocused)
                .disabled(model.isRunning)
                .onSubmit { commandLine.submit() }
                .onKeyPress(.upArrow) {
                    commandLine.showOlderCommand()
                    return .handled
                }
                .onKeyPress(.downArrow) {
                    commandLine.showNewerCommand()
                    return .handled
                }
            if model.isRunning {
                Button("Stop", systemImage: "stop.fill") { commandLine.stop() }
                    .controlSize(.small)
                    .fixedSize()
                    .keyboardShortcut(".", modifiers: .command)
                    .hint("Stop the command (⌘.). DevHub sends SIGTERM to it and to every process it started")
            } else {
                Button("Run", systemImage: "return") { commandLine.submit() }
                    .controlSize(.small)
                    .fixedSize()
                    .disabled(model.canRun == false)
                    .hint("Run the command with zsh -c in the folder above (Return)")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(isFocused ? Color.accentColor.opacity(0.6) : Theme.border))
        .onAppear { isFocused = true }
        .onChange(of: commandLine.focusRequest) { isFocused = true }
        .onChange(of: model.isRunning) { _, isRunning in
            guard isRunning == false else { return }
            isFocused = true
        }
    }
}

#Preview {
    CommandLineInputField(model: .preview)
        .padding()
        .previewEnvironment()
}
