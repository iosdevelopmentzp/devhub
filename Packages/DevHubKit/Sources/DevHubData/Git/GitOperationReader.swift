import Foundation
import DevHubDomain

enum GitOperationReader {
    private static let markers: [(String, GitOperation)] = [
        ("rebase-merge", .rebase),
        ("rebase-apply", .rebase),
        ("MERGE_HEAD", .merge),
        ("CHERRY_PICK_HEAD", .cherryPick),
    ]

    static func operation(inCheckout path: String) -> GitOperation? {
        guard let directory = gitDirectory(ofCheckout: path) else { return nil }
        let manager = FileManager.default
        return markers.first { manager.fileExists(atPath: (directory as NSString).appendingPathComponent($0.0)) }?.1
    }

    static func gitDirectory(ofCheckout path: String) -> String? {
        let dotGit = (path as NSString).appendingPathComponent(".git")
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: dotGit, isDirectory: &isDirectory) else { return nil }
        guard isDirectory.boolValue == false else { return dotGit }
        guard let text = try? String(contentsOfFile: dotGit, encoding: .utf8),
              let line = text.split(separator: "\n").first(where: { $0.hasPrefix("gitdir: ") })
        else { return nil }
        let target = String(line.dropFirst("gitdir: ".count)).trimmed
        return target.hasPrefix("/") ? target : (path as NSString).appendingPathComponent(target)
    }
}
