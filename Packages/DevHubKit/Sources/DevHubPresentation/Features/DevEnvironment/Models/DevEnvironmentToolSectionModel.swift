import Foundation
import DevHubDomain

struct DevEnvironmentToolSectionModel: Identifiable, Equatable {
    let id: DevEnvironmentToolGroup
    var title: String
    var rows: [DevEnvironmentToolRowModel]
}
