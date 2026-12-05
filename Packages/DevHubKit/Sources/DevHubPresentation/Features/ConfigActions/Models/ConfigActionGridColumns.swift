import CoreGraphics
import DevHubUI

enum ConfigActionGridColumns {
    static let minimumTileWidth: CGFloat = 190

    static func tiles(width: CGFloat) -> Int {
        max(1, Int((width + Space.s) / (minimumTileWidth + Space.s)))
    }

    static func cards(width: CGFloat) -> Int {
        columns(width: width, threshold: 900, base: 2, step: 300)
    }

    static func inputs(width: CGFloat, count: Int) -> Int {
        guard count > 0 else { return 1 }
        return min(count, columns(width: width, threshold: 600, base: 2, step: 300))
    }

    private static func columns(width: CGFloat, threshold: CGFloat, base: Int, step: CGFloat) -> Int {
        guard width >= threshold else { return base }
        return base + 1 + Int((width - threshold) / step)
    }
}
