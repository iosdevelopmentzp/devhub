import SwiftUI
import DevHubDomain
import DevHubUI

struct BranchPathView: View {
    @Environment(AppActions.self) private var appActions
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
        FlowSteps(steps: BranchPathMapper.steps(for: status, style: style, words: words), style: style.flowStyle) { step in
            guard let onSelect else {
                appActions.openBranchStep(step, of: status)
                return
            }
            onSelect(step)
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
    .previewEnvironment()
}
