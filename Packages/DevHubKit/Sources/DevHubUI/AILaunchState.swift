import Foundation

nonisolated package enum AILaunchState: Hashable {
    case ready
    case preparing(progress: String)
    case sessionExists(label: String, shortLabel: String)
    case unavailable(reason: String)

    var isInteractive: Bool {
        switch self {
        case .ready, .sessionExists: true
        case .preparing, .unavailable: false
        }
    }

    var isPreparing: Bool {
        if case .preparing = self { return true }
        return false
    }

    var isUnavailable: Bool {
        if case .unavailable = self { return true }
        return false
    }

    var hasSession: Bool {
        if case .sessionExists = self { return true }
        return false
    }

    func title(label: String, shortLabel: String, form: AILaunchButtonForm) -> String {
        switch (self, form) {
        case (_, .icon): ""
        case (.preparing(let progress), .full): progress
        case (.sessionExists(let label, _), .full): label
        case (.sessionExists(_, let shortLabel), .short): shortLabel
        case (_, .full): label
        case (_, .short): shortLabel
        }
    }

    func showsToolName(form: AILaunchButtonForm) -> Bool {
        form == .full && hasSession == false
    }

    func hint(_ hint: String) -> String {
        switch self {
        case .preparing(let progress): progress
        case .unavailable(let reason): reason
        case .ready, .sessionExists: hint
        }
    }
}
