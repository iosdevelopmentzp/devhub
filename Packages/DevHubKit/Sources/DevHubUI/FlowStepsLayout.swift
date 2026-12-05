import SwiftUI

struct FlowStepsLayout: Layout {
    let style: FlowStepsStyle
    let count: Int

    struct Cache {
        var labels: [CGSize]
    }

    func makeCache(subviews: Subviews) -> Cache {
        Cache(labels: (0..<count).map { subviews[count + $0].sizeThatFits(.unspecified) })
    }

    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = makeCache(subviews: subviews)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        guard count > 0 else { return .zero }
        let available = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let widths = cache.labels.map(\.width)
        let showsLabels = FlowStepsFit.showsLabels(style: style, labelWidths: widths, available: available)
        let labelHeight = showsLabels ? cache.labels.map(\.height).max() ?? 0 : 0
        switch style {
        case .regular:
            let width = available ?? FlowStepsFit.columnsIdealWidth(style: style, labelWidths: widths)
            let height = style.circleSide + (showsLabels ? FlowStepsFit.labelSpacing + labelHeight : 0)
            return CGSize(width: width, height: height)
        case .compact, .marks:
            let connector = FlowStepsFit.connector(style: style, labelWidths: widths, showsLabels: showsLabels, available: available)
            let width = FlowStepsFit.inlineWidth(style: style, labelWidths: widths, showsLabels: showsLabels, connector: connector)
            return CGSize(width: width, height: max(style.circleSide, labelHeight))
        }
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        guard count > 0 else { return }
        let widths = cache.labels.map(\.width)
        let showsLabels = FlowStepsFit.showsLabels(style: style, labelWidths: widths, available: bounds.width)
        switch style {
        case .regular:
            placeColumns(in: bounds, subviews: subviews, cache: cache, showsLabels: showsLabels)
        case .compact, .marks:
            let connector = FlowStepsFit.connector(style: style, labelWidths: widths, showsLabels: showsLabels, available: bounds.width)
            placeInline(in: bounds, subviews: subviews, cache: cache, showsLabels: showsLabels, connector: connector)
        }
    }

    private func placeColumns(in bounds: CGRect, subviews: Subviews, cache: Cache, showsLabels: Bool) {
        let column = bounds.width / CGFloat(count)
        let radius = style.circleSide / 2
        let centerY = bounds.minY + radius
        let center = { (index: Int) in bounds.minX + column * (CGFloat(index) + 0.5) }
        for index in 0..<count {
            placeCircle(subviews[index], at: CGPoint(x: center(index), y: centerY), anchor: .center)
            let label = subviews[count + index]
            if showsLabels {
                let top = CGPoint(x: center(index), y: bounds.minY + style.circleSide + FlowStepsFit.labelSpacing)
                label.place(at: top, anchor: .top, proposal: ProposedViewSize(cache.labels[index]))
            } else {
                label.place(at: CGPoint(x: center(index), y: centerY), anchor: .center, proposal: .zero)
            }
        }
        for index in 0..<(count - 1) {
            let start = center(index) + radius + FlowStepsFit.connectorInset
            let end = center(index + 1) - radius - FlowStepsFit.connectorInset
            placeConnector(subviews[2 * count + index], from: start, length: end - start, y: centerY)
        }
    }

    private func placeInline(in bounds: CGRect, subviews: Subviews, cache: Cache, showsLabels: Bool, connector: CGFloat) {
        let centerY = bounds.midY
        var x = bounds.minX
        for index in 0..<count {
            placeCircle(subviews[index], at: CGPoint(x: x, y: centerY), anchor: .leading)
            x += style.circleSide
            let label = subviews[count + index]
            if showsLabels {
                x += FlowStepsFit.inlineSpacing
                label.place(at: CGPoint(x: x, y: centerY), anchor: .leading, proposal: ProposedViewSize(cache.labels[index]))
                x += cache.labels[index].width
            } else {
                label.place(at: CGPoint(x: x, y: centerY), anchor: .leading, proposal: .zero)
            }
            guard index < count - 1 else { continue }
            let inset = style == .marks ? 0 : FlowStepsFit.connectorInset
            placeConnector(subviews[2 * count + index], from: x + inset, length: connector - 2 * inset, y: centerY)
            x += connector
        }
    }

    private func placeCircle(_ circle: LayoutSubview, at point: CGPoint, anchor: UnitPoint) {
        circle.place(at: point, anchor: anchor, proposal: ProposedViewSize(width: style.circleSide, height: style.circleSide))
    }

    private func placeConnector(_ connector: LayoutSubview, from x: CGFloat, length: CGFloat, y: CGFloat) {
        connector.place(at: CGPoint(x: x, y: y), anchor: .leading, proposal: ProposedViewSize(width: max(length, 0), height: style.lineWidth))
    }
}
