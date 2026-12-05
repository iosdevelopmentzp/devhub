import SwiftUI

package struct BackBar<Trailing: View>: View {
    private let title: String
    private let action: () -> Void
    private let trailing: Trailing

    private static var height: CGFloat { 36 }

    package init(_ title: String, action: @escaping () -> Void, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.action = action
        self.trailing = trailing()
    }

    package var body: some View {
        HStack(spacing: Space.s) {
            Button(action: action) {
                Label(title, systemImage: "chevron.left")
                    .font(Typo.rowTitle)
                    .foregroundStyle(Color.accentColor)
                    .lineLimit(1)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.cancelAction)
            .hint("Back to \(title) (Esc)")
            Spacer(minLength: Space.s)
            trailing
        }
        .frame(minHeight: Self.height)
        .padding(.horizontal, Space.gutter)
        .background(Theme.base)
    }
}

package extension BackBar where Trailing == EmptyView {

    init(_ title: String, action: @escaping () -> Void) {
        self.init(title, action: action) {
            EmptyView()
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        BackBar("Pull Requests", action: {}) {
            Text("#1842")
                .font(Typo.meta)
                .foregroundStyle(.secondary)
        }
        Divider()
        BackBar("Tickets", action: {})
        Divider()
        Spacer()
    }
    .frame(width: 640, height: 160)
    .background(Theme.surface)
}
