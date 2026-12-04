import SwiftUI
import DevHubDomain
import DevHubUI

struct CommandLineView: View {
    @Environment(CommandLineStore.self) private var commandLine
    @Environment(OutputPanelState.self) private var output
    @Environment(AppActions.self) private var appActions
    @Environment(Toaster.self) private var toaster

    var body: some View {
        let model = CommandLineMapper.model(
            run: commandLine.current,
            lines: commandLine.lines,
            receivedLineCount: commandLine.receivedLineCount,
            location: commandLine.location,
            draft: commandLine.draft
        )
        VStack(spacing: 0) {
            header(model)
            Divider()
            input(model)
            Divider()
            result(model)
        }
    }

    private func header(_ model: CommandLineModel) -> some View {
        ToolbarBar(verticalPadding: 6) {
            HStack(spacing: 8) {
                OutputPanelTabs()
                Spacer(minLength: 8)
                if let status = model.statusText {
                    HStack(spacing: 4) {
                        if model.isRunning {
                            ProgressView()
                                .controlSize(.mini)
                        } else if let icon = model.statusIcon {
                            Image(systemName: icon)
                                .foregroundStyle(model.statusTint.color)
                        }
                        Text(status)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .hint(model.statusHint ?? status)
                }
                IconButton(systemImage: "terminal", help: "Open \(model.folderText) in your terminal app, for interactive commands") {
                    appActions.openTerminal(at: model.folderPath)
                }
                IconButton(systemImage: "doc.on.doc", help: "Copy the command and its output") {
                    toaster.copy([model.commandText, model.output].compactMap { $0 }.joined(separator: "\n"), label: "Command and output")
                }
                .disabled(model.commandText == nil)
                IconButton(systemImage: "trash", help: "Clear the output") {
                    commandLine.clear()
                }
                .disabled(model.canClear == false)
                IconButton(systemImage: "chevron.down", help: "Hide the command line (⌃`)") {
                    output.isVisible = false
                }
            }
        }
    }

    private func input(_ model: CommandLineModel) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "folder")
                    .foregroundStyle(.secondary)
                    .hint(model.locationHint)
                Text(model.folderText)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.head)
                    .copyOnClick(model.folderPath, label: "Folder")
                if let branch = model.branchText {
                    Tag(branch, tint: Tint.blue.color, systemImage: "arrow.triangle.branch")
                }
                Spacer(minLength: 0)
            }
            CommandLineInputField(model: model)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: model.inputHintIcon)
                    .foregroundStyle(model.inputHintTint.color)
                Text(model.inputHint)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open in Terminal") {
                    appActions.openTerminal(at: model.folderPath)
                }
                .buttonStyle(LinkButtonStyle(.accent))
                .fixedSize()
            }
            .font(.caption2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Theme.base)
    }

    private func result(_ model: CommandLineModel) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let command = model.commandText {
                Text(command)
                    .font(.caption.monospaced().weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .hintWhenTruncated(command)
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
            }
            if let truncation = model.truncationText {
                Text(truncation)
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 14)
                    .padding(.top, 2)
            }
            if model.output.isEmpty {
                Text(model.emptyText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(14)
                Spacer(minLength: 0)
            } else {
                ReadOnlyTextView(text: model.output)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

#Preview {
    CommandLineView()
        .frame(height: 320)
        .previewEnvironment()
}
