import Foundation
import DevHubDomain
import DevHubUI

enum DevEnvironmentPathRowMapper {

    static func rows(_ entries: [DevEnvironmentPathEntry], home: String) -> [DevEnvironmentPathRowModel] {
        entries.map { row($0, home: home) }
    }

    static func row(_ entry: DevEnvironmentPathEntry, home: String) -> DevEnvironmentPathRowModel {
        DevEnvironmentPathRowModel(
            id: entry.number,
            number: "\(entry.number)",
            path: entry.path.isEmpty ? "(empty)" : DevEnvironmentText.tilde(entry.path, home: home),
            fullPath: entry.path,
            status: DevEnvironmentText.pathStatus(entry.status),
            commands: entry.status == .ok ? CountText.count(entry.commandCount, "command") : nil,
            source: DevEnvironmentText.source(entry.source, home: home),
            searchText: entry.path
        )
    }
}
