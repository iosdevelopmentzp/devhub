import Foundation

package enum DevEnvironmentShell: Hashable, Sendable {
    case zsh
    case bash
    case other(String)

    package init(path: String) {
        switch (path as NSString).lastPathComponent {
        case "zsh": self = .zsh
        case "bash": self = .bash
        case let name: self = .other(name.isEmpty ? path : name)
        }
    }

    package var name: String {
        switch self {
        case .zsh: "zsh"
        case .bash: "bash"
        case .other(let name): name
        }
    }
}
