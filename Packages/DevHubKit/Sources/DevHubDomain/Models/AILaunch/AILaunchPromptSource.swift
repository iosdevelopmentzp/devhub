import Foundation

package enum AILaunchPromptSource: String, Hashable, Sendable {
    case builtIn
    case global
    case project
    case user

    package init(_ layer: ConfigLayer) {
        switch layer {
        case .global: self = .global
        case .project: self = .project
        case .user: self = .user
        }
    }
}
