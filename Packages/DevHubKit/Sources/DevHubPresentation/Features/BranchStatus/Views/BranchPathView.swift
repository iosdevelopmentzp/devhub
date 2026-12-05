import SwiftUI
import DevHubDomain
import DevHubUI

struct BranchPathView: View {
    @Environment(\.codeHostWords) private var words

    let status: BranchStatus
    let style: BranchPathStyle
    let onSelect: ((FlowStep.ID) -> Void)?

    init(status: BranchStatus, style: BranchPathStyle) {
        self.status = status
        self.style = style
        onSelect = nil
    }

    init(status: BranchStatus, style: BranchPathStyle, onSelect: @escaping (FlowStep.ID) -> Void) {
        self.status = status
        self.style = style
        self.onSelect = onSelect
    }

    var body: some View {
        let steps = BranchPathMapper.steps(for: status, style: style, words: words)
        if let onSelect {
            FlowSteps(steps: steps, style: style.flowStyle, onSelect: onSelect)
        } else {
            FlowSteps(steps: steps, style: style.flowStyle)
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.xl) {
        BranchPathView(status: .preview, style: .full)
        BranchPathView(status: .preview, style: .compact)
        BranchPathView(status: .preview, style: .marks)
        BranchPathView(status: .unknown(branch: "feature/ABC-123-short-title"), style: .full)
    }
    .padding(Space.l)
    .frame(width: 640)
    .background(Theme.surface)
}
