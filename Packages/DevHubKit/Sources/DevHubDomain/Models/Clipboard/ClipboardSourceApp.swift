import Foundation

package struct ClipboardSourceApp: Hashable, Codable, Sendable, Identifiable {
    package let bundleID: String
    package let name: String

    package init(bundleID: String, name: String) {
        self.bundleID = bundleID
        self.name = name
    }

    package var id: String {
        bundleID
    }
}
