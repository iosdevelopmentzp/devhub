import Foundation

package enum DevEnvironmentDeveloperDirectory: Hashable, Sendable {
    case xcode(String)
    case commandLineTools(String)
    case missing

    package init(path: String?) {
        guard let path = path?.trimmed, path.isEmpty == false else {
            self = .missing
            return
        }
        self = path.contains("/CommandLineTools") ? .commandLineTools(path) : .xcode(path)
    }

    package var path: String? {
        switch self {
        case .xcode(let path), .commandLineTools(let path): path
        case .missing: nil
        }
    }
}
