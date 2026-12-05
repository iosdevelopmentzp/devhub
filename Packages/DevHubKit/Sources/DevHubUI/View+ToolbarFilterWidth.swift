import SwiftUI

package extension View {

    func toolbarFilterWidth() -> some View {
        frame(minWidth: FilterWidth.minimum, idealWidth: FilterWidth.maximum, maxWidth: FilterWidth.maximum)
    }
}

private enum FilterWidth {
    static let minimum: CGFloat = 140
    static let maximum: CGFloat = 220
}
