import Foundation

package struct AILaunchFactsText: Hashable, Sendable {
    package var text: String
    package var blocks: [String: String]

    package init(text: String, blocks: [String: String]) {
        self.text = text
        self.blocks = blocks
    }
}
