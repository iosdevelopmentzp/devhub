import DevHubDomain
import DevHubUI

struct TabMark: Equatable {
    enum Kind: Equatable {
        case count(Int)
        case pulse
        case dot
    }

    let kind: Kind
    let tint: Tint
    let hint: String
}
