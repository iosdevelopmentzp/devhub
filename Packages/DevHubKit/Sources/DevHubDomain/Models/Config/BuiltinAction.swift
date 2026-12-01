import Foundation

package enum BuiltinAction: String, CaseIterable, Hashable, Sendable {
    case buildRun
    case buildAttach = "runAttach"
    case build
    case runLastBuild
    case attachLastBuild
    case openEditor
    case openFolder
    case terminal
    case copyBranch
    case repository
    case newPullRequest
    case pullRequests

    package static let homeDefaults = allCases.filter { [.pullRequests, .build, .runLastBuild, .attachLastBuild].contains($0) == false }

    package var id: String {
        "builtin.\(rawValue)"
    }

    package static func named(_ id: String) -> BuiltinAction? {
        allCases.first { $0.id == id }
    }
}
