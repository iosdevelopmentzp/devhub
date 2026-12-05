import Foundation
import DevHubDomain
import DevHubUI

enum DevEnvironmentToolRowMapper {
    static let developerDirectoryID = "xcode-select -p"

    static func sections(tools: [DevEnvironmentTool], developerDirectory: DevEnvironmentDeveloperDirectory?, home: String) -> [DevEnvironmentToolSectionModel] {
        DevEnvironmentToolGroup.allCases.compactMap { group in
            let rows = tools.filter { $0.spec.group == group }.map { row(for: $0, home: home) }
            let all = group == .apple ? [developerDirectoryRow(developerDirectory, home: home)].compactMap(\.self) + rows : rows
            guard all.isEmpty == false else { return nil }
            return DevEnvironmentToolSectionModel(id: group, title: DevEnvironmentText.groupTitle(group), rows: all)
        }
    }

    static func row(for tool: DevEnvironmentTool, home: String) -> DevEnvironmentToolRowModel {
        let name = tool.spec.name
        guard let path = tool.terminalPath else {
            return DevEnvironmentToolRowModel(
                id: name,
                name: name,
                version: "Not installed",
                isMissing: true,
                origin: nil,
                path: nil,
                fullPath: nil,
                notes: tool.appPath.map { ["Only DevHub finds it: \(DevEnvironmentText.tilde($0, home: home))"] } ?? [],
                searchText: name
            )
        }
        let display = DevEnvironmentText.tilde(path, home: home)
        return DevEnvironmentToolRowModel(
            id: name,
            name: name,
            version: version(of: tool),
            isMissing: false,
            origin: DevEnvironmentText.origin(ToolOriginPolicy.origin(of: tool.resolvedPath ?? path, home: home)),
            path: display,
            fullPath: path,
            notes: notes(for: tool, home: home),
            searchText: [name, path].joined(separator: " ")
        )
    }

    static func developerDirectoryRow(_ directory: DevEnvironmentDeveloperDirectory?, home: String) -> DevEnvironmentToolRowModel? {
        guard let directory else { return nil }
        let id = developerDirectoryID
        switch directory {
        case .xcode(let path):
            return DevEnvironmentToolRowModel(id: id, name: id, version: "", isMissing: false, origin: DevEnvironmentText.origin(.xcode), path: path, fullPath: path, notes: ["The Xcode that xcodebuild, xcrun and swift use"], searchText: id + " " + path)
        case .commandLineTools(let path):
            return DevEnvironmentToolRowModel(id: id, name: id, version: "", isMissing: false, origin: DevEnvironmentText.origin(.commandLineTools), path: path, fullPath: path, notes: ["Not an Xcode: xcodebuild cannot build"], searchText: id + " " + path)
        case .missing:
            return DevEnvironmentToolRowModel(id: id, name: id, version: "Not set", isMissing: true, origin: nil, path: nil, fullPath: nil, notes: ["No developer tools are selected"], searchText: id)
        }
    }

    private static func version(of tool: DevEnvironmentTool) -> String {
        if tool.isSkipped {
            return "Not run"
        }
        return tool.version ?? "No version"
    }

    private static func notes(for tool: DevEnvironmentTool, home: String) -> [String] {
        var notes: [String] = []
        if tool.isSkipped {
            notes.append("Not run: without the developer tools it would open the install dialog of macOS")
        }
        let hidden = tool.hiddenCopies.map { DevEnvironmentText.tilde($0, home: home) }
        if hidden.isEmpty == false {
            let count = hidden.count == 1 ? "1 more copy is" : "\(hidden.count) more copies are"
            notes.append("\(count) hidden behind it: \(hidden.joined(separator: ", "))")
        }
        guard let app = tool.appPath else {
            notes.append("DevHub does not find it")
            return notes
        }
        if let appVersion = tool.appVersion, appVersion != tool.version {
            notes.append("DevHub uses \(DevEnvironmentText.tilde(app, home: home)), version \(appVersion)")
        } else if tool.appVersion != nil {
            notes.append("DevHub uses \(DevEnvironmentText.tilde(app, home: home))")
        }
        return notes
    }
}
