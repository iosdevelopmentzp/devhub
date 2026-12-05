import Foundation
import DevHubDomain

struct AIActivitySessionFile: Hashable {
    let processID: Int32
    let sessionID: String
    let folder: String
    let name: String?
    let processStart: Date?
    let isOneShot: Bool
    let report: AIActivityReport?
    let updatedAt: Date?
}
