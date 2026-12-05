import Foundation

enum PullRequestDetailsLayout {
    static let attentionStackWidth: CGFloat = 660

    static func columnWidth(forWidth width: CGFloat, padding: CGFloat, maxColumnWidth: CGFloat) -> CGFloat {
        min(max(width - 2 * padding, 0), maxColumnWidth)
    }

    static func stacksAttention(width columnWidth: CGFloat) -> Bool {
        columnWidth < attentionStackWidth
    }
}
