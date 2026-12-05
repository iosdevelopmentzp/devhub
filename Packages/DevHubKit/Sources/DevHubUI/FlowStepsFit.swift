import CoreGraphics

nonisolated enum FlowStepsFit {
    static let labelGap: CGFloat = 8
    static let labelSpacing: CGFloat = 4
    static let inlineSpacing: CGFloat = 5
    static let connectorInset: CGFloat = 3
    static let minimumConnector: CGFloat = 16
    static let maximumConnector: CGFloat = 48
    static let markConnector: CGFloat = 6

    static func showsLabels(style: FlowStepsStyle, labelWidths: [CGFloat], available: CGFloat?) -> Bool {
        switch style {
        case .marks:
            return false
        case .regular:
            guard let available else { return true }
            return columnsFit(labelWidths: labelWidths, available: available)
        case .compact:
            guard let available else { return true }
            return inlineWidth(style: style, labelWidths: labelWidths, showsLabels: true, connector: minimumConnector) <= available
        }
    }

    static func columnsFit(labelWidths: [CGFloat], available: CGFloat) -> Bool {
        guard let first = labelWidths.first, let last = labelWidths.last else { return true }
        let column = available / CGFloat(labelWidths.count)
        guard first <= column, last <= column else { return false }
        return zip(labelWidths, labelWidths.dropFirst()).allSatisfy { ($0 + $1) / 2 + labelGap <= column }
    }

    static func columnsIdealWidth(style: FlowStepsStyle, labelWidths: [CGFloat]) -> CGFloat {
        let widest = max(labelWidths.max() ?? 0, style.circleSide)
        return CGFloat(labelWidths.count) * (widest + labelGap)
    }

    static func connector(style: FlowStepsStyle, labelWidths: [CGFloat], showsLabels: Bool, available: CGFloat?) -> CGFloat {
        guard style != .marks else { return markConnector }
        guard labelWidths.count > 1 else { return 0 }
        guard let available else { return maximumConnector }
        let items = itemsWidth(style: style, labelWidths: labelWidths, showsLabels: showsLabels)
        let share = (available - items) / CGFloat(labelWidths.count - 1)
        return min(maximumConnector, max(share, showsLabels ? minimumConnector : markConnector))
    }

    static func inlineWidth(style: FlowStepsStyle, labelWidths: [CGFloat], showsLabels: Bool, connector: CGFloat) -> CGFloat {
        let items = itemsWidth(style: style, labelWidths: labelWidths, showsLabels: showsLabels)
        return items + connector * CGFloat(max(labelWidths.count - 1, 0))
    }

    private static func itemsWidth(style: FlowStepsStyle, labelWidths: [CGFloat], showsLabels: Bool) -> CGFloat {
        labelWidths.reduce(0) { sum, label in
            sum + style.circleSide + (showsLabels ? inlineSpacing + label : 0)
        }
    }
}
