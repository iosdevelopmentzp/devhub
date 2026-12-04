import Foundation
import DevHubDomain

struct CommandLineRun: Identifiable, Equatable {
    enum Status: Equatable {
        case running
        case exited(Int32)
        case stopped
        case failed(String)
    }

    let id: UUID
    var command: String
    var folder: String
    var branch: String?
    var startedAt: Date
    var finishedAt: Date?
    var status: Status
}
