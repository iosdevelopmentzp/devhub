import Foundation

struct ProjectDependencySectionModel: Identifiable, Equatable {
    let id: String
    var title: String?
    var detail: String?
    var rows: [ProjectDependencyRowModel]
}
