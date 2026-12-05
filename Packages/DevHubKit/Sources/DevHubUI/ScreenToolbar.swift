import SwiftUI

package struct ScreenToolbar<Leading: View, Trailing: View, Actions: View>: View {
    private let hasActions: Bool
    private let leading: Leading
    private let trailing: Trailing
    private let actions: Actions

    package static var rowHeight: CGFloat { 44 }
    private static var actionsHeight: CGFloat { 36 }

    package init(
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder actions: () -> Actions
    ) {
        self.hasActions = true
        self.leading = leading()
        self.trailing = trailing()
        self.actions = actions()
    }

    package var body: some View {
        VStack(spacing: 0) {
            if hasActions {
                HStack(spacing: Space.s) {
                    actions
                    Spacer(minLength: 0)
                }
                .frame(minHeight: Self.actionsHeight)
                .padding(.top, Space.xs)
            }
            HStack(spacing: Space.s) {
                leading
                Spacer(minLength: Space.s)
                trailing
            }
            .frame(minHeight: Self.rowHeight)
        }
        .controlSize(.small)
        .padding(.horizontal, Space.gutter)
        .background(Theme.base)
    }
}

package extension ScreenToolbar where Actions == EmptyView {

    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.hasActions = false
        self.leading = leading()
        self.trailing = trailing()
        self.actions = EmptyView()
    }
}

#Preview {
    @Previewable @State var text = ""
    VStack(spacing: 0) {
        ScreenToolbar {
            Text("7 worktrees")
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .fixedSize()
        } trailing: {
            SearchField(prompt: "Filter worktrees", text: $text)
                .toolbarFilterWidth()
            IconButton(systemImage: "arrow.clockwise", help: "Refresh") {}
        }
        Divider()
        ScreenToolbar {
            Text("Process: ExampleApp")
                .font(Typo.meta)
                .fixedSize()
        } trailing: {
            CountBadge(1_204)
            SearchField(prompt: "Filter logs", text: $text)
                .toolbarFilterWidth()
        } actions: {
            Button("Start", systemImage: "play.fill") {}
            Button("Clear", systemImage: "trash") {}
        }
        Divider()
        Spacer()
    }
    .frame(width: 640, height: 220)
    .background(Theme.surface)
}
