import SwiftUI

package struct EmptyStateView: View {
    private let message: ListMessage

    private static let iconSize: CGFloat = 28
    private static let textWidth: CGFloat = 360

    package init(message: ListMessage) {
        self.message = message
    }

    package var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: Space.l)
            content
            Spacer(minLength: Space.l)
            Spacer(minLength: Space.l)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var content: some View {
        VStack(spacing: Space.s) {
            Image(systemName: message.systemImage)
                .font(.system(size: Self.iconSize))
                .foregroundStyle(.tertiary)
                .padding(.bottom, Space.xs)
            Text(message.title)
                .font(Typo.title)
                .multilineTextAlignment(.center)
            if message.description.isEmpty == false {
                Text(message.description)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            if let actionTitle = message.actionTitle, let action = message.action {
                Button(actionTitle, action: action)
                    .controlSize(.small)
                    .padding(.top, Space.xs)
            }
        }
        .frame(maxWidth: Self.textWidth)
        .padding(.horizontal, Space.l)
    }
}

#Preview("Empty") {
    EmptyStateView(message: ListMessage("No AI sessions", systemImage: "sparkles", description: "Sessions of Claude and Codex in this project show here."))
        .frame(width: 480, height: 360)
}

#Preview("Failure") {
    EmptyStateView(message: .failure("Cannot read worktrees", description: "git worktree list failed") {})
        .frame(width: 480, height: 360)
}

#Preview("No results") {
    EmptyStateView(message: .noResults(for: "ABC-26"))
        .frame(width: 480, height: 360)
}
