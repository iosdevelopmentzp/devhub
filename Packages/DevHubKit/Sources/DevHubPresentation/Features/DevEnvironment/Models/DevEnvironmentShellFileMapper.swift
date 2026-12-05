import Foundation
import DevHubDomain
import DevHubUI

enum DevEnvironmentShellFileMapper {

    static func models(_ files: [DevEnvironmentShellFile], shell: DevEnvironmentShell, home: String) -> [DevEnvironmentShellFileModel] {
        files.map { model($0, shell: shell, home: home) }
    }

    static func model(_ file: DevEnvironmentShellFile, shell: DevEnvironmentShell, home: String) -> DevEnvironmentShellFileModel {
        DevEnvironmentShellFileModel(
            id: file.path,
            path: DevEnvironmentText.tilde(file.path, home: home),
            fullPath: file.path,
            timing: DevEnvironmentText.timing(file.timing, shell: shell, home: home),
            status: status(of: file),
            lines: file.lines.map { DevEnvironmentShellLineModel(id: $0.number, number: "\($0.number)", text: $0.text) },
            emptyText: emptyText(for: file),
            canOpen: file.exists
        )
    }

    private static func status(of file: DevEnvironmentShellFile) -> TagModel? {
        guard file.exists else { return TagModel("Not there", tint: .secondary, hint: "The file does not exist. That is fine") }
        guard file.timing == .notRead else { return nil }
        return TagModel("Not read", tint: file.changesPath ? .orange : .secondary, hint: "The shell does not read this file in a new terminal window")
    }

    private static func emptyText(for file: DevEnvironmentShellFile) -> String? {
        guard file.exists, file.lines.isEmpty else { return nil }
        return "No line here changes PATH or loads another file."
    }
}
