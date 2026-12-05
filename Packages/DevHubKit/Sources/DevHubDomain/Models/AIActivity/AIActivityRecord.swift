import Foundation

package enum AIActivityRecord: Hashable, Sendable {
    case prompt(at: Date)
    case toolCall(id: String, name: String, at: Date)
    case toolResult(id: String, at: Date)
    case reply(at: Date)
    case stepEnd(at: Date)
    case turnEnd(at: Date, duration: TimeInterval?)
    case permissionRequested(id: String, at: Date)
    case permissionAnswered(id: String, at: Date)
    case interrupted(at: Date)
    case sessionStart(at: Date)
    case shutdown(at: Date)
    case activity(at: Date)

    package var date: Date {
        switch self {
        case .prompt(let at), .reply(let at), .stepEnd(let at), .interrupted(let at), .sessionStart(let at), .shutdown(let at), .activity(let at):
            at
        case .toolCall(_, _, let at), .toolResult(_, let at), .permissionRequested(_, let at), .permissionAnswered(_, let at):
            at
        case .turnEnd(let at, _):
            at
        }
    }
}
