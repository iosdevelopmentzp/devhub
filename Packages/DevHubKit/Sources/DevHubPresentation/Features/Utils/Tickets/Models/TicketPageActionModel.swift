import Foundation
import DevHubDomain
import DevHubUI

struct TicketPageActionModel: Identifiable, Equatable {
    enum Kind: Hashable {
        case addComment
        case start
        case assignToMe
        case watch
        case star
        case copyBranchName
        case copyLink
        case openInBrowser
    }

    let id: Kind
    var title: String
    var systemImage: String
    var hint: String
    var priority: Int
    var isDisabled: Bool

    static let preview = TicketPageActionMapper.actions(row: .preview, isWatching: false)
}
