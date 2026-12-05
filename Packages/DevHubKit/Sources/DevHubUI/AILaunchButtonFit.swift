import CoreGraphics

nonisolated enum AILaunchButtonFit {
    static func form(largest: AILaunchButtonForm, fullWidth: CGFloat, shortWidth: CGFloat, available: CGFloat?) -> AILaunchButtonForm {
        let candidates = candidates(from: largest)
        guard let available else { return largest }
        let widths: [AILaunchButtonForm: CGFloat] = [.full: fullWidth, .short: shortWidth]
        return candidates.first { form in
            guard let width = widths[form] else { return true }
            return width <= available
        } ?? .icon
    }

    private static func candidates(from largest: AILaunchButtonForm) -> [AILaunchButtonForm] {
        switch largest {
        case .full: [.full, .short, .icon]
        case .short: [.short, .icon]
        case .icon: [.icon]
        }
    }
}
