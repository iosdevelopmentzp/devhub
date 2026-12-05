import Foundation

package struct ClipboardImageInfo: Hashable, Codable, Sendable {
    package let width: Int
    package let height: Int

    package init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}
