import Foundation
import DevHubDomain

enum ClipboardKindFilter: String, CaseIterable, Identifiable {
    case all
    case text
    case images

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .all: "All"
        case .text: "Text"
        case .images: "Images"
        }
    }

    func matches(_ kind: ClipboardKind) -> Bool {
        switch self {
        case .all: true
        case .text: kind == .text
        case .images: kind == .image
        }
    }
}
