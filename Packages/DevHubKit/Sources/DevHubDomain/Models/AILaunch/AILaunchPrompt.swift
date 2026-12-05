import Foundation

package struct AILaunchPrompt: Hashable, Sendable {
    package var text: String
    package var unknownPlaceholders: [String]

    package init(text: String, unknownPlaceholders: [String]) {
        self.text = text
        self.unknownPlaceholders = unknownPlaceholders
    }
}
