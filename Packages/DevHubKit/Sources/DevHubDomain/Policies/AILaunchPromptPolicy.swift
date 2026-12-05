import Foundation

package enum AILaunchPromptPolicy {
    package static func prompt(facts: AILaunchFactsText, instruction: String, attachments: String, context: AILaunchPromptContext, values: [String: String]) -> AILaunchPrompt {
        var known = values
        known["facts"] = facts.text
        known["attachments"] = attachments
        known.merge(facts.blocks) { current, _ in current }
        let expanded = PlaceholderExpander.expand(instruction, values: known, encodesForURL: false).trimmingCharacters(in: .whitespacesAndNewlines)
        let unknown = unknownPlaceholders(in: instruction, known: Set(known.keys))
        switch context {
        case .none:
            return AILaunchPrompt(text: expanded + "\n", unknownPlaceholders: unknown)
        case .full:
            var parts: [String] = []
            if facts.text.isEmpty == false {
                parts.append(facts.text)
            }
            if expanded.isEmpty == false {
                parts.append("## What to do\n\n" + expanded)
            }
            if attachments.isEmpty == false {
                parts.append("## Attachments\n\n" + attachments)
            }
            return AILaunchPrompt(text: parts.joined(separator: "\n\n") + "\n", unknownPlaceholders: unknown)
        }
    }

    package static func attachmentList(_ written: [AIAttachmentWritten]) -> String {
        var lines: [String] = []
        var inline: [String] = []
        for item in written {
            let title = item.plan.attachment.title
            switch item.plan.delivery {
            case let .inPrompt(text):
                inline.append("### " + title.prefix(1).uppercased() + title.dropFirst() + "\n\n" + text)
            case let .textFile(kept, total):
                let path = item.path ?? item.plan.attachment.fileName
                let cut = kept.count < total ? ", the last \(grouped(kept.count)) of \(grouped(total)) lines" : ", \(grouped(total)) lines"
                let masked = item.plan.attachment.kind.redactsText ? ", secrets masked" : ""
                lines.append("- `\(path)`: \(title)\(cut)\(masked)\(size(item.bytes))")
            case .copy:
                let path = item.path ?? item.plan.attachment.fileName
                let masked = item.plan.attachment.kind.redactsText ? ", secrets masked" : ""
                lines.append("- `\(path)`: \(title)\(masked)\(size(item.bytes))")
            case let .link(address):
                lines.append("- \(title): \(address)")
            case .skipped:
                continue
            }
        }
        return (lines + (lines.isEmpty || inline.isEmpty ? [] : [""]) + inline).joined(separator: "\n")
    }

    package static func unknownPlaceholders(in text: String, known: Set<String>) -> [String] {
        var found: [String] = []
        var index = text.startIndex
        while let open = text[index...].firstIndex(of: "{") {
            guard let close = text[open...].firstIndex(of: "}") else { break }
            let name = String(text[text.index(after: open)..<close])
            if isPlaceholderName(name), known.contains(name) == false, found.contains(name) == false {
                found.append(name)
            }
            index = text.index(after: open)
        }
        return found
    }

    private static func isPlaceholderName(_ name: String) -> Bool {
        guard let first = name.first, first.isLetter || first == "_" else { return false }
        return name.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
    }

    private static func size(_ bytes: Int64?) -> String {
        guard let bytes else { return "" }
        if bytes < 1024 {
            return " (\(bytes) bytes)"
        }
        if bytes < 1024 * 1024 {
            return " (\(grouped(Int(bytes / 1024))) KB)"
        }
        return " (\(grouped(Int(bytes / (1024 * 1024)))) MB)"
    }

    private static func grouped(_ number: Int) -> String {
        let digits = String(number)
        var result = ""
        for (offset, character) in digits.enumerated() {
            if offset > 0, (digits.count - offset) % 3 == 0 {
                result.append(",")
            }
            result.append(character)
        }
        return result
    }
}
