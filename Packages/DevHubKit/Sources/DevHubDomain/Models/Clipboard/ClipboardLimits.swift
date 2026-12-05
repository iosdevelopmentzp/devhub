import Foundation

package struct ClipboardLimits: Hashable, Sendable {
    package let textBytes: Int
    package let textCount: Int
    package let imageBytes: Int
    package let imageCount: Int

    package init(textBytes: Int, textCount: Int, imageBytes: Int, imageCount: Int) {
        self.textBytes = textBytes
        self.textCount = textCount
        self.imageBytes = imageBytes
        self.imageCount = imageCount
    }

    package static let standard = ClipboardLimits(textBytes: 100_000, textCount: 200, imageBytes: 10_000_000, imageCount: 50)

    package func maxBytes(for kind: ClipboardKind) -> Int {
        switch kind {
        case .text: textBytes
        case .image: imageBytes
        }
    }

    package func maxCount(for kind: ClipboardKind) -> Int {
        switch kind {
        case .text: textCount
        case .image: imageCount
        }
    }
}
