import SwiftUI

package struct PanelCard<Content: View>: View {
    package let content: Content

    package init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    package var body: some View {
        content
            .padding(Space.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CardBackground())
    }
}

#Preview {
    PanelCard {
        Text("A card holds a summary or a control block.")
            .font(Typo.body)
    }
    .padding()
    .frame(width: 420)
    .background(Theme.base)
}
