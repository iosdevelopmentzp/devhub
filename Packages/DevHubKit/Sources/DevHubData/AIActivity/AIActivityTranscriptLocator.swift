import Foundation
import DevHubDomain

struct AIActivityTranscriptLocator {
    let root: URL

    func transcript(sessionID: String, folder: String) -> URL? {
        guard Self.isSafe(sessionID) else { return nil }
        let name = sessionID + ".jsonl"
        let expected = root.appendingPathComponent(Self.folderName(for: folder)).appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: expected.path) {
            return expected
        }
        let folders = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        return folders
            .map { $0.appendingPathComponent(name) }
            .first { FileManager.default.fileExists(atPath: $0.path) }
    }

    static func folderName(for folder: String) -> String {
        String(folder.map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" })
    }

    static func isSafe(_ sessionID: String) -> Bool {
        sessionID.isEmpty == false && sessionID.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }
}
