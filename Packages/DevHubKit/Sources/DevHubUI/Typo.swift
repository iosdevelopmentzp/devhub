import SwiftUI

package enum Typo {
    package static let display = Font.system(size: 20, weight: .semibold)
    package static let title = Font.system(size: 15, weight: .semibold)
    package static let rowTitle = Font.system(size: 13, weight: .semibold)
    package static let body = Font.system(size: 13)
    package static let bodyLineSpacing: CGFloat = 3
    package static let label = Font.system(size: 12)
    package static let meta = Font.system(size: 11)
    package static let micro = Font.system(size: 10, weight: .semibold)
    package static let mono = Font.system(size: 11, design: .monospaced)
}
