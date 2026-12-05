import SwiftUI

package extension View {

    func contentColumn(maxWidth: CGFloat = Space.contentMaxWidth) -> some View {
        frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}
