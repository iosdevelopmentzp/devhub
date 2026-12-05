import CoreGraphics

package enum CommentBubbleMetrics {
    package static let lineWidth: CGFloat = 2

    package static func avatarSide(isCompact: Bool) -> CGFloat {
        isCompact ? 20 : 24
    }
}
