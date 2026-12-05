import Foundation
import DevHubDomain

enum AILaunchMenuEntry: Hashable, Identifiable {
    case launch(AIProvider, title: String)
    case checkFirst
    case copyPrompt
    case startNewSession
    case resumeEarlier(AILaunchRecord)
    case customize

    var id: String {
        switch self {
        case .launch(let tool, _): "launch-" + tool.rawValue
        case .checkFirst: "check"
        case .copyPrompt: "copy"
        case .startNewSession: "new"
        case .resumeEarlier(let record): "earlier-" + record.id
        case .customize: "customize"
        }
    }

    var title: String {
        switch self {
        case .launch(_, let title): title
        case .checkFirst: "Check First…"
        case .copyPrompt: "Copy Prompt"
        case .startNewSession: "Start a New Session"
        case .resumeEarlier: "Resume the Earlier Session"
        case .customize: "Customize This Prompt…"
        }
    }

    var icon: String {
        switch self {
        case .launch: "sparkles"
        case .checkFirst: "slider.horizontal.3"
        case .copyPrompt: "doc.on.doc"
        case .startNewSession: "plus"
        case .resumeEarlier: "arrow.uturn.backward"
        case .customize: "square.and.pencil"
        }
    }
}
