import Foundation

package struct AIActivityNoticeMemory: Hashable, Sendable {
    package var hasRead = false
    package var sentKeys: Set<String> = []

    package init(hasRead: Bool = false, sentKeys: Set<String> = []) {
        self.hasRead = hasRead
        self.sentKeys = sentKeys
    }
}
