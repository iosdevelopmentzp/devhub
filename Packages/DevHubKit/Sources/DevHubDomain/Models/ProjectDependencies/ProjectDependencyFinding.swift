import Foundation

package enum ProjectDependencyFinding: Hashable, Sendable {
    case podsOutOfSync(lockFile: String)
    case podsNotInstalled(lockFile: String)
    case noResolvedFile(requiredBy: String)
    case missingLocalPath(id: String, name: String, path: String)
    case podVersionMismatch(id: String, name: String, version: String, neededBy: String, rule: String)
    case twoVersions(id: String, name: String, versions: [String], files: [String])
    case twoAddresses(id: String, name: String, addresses: [String])
    case inBothManagers(name: String, packageID: String, podID: String)
    case followsBranch(id: String, name: String, branch: String)
    case bareRevision(id: String, name: String, revision: String)

    package var dependencyIDs: [String] {
        switch self {
        case .podsOutOfSync, .podsNotInstalled, .noResolvedFile:
            []
        case .missingLocalPath(let id, _, _), .podVersionMismatch(let id, _, _, _, _), .twoVersions(let id, _, _, _),
             .twoAddresses(let id, _, _), .followsBranch(let id, _, _), .bareRevision(let id, _, _):
            [id]
        case .inBothManagers(_, let packageID, let podID):
            [packageID, podID]
        }
    }
}
