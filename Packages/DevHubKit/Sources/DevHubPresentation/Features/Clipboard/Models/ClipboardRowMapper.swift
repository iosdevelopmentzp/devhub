import Foundation
import DevHubDomain
import DevHubUI

enum ClipboardRowMapper {
    static let previewLines = 2
    static let previewLineLength = 200

    static func model(for item: ClipboardItem) -> ClipboardRowModel {
        let sizeText = ByteFormat.text(Int64(item.byteCount))
        let name = item.pinName.flatMap { $0.isEmpty ? nil : $0 }
        return ClipboardRowModel(
            id: item.id,
            kind: item.kind,
            name: name,
            preview: item.text.map(preview) ?? "",
            imageText: imageText(for: item.content, sizeText: sizeText),
            sizeText: sizeText,
            source: item.sourceApp?.name,
            copiedAt: item.copiedAt,
            isPinned: item.isPinned,
            pinTitle: item.isPinned ? "Unpin" : "Pin…",
            pinIcon: item.isPinned ? "pin.slash" : "pin",
            confirmsDelete: item.isPinned
        )
    }

    static func preview(of text: String) -> String {
        let lines: [String] = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        return lines.filter { $0.isEmpty == false }.prefix(previewLines).map(shortened).joined(separator: "\n")
    }

    private static func shortened(_ line: String) -> String {
        guard line.count > previewLineLength else { return line }
        return String(line.prefix(previewLineLength)) + "…"
    }

    private static func imageText(for content: ClipboardContent, sizeText: String) -> String? {
        guard case .image(let info) = content else { return nil }
        return "\(info.width) × \(info.height) · \(sizeText)"
    }
}
