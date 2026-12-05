import SwiftUI
import DevHubDomain
import DevHubUI

struct ConfigActionPrompt: View {
    @Environment(ConfigActionsStore.self) private var store

    let pending: PendingConfigAction

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if let runsIn = store.runsIn(for: pending) {
                Label {
                    Text("Runs in: \(runsIn.sentence)")
                        .lineLimit(1)
                        .truncationMode(.middle)
                } icon: {
                    Image(systemName: runsIn.icon)
                        .foregroundStyle(runsIn.tint.color)
                }
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .hint(runsIn.hint)
            }
            ForEach(pending.action.config.inputs ?? []) { input in
                ConfigActionInputField(input: input, value: binding(for: input), recent: recent(for: input))
            }
            if let preview = store.copyPreview(for: pending) {
                Text(preview)
                    .font(Typo.mono)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Space.s - 2)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                    .hint("What \(runTitle) puts on the clipboard")
            }
            if let confirm = store.confirmation(for: pending) {
                InlineConfirmation(
                    confirm,
                    confirmTitle: runTitle,
                    confirmRole: nil,
                    systemImage: "questionmark.circle.fill",
                    tint: pending.action.config.tint == .red ? .red : .accentColor,
                    onCancel: { store.cancelPending() },
                    onConfirm: { store.confirmPending() }
                )
            } else {
                HStack {
                    Spacer()
                    Button("Cancel") {
                        store.cancelPending()
                    }
                    Button(runTitle) {
                        store.confirmPending()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .controlSize(.small)
            }
        }
        .padding(Space.s)
        .background(Theme.base, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
    }

    private var runTitle: String {
        pending.action.config.run.copyTemplate == nil ? "Run" : "Copy"
    }

    private func binding(for input: ActionInput) -> Binding<String> {
        Binding(
            get: { store.pending?.inputs[input.key] ?? "" },
            set: { store.setInput($0, for: input.key) }
        )
    }

    private func recent(for input: ActionInput) -> RecentInputValues? {
        guard input.recent == true else { return nil }
        let scope = store.actionScope(pending.action.id)
        return RecentInputValues(
            values: store.recentValues(for: input.key, scope: scope),
            forget: { store.forgetRecent($0, for: input.key, scope: scope) }
        )
    }
}

#Preview {
    ConfigActionPrompt(pending: PendingConfigAction(
        action: ResolvedAction(
            config: ActionConfig(id: "x", title: "Example", run: .copy("hello {name}", open: nil), inputs: [ActionInput(key: "name", title: "Name", type: .text, recent: true)], confirm: "Copy it?"),
            origin: ActionOrigin(layer: .project, directory: "/repo/.devhub", fileName: "actions/x.json", isHeaderScript: false, isExecutable: true)
        ),
        slot: "preview",
        item: .none,
        inputs: ["name": "sam"]
    ))
    .padding()
    .previewEnvironment()
}
