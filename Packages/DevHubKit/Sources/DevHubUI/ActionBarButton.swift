import SwiftUI

package struct ActionBarButton: View {
    package let item: ActionItem
    package let showsTitle: Bool

    package init(item: ActionItem, showsTitle: Bool) {
        self.item = item
        self.showsTitle = showsTitle
    }

    package var body: some View {
        styled
            .fixedSize()
            .disabled(item.isDisabled)
            .hint(showsTitle ? item.hint : "\(item.title)\n\(item.hint)")
    }

    @ViewBuilder
    private var styled: some View {
        if item.isProminent {
            button
                .buttonStyle(AccentButtonStyle())
        } else {
            button
                .tint(item.tint)
        }
    }

    private var button: some View {
        Button(action: item.action) {
            if showsTitle {
                Label(item.title, systemImage: item.systemImage)
            } else {
                Label(item.title, systemImage: item.systemImage)
                    .labelStyle(.iconOnly)
            }
        }
    }
}

#Preview {
    ActionBar(items: [
        ActionItem("Fetch", systemImage: "arrow.down.circle", hint: "git fetch", priority: 1, isDisabled: false) {},
        ActionItem("Push", systemImage: "arrow.up", hint: "git push", priority: 2, isDisabled: false) {},
        ActionItem("Commit", systemImage: "checkmark", hint: "git commit", priority: 3, isDisabled: false, isProminent: true) {}
    ])
    .controlSize(.small)
    .padding(Space.gutter)
}
