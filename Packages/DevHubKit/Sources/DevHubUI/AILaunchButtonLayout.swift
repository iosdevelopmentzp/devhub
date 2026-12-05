import SwiftUI

struct AILaunchButtonLayout: Layout {
    let largest: AILaunchButtonForm

    private static let order: [AILaunchButtonForm] = [.full, .short, .icon]

    func makeCache(subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(.unspecified) }
    }

    func updateCache(_ cache: inout [CGSize], subviews: Subviews) {
        cache = makeCache(subviews: subviews)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGSize]) -> CGSize {
        size(of: form(width: proposal.width, cache: cache), cache: cache)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGSize]) {
        let chosen = form(width: bounds.width, cache: cache)
        for (index, form) in Self.order.enumerated() where index < subviews.count {
            let isChosen = form == chosen
            subviews[index].place(
                at: CGPoint(x: bounds.minX, y: bounds.midY),
                anchor: .leading,
                proposal: isChosen ? ProposedViewSize(size(of: form, cache: cache)) : .zero
            )
        }
    }

    private func form(width: CGFloat?, cache: [CGSize]) -> AILaunchButtonForm {
        AILaunchButtonFit.form(
            largest: largest,
            fullWidth: size(of: .full, cache: cache).width,
            shortWidth: size(of: .short, cache: cache).width,
            available: width
        )
    }

    private func size(of form: AILaunchButtonForm, cache: [CGSize]) -> CGSize {
        guard let index = Self.order.firstIndex(of: form), index < cache.count else { return .zero }
        return cache[index]
    }
}
