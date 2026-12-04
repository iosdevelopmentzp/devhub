import Foundation
import DevHubDomain

struct DiskCleanupSectionModel: Identifiable, Equatable {
    let id: DiskCleanupArea
    var title: String
    var totalText: String?
    var entries: [DiskCleanupEntryModel]
}
