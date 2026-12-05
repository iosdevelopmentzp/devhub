import Foundation

package struct AILaunchResult: Hashable, Sendable {
    package var record: AILaunchRecord
    package var attachmentCount: Int
    package var unknownPlaceholders: [String]

    package init(record: AILaunchRecord, attachmentCount: Int, unknownPlaceholders: [String]) {
        self.record = record
        self.attachmentCount = attachmentCount
        self.unknownPlaceholders = unknownPlaceholders
    }
}
