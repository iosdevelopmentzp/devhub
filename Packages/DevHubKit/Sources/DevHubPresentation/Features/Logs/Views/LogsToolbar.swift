import SwiftUI
import DevHubDomain
import DevHubUI

struct LogsToolbar: View {
    @Environment(LogsStore.self) private var logs
    @Environment(Toaster.self) private var toaster
    @Environment(ConfigActionsStore.self) private var configActions

    let stream: LogStream
    let visibleLines: [AppLogLine]

    var body: some View {
        let model = LogsToolbarMapper.model(stream: stream, visibleLineCount: visibleLines.count)
        return VStack(spacing: 0) {
            if configActions.actions(for: .logsToolbar).isEmpty == false {
                ConfigActionBar(placement: .logsToolbar, item: ActionItemContext(simulatorUDID: stream.id, simulatorName: stream.name))
                    .padding(.horizontal, Space.gutter)
                    .padding(.top, Space.s)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.base)
            }
            ViewThatFits(in: .horizontal) {
                oneRow(model)
                twoRows(model)
            }
        }
    }

    private func oneRow(_ model: LogsToolbarModel) -> some View {
        ScreenToolbar {
            streamControls
            levelMenu(model)
            lineCount(model)
        } trailing: {
            TabSearchField()
            listButtons(model)
        }
    }

    private func twoRows(_ model: LogsToolbarModel) -> some View {
        ScreenToolbar {
            levelMenu(model)
            lineCount(model)
        } trailing: {
            TabSearchField()
        } actions: {
            streamControls
            Spacer(minLength: Space.s)
            listButtons(model)
        }
    }

    @ViewBuilder
    private var streamControls: some View {
        TextField("Process", text: binding(\.process, logs.setProcess))
            .textFieldStyle(.roundedBorder)
            .font(Typo.mono)
            .frame(minWidth: 72, idealWidth: 72, maxWidth: 140)
            .hint("The app's executable name. Found from the installed app when empty.")
        TextField("Subsystem", text: binding(\.subsystem, logs.setSubsystem))
            .textFieldStyle(.roundedBorder)
            .font(Typo.mono)
            .frame(minWidth: 120, idealWidth: 120, maxWidth: 180)
            .hint("When set, the stream shows this subsystem instead of the process")
        runButton
    }

    private func levelMenu(_ model: LogsToolbarModel) -> some View {
        Menu {
            Picker("Level", selection: Binding(get: { stream.minimumLevel }, set: { logs.setLevel($0, for: stream.id) })) {
                ForEach(model.levelOptions) { option in
                    Text(option.title).tag(option.id)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Text(model.levelTitle)
                .font(Typo.label)
        }
        .menuStyle(.button)
        .fixedSize()
        .hint("Hide lines below this level")
    }

    private func lineCount(_ model: LogsToolbarModel) -> some View {
        HStack(spacing: Space.xs) {
            if stream.isRunning {
                StatusDot(color: Tint.green.color, isLive: true)
                    .hint("The stream is live")
            }
            Text(model.lineCountText)
                .font(Typo.meta)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            if let pending = model.pendingText {
                Text(pending)
                    .font(Typo.meta.weight(.medium))
                    .foregroundStyle(Tint.orange.color)
                    .hint("New lines wait while the list is paused")
            }
            if let dropped = model.droppedText {
                Text(dropped)
                    .font(Typo.meta)
                    .foregroundStyle(Tint.orange.color)
                    .hint("The list keeps the last \(LogStream.capacity) lines")
            }
        }
        .fixedSize()
    }

    private func listButtons(_ model: LogsToolbarModel) -> some View {
        HStack(spacing: 2) {
            ToggleIconButton(systemImage: "pause.fill", help: model.pauseHint, isOn: model.isPaused) {
                logs.setPaused(model.isPaused == false, for: stream.id)
            }
            IconButton(systemImage: "doc.on.doc", help: "Copy the visible lines") {
                toaster.copy(LogsToolbarMapper.transcript(for: visibleLines), label: model.copyLabel)
            }
            .disabled(model.canCopy == false)
            IconButton(systemImage: "trash", help: "Clear the list") {
                logs.clear(stream.id)
            }
            .disabled(model.canClear == false)
        }
    }

    @ViewBuilder
    private var runButton: some View {
        if stream.isRunning {
            Button("Stop", systemImage: "stop.fill") {
                logs.stop(stream.id)
            }
            .fixedSize()
            .hint("Stop xcrun simctl spawn … log stream")
        } else {
            Button("Start", systemImage: "play.fill") {
                logs.start(stream.id)
            }
            .buttonStyle(AccentButtonStyle())
            .fixedSize()
            .hint("Stream the app's system log live: xcrun simctl spawn <udid> log stream")
        }
    }

    private func binding(_ keyPath: KeyPath<LogStream, String>, _ set: @escaping (String, Simulator.ID) -> Void) -> Binding<String> {
        let id = stream.id
        return Binding(get: { stream[keyPath: keyPath] }, set: { set($0, id) })
    }
}

#Preview {
    LogsToolbar(stream: LogStream(id: "A", name: "iPhone 17", process: "App", subsystem: "", minimumLevel: .debug), visibleLines: [])
        .previewEnvironment()
}
