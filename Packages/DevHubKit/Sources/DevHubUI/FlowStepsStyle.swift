import CoreGraphics

nonisolated package enum FlowStepsStyle: Hashable {
    case regular
    case compact
    case marks

    var circleSide: CGFloat {
        switch self {
        case .regular: 26
        case .compact: 18
        case .marks: 10
        }
    }

    var iconSize: CGFloat? {
        switch self {
        case .regular: 11
        case .compact: 9
        case .marks: nil
        }
    }

    var lineWidth: CGFloat {
        self == .regular ? 2 : 1.5
    }
}
