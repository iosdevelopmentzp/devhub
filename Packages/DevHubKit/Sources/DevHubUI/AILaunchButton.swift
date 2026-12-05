import AppKit
import SwiftUI

package struct AILaunchButton: View {
    package let label: String
    package let shortLabel: String
    package let toolName: String
    package let state: AILaunchState
    package let hint: String
    package var largestForm: AILaunchButtonForm = .full
    package let onLaunch: () -> Void
    package let onOptions: () -> Void

    package init(
        label: String,
        shortLabel: String,
        toolName: String,
        state: AILaunchState,
        hint: String,
        largestForm: AILaunchButtonForm = .full,
        onLaunch: @escaping () -> Void,
        onOptions: @escaping () -> Void
    ) {
        self.label = label
        self.shortLabel = shortLabel
        self.toolName = toolName
        self.state = state
        self.hint = hint
        self.largestForm = largestForm
        self.onLaunch = onLaunch
        self.onOptions = onOptions
    }

    package var body: some View {
        AILaunchButtonLayout(largest: largestForm) {
            capsule(.full)
            capsule(.short)
            AILaunchIconButton(label: label, state: state, onPrimary: launch)
                .fixedSize()
                .frame(minWidth: 0, minHeight: 0)
                .clipped()
        }
        .hint(state.hint(hint))
    }

    private func capsule(_ form: AILaunchButtonForm) -> some View {
        AILaunchCapsule(
            title: state.title(label: label, shortLabel: shortLabel, form: form),
            toolName: state.showsToolName(form: form) ? toolName : nil,
            state: state,
            onPrimary: launch,
            onOptions: options
        )
        .fixedSize()
        .frame(minWidth: 0, minHeight: 0)
        .clipped()
    }

    private func launch() {
        guard state.isInteractive else { return }
        if NSEvent.modifierFlags.contains(.option) {
            onOptions()
        } else {
            onLaunch()
        }
    }

    private func options() {
        guard state.isInteractive else { return }
        onOptions()
    }
}

#Preview {
    let hint = "Opens Claude Code in cmux, in ⌂ feature/ABC-123-short-title. Sends 3 errors and the build log (1,240 lines). ⌥-click to check or change it first."
    let states: [(String, AILaunchState)] = [
        ("Ready", .ready),
        ("Preparing", .preparing(progress: "Opening cmux…")),
        ("Session exists", .sessionExists(label: "Resume in Claude", shortLabel: "Resume")),
        ("Not possible", .unavailable(reason: "claude is not installed. See Settings → Doctor"))
    ]
    Grid(alignment: .leading, horizontalSpacing: Space.l, verticalSpacing: Space.m) {
        GridRow {
            Text("")
            Text("Full")
            Text("Short, row size")
            Text("Icon")
            Text("Fit in 120 pt")
        }
        .font(Typo.label.weight(.semibold))
        .foregroundStyle(.secondary)
        ForEach(states, id: \.0) { title, state in
            GridRow {
                Text(title)
                    .font(Typo.label)
                    .foregroundStyle(.secondary)
                AILaunchButton(label: "Fix 3 errors", shortLabel: "Fix", toolName: "Claude", state: state, hint: hint, onLaunch: {}, onOptions: {})
                AILaunchButton(label: "Fix 3 errors", shortLabel: "Fix", toolName: "Claude", state: state, hint: hint, largestForm: .short, onLaunch: {}, onOptions: {})
                    .controlSize(.small)
                AILaunchButton(label: "Fix 3 errors", shortLabel: "Fix", toolName: "Claude", state: state, hint: hint, largestForm: .icon, onLaunch: {}, onOptions: {})
                AILaunchButton(label: "Fix 3 errors", shortLabel: "Fix", toolName: "Claude", state: state, hint: hint, onLaunch: {}, onOptions: {})
                    .frame(width: 120, alignment: .leading)
            }
        }
    }
    .padding(Space.gutter)
    .background(Theme.surface)
}
