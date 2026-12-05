import Foundation

struct ClipboardSectionModel: Identifiable, Equatable {
    let id: String
    let title: String
    let rows: [ClipboardRowModel]
}
