import Foundation
import DevHubDomain

enum ListeningPortFolderParser {
    static func parse(_ output: String) -> [Int32: String] {
        var folders: [Int32: String] = [:]
        var pid: Int32?
        for line in output.split(whereSeparator: \.isNewline) {
            guard let field = line.first else { continue }
            let value = String(line.dropFirst())
            switch field {
            case "p":
                pid = Int32(value)
            case "n":
                guard let pid, value.hasPrefix("/") else { continue }
                folders[pid] = value
            default:
                continue
            }
        }
        return folders
    }
}
