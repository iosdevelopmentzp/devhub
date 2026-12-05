import SwiftUI
import DevHubDomain
import DevHubUI

struct AILaunchMenuItems: View {
    @Environment(AILaunchStore.self) private var launcher
    let request: AILaunchRequest
    let entries: [AILaunchMenuEntry]
    let onCheckFirst: () -> Void

    var body: some View {
        ForEach(entries) { entry in
            Button {
                run(entry)
            } label: {
                Label(entry.title, systemImage: entry.icon)
            }
        }
    }

    private func run(_ entry: AILaunchMenuEntry) {
        switch entry {
        case .launch(let tool, _):
            launcher.launch(request, choice: AILaunchChoice(tool: tool))
        case .checkFirst:
            onCheckFirst()
        case .copyPrompt:
            launcher.copyPrompt(request)
        case .startNewSession:
            launcher.launch(request)
        case .resumeEarlier(let record):
            launcher.resume(record)
        case .customize:
            launcher.customize(request.touchpoint)
        }
    }
}

#Preview {
    Menu("Fix with AI") {
        AILaunchMenuItems(request: PresentationAssembly.previewLaunchRequest(.buildErrors), entries: AILaunchButtonModel.preview.menu, onCheckFirst: {})
    }
    .padding(Space.gutter)
    .previewEnvironment()
}
