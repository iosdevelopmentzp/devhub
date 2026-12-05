import Foundation

struct AIActivityNoticeText: Equatable {
    enum Style: Equatable {
        case needsUser
        case finished
        case summary
    }

    let style: Style
    let title: String
    let body: String
}
