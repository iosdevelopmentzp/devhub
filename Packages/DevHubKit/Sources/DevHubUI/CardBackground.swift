import SwiftUI

package struct CardBackground: View {
    package init() {}

    package var body: some View {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
            .fill(Theme.surface)
            .shadow(color: Theme.shadow.opacity(0.6), radius: 2, y: 1)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Theme.border)
            )
    }
}
