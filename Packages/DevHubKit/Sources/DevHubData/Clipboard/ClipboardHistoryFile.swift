import Foundation
import DevHubDomain

struct ClipboardHistoryFile: Codable {
    static let currentVersion = 1

    let version: Int
    let items: [ClipboardItem]
}
