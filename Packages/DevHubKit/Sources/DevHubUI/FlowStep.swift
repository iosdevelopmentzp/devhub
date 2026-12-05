import Foundation

package struct FlowStep: Identifiable, Hashable {
    package let id: String
    package var title: String
    package var detail: String
    package var systemImage: String
    package var tint: Tint
    package var state: FlowStepState

    package init(id: String, title: String, detail: String, systemImage: String, tint: Tint, state: FlowStepState) {
        self.id = id
        self.title = title
        self.detail = detail
        self.systemImage = systemImage
        self.tint = tint
        self.state = state
    }
}
