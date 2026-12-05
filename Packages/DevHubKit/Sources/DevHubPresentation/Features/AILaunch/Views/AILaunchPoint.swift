import SwiftUI
import DevHubDomain
import DevHubUI

struct AILaunchPoint: View {
    @Environment(AILaunchStore.self) private var launcher
    let request: AILaunchRequest
    var largestForm: AILaunchButtonForm = .full

    @State private var isCardOpen = false

    var body: some View {
        if let model = launcher.buttonModel(for: request) {
            AILaunchButton(
                label: model.label,
                shortLabel: model.shortLabel,
                toolName: model.toolName,
                state: model.state,
                hint: model.hint,
                largestForm: largestForm,
                onLaunch: { launch(model) },
                onOptions: { isCardOpen = true }
            )
            .contextMenu {
                AILaunchMenuItems(request: request, entries: model.menu, onCheckFirst: { isCardOpen = true })
            }
            .popover(isPresented: $isCardOpen, arrowEdge: .bottom) {
                AILaunchCard(request: request, onClose: { isCardOpen = false })
            }
        }
    }

    private func launch(_ model: AILaunchButtonModel) {
        if let record = model.resumes {
            launcher.resume(record)
        } else if model.checksFirst {
            isCardOpen = true
        } else {
            launcher.launch(request)
        }
    }
}

#Preview {
    AILaunchPoint(request: PresentationAssembly.previewLaunchRequest(.buildErrors))
        .padding(Space.gutter)
        .previewEnvironment()
}
