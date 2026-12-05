import Foundation

struct PullRequestNoteModel: Identifiable, Equatable {
    let id: Int
    var author: String
    var timeText: String?
    var paragraphs: [AttributedString]
    var isOwn = false
}
