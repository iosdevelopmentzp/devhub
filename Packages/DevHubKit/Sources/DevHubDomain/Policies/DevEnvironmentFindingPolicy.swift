import Foundation

package enum DevEnvironmentFindingPolicy {
    package static let homebrew = "brew"

    package static func findings(_ input: DevEnvironmentFindingInput) -> [DevEnvironmentFinding] {
        path(input.path)
            + tools(input)
            + developerDirectory(input.developerDirectory)
            + shellFiles(input.shellFiles, shell: input.shell)
    }

    private static func path(_ entries: [DevEnvironmentPathEntry]) -> [DevEnvironmentFinding] {
        entries.compactMap { entry in
            switch entry.status {
            case .ok: nil
            case .missing: .folderMissing(path: entry.path, number: entry.number)
            case .twice(let first): .folderTwice(path: entry.path, number: entry.number, firstNumber: first)
            case .notFolder: .folderNotFolder(path: entry.path, number: entry.number)
            case .empty: .emptyEntry(number: entry.number)
            }
        }
    }

    private static func tools(_ input: DevEnvironmentFindingInput) -> [DevEnvironmentFinding] {
        let shadowed = input.tools.compactMap { tool -> DevEnvironmentFinding? in
            guard let used = tool.terminalPath, tool.hiddenCopies.isEmpty == false else { return nil }
            return .toolShadowed(name: tool.spec.name, used: used, hidden: tool.hiddenCopies)
        }
        guard input.isTerminalRead else { return shadowed }
        let missingInApp = input.tools.compactMap { tool -> DevEnvironmentFinding? in
            guard tool.spec.name != homebrew, let terminal = tool.terminalPath, tool.appPath == nil else { return nil }
            return .toolMissingInApp(name: tool.spec.name, terminalPath: terminal)
        }
        return shadowed + missingInApp + brew(input.tools)
    }

    private static func brew(_ tools: [DevEnvironmentTool]) -> [DevEnvironmentFinding] {
        guard let tool = tools.first(where: { $0.spec.name == homebrew }), tool.terminalPath == nil else { return [] }
        guard let app = tool.appPath else { return [.homebrewMissing] }
        return [.homebrewNotInPath(folder: (app as NSString).deletingLastPathComponent)]
    }

    private static func developerDirectory(_ directory: DevEnvironmentDeveloperDirectory?) -> [DevEnvironmentFinding] {
        switch directory {
        case .commandLineTools(let path): [.developerDirectoryIsCommandLineTools(path: path)]
        case .missing: [.developerDirectoryMissing]
        case .xcode, nil: []
        }
    }

    private static func shellFiles(_ files: [DevEnvironmentShellFile], shell: DevEnvironmentShell) -> [DevEnvironmentFinding] {
        files.compactMap { file in
            guard file.exists, file.timing == .notRead, file.changesPath else { return nil }
            return .shellFileNotRead(file: file.path, shell: shell)
        }
    }
}
