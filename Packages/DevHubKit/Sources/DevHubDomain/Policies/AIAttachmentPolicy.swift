import Foundation

package enum AIAttachmentPolicy {
    package static let promptCharacterLimit = 8_000
    package static let issueLineLimit = 200
    package static let failedTestLimit = 50
    package static let buildLogLineLimit = 20_000
    package static let appLogLineLimit = 2_000
    package static let jobLogLineLimit = 5_000
    package static let outputLineLimit = 5_000
    package static let outputPromptLineLimit = 200
    package static let textFileLineLimit = 20_000
    package static let pictureLimit = 10
    package static let pictureByteLimit: Int64 = 5 * 1024 * 1024
    package static let crashReportByteLimit: Int64 = 2 * 1024 * 1024
    package static let linkLimit = 20
    package static let diffLinesPerThread = 60

    package static func plan(_ attachments: [AIAttachment]) -> [AIAttachmentPlan] {
        var pictures = 0
        var links = 0
        return attachments.map { attachment in
            let delivery: AIAttachmentDelivery
            switch attachment.content {
            case let .text(text):
                delivery = deliver(text: text, kind: attachment.kind)
            case let .lines(lines):
                delivery = deliver(lines: lines, kind: attachment.kind)
            case let .file(path):
                if attachment.kind == .testPictures {
                    pictures += 1
                    delivery = pictures <= pictureLimit ? .copy(path: path, byteLimit: pictureByteLimit) : .skipped("More than \(pictureLimit) pictures")
                } else {
                    delivery = deliverFile(path: path, kind: attachment.kind)
                }
            case let .link(address):
                links += 1
                delivery = links <= linkLimit ? .link(address) : .skipped("More than \(linkLimit) links")
            }
            return AIAttachmentPlan(attachment: attachment, delivery: delivery)
        }
    }

    package static func limitedLines(_ lines: [String], limit: Int) -> [String] {
        guard lines.count > limit else { return lines }
        return Array(lines.prefix(limit)) + ["- and \(lines.count - limit) more"]
    }

    private static func deliver(text: String, kind: AIAttachmentKind) -> AIAttachmentDelivery {
        guard text.count > promptCharacterLimit else { return .inPrompt(text) }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        return .textFile(lines: Array(lines.suffix(kind.lineLimit)), total: lines.count)
    }

    private static func deliver(lines: [String], kind: AIAttachmentKind) -> AIAttachmentDelivery {
        if kind == .output, lines.count <= outputPromptLineLimit {
            return deliver(text: lines.joined(separator: "\n"), kind: kind)
        }
        return .textFile(lines: Array(lines.suffix(kind.lineLimit)), total: lines.count)
    }

    package static func oversized(_ attachment: AIAttachment, path: String) -> AIAttachmentDelivery {
        attachment.kind == .crashReport ? .link(path) : .skipped("Larger than the limit")
    }

    private static func deliverFile(path: String, kind: AIAttachmentKind) -> AIAttachmentDelivery {
        switch kind {
        case .crashReport: .copy(path: path, byteLimit: crashReportByteLimit)
        case .resultBundle: .link(path)
        default: .copy(path: path, byteLimit: pictureByteLimit)
        }
    }
}
