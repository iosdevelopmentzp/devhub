import Foundation
import DevHubDomain

enum DiskCleanupEntryModel: Identifiable, Equatable {
    case row(DiskCleanupRowModel)
    case group(DiskCleanupGroupModel)

    var id: String {
        switch self {
        case .row(let row): "row:" + row.id
        case .group(let group): "group:" + group.id.rawValue
        }
    }
}
