import DevHubDomain
import DevHubUI

enum UtilityID: String, CaseIterable, Hashable {
    case compressVideo
    case tickets
    case disk

    var title: String {
        switch self {
        case .compressVideo: "Compress Video"
        case .tickets: "Tickets"
        case .disk: "Disk"
        }
    }

    var systemImage: String {
        switch self {
        case .compressVideo: "film"
        case .tickets: "ticket"
        case .disk: "internaldrive"
        }
    }

    var searchPrompt: String {
        switch self {
        case .compressVideo: "Filter videos"
        case .tickets: "Filter tickets"
        case .disk: "Filter folders"
        }
    }
}
