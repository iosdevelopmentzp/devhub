import Foundation

package struct FlowStepLook: Hashable {
    package enum Fill: Hashable {
        case solid
        case ring
        case dashed
    }

    package let tint: Tint
    package let fill: Fill
    package let systemImage: String
    package let detail: String
    package let detailTint: Tint
    package let isMuted: Bool
    package let isReached: Bool

    package init(tint: Tint, fill: Fill, systemImage: String, detail: String, detailTint: Tint, isMuted: Bool, isReached: Bool) {
        self.tint = tint
        self.fill = fill
        self.systemImage = systemImage
        self.detail = detail
        self.detailTint = detailTint
        self.isMuted = isMuted
        self.isReached = isReached
    }

    package static func look(for step: FlowStep) -> FlowStepLook {
        switch step.state {
        case .done:
            FlowStepLook(tint: step.tint, fill: .solid, systemImage: step.systemImage, detail: step.detail, detailTint: .secondary, isMuted: false, isReached: true)
        case .current:
            FlowStepLook(tint: step.tint, fill: .ring, systemImage: step.systemImage, detail: step.detail, detailTint: step.tint, isMuted: false, isReached: true)
        case .attention:
            FlowStepLook(tint: .orange, fill: .solid, systemImage: step.systemImage, detail: step.detail, detailTint: .orange, isMuted: false, isReached: true)
        case .failed:
            FlowStepLook(tint: .red, fill: .solid, systemImage: step.systemImage, detail: step.detail, detailTint: .red, isMuted: false, isReached: true)
        case .idle:
            FlowStepLook(tint: .secondary, fill: .dashed, systemImage: step.systemImage, detail: step.detail, detailTint: .secondary, isMuted: true, isReached: false)
        case .unknown:
            FlowStepLook(tint: .secondary, fill: .dashed, systemImage: "ellipsis", detail: "…", detailTint: .secondary, isMuted: true, isReached: false)
        }
    }

    package static func hint(for step: FlowStep) -> String {
        let detail = look(for: step).detail
        return detail.isEmpty ? step.title : "\(step.title): \(detail)"
    }
}
