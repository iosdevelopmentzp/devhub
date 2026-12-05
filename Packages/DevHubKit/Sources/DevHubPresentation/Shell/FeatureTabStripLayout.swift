import SwiftUI
import DevHubDomain
import DevHubUI

struct FeatureTabStripLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideals = subviews.map { $0.sizeThatFits(.unspecified) }
        let height = ideals.map(\.height).max() ?? 0
        guard let width = proposal.width, width.isFinite else {
            return CGSize(width: Self.idealWidth(of: ideals.map(\.width), spacing: spacing), height: height)
        }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let ideals = subviews.map { $0.sizeThatFits(.unspecified).width }
        let widths = Self.widths(for: ideals, available: bounds.width, spacing: spacing)
        var x = bounds.minX
        for (subview, width) in zip(subviews, widths) {
            subview.place(
                at: CGPoint(x: x, y: bounds.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: width, height: bounds.height)
            )
            x += width + spacing
        }
    }

    static func idealWidth(of widths: [CGFloat], spacing: CGFloat) -> CGFloat {
        widths.reduce(0, +) + spacing * CGFloat(max(widths.count - 1, 0))
    }

    static func widths(for ideals: [CGFloat], available: CGFloat, spacing: CGFloat) -> [CGFloat] {
        guard ideals.isEmpty == false else { return [] }
        let room = max(available - spacing * CGFloat(ideals.count - 1), 0)
        var wide: Set<Int> = []
        var share = room / CGFloat(ideals.count)
        while true {
            let newlyWide = ideals.indices.filter { wide.contains($0) == false && ideals[$0] > share }
            guard newlyWide.isEmpty == false else { break }
            wide.formUnion(newlyWide)
            let narrowCount = ideals.count - wide.count
            guard narrowCount > 0 else { break }
            share = (room - wide.map { ideals[$0] }.reduce(0, +)) / CGFloat(narrowCount)
        }
        return ideals.indices.map { wide.contains($0) ? ideals[$0] : share }
    }
}
