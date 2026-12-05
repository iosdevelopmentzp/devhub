import Foundation

package enum PathAuditPolicy {

    package static func folders(in path: String) -> [String] {
        path.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
    }

    package static func normalized(_ folder: String) -> String {
        guard folder.count > 1, folder.hasSuffix("/") else { return folder }
        return String(folder.dropLast())
    }

    package static func entries(path: String, folders: [String: DevEnvironmentFolder], files: [DevEnvironmentShellFile]) -> [DevEnvironmentPathEntry] {
        var firstNumbers: [String: Int] = [:]
        return self.folders(in: path).enumerated().map { index, raw in
            let number = index + 1
            let folder = normalized(raw)
            let found = folders[folder]
            let entry = DevEnvironmentPathEntry(
                number: number,
                path: folder,
                status: status(of: folder, found: found, firstNumber: firstNumbers[folder]),
                commandCount: found?.commandCount ?? 0,
                source: folder.isEmpty ? nil : source(of: folder, in: files)
            )
            if folder.isEmpty == false, firstNumbers[folder] == nil {
                firstNumbers[folder] = number
            }
            return entry
        }
    }

    package static func source(of folder: String, in files: [DevEnvironmentShellFile]) -> DevEnvironmentPathSource? {
        for file in files where file.isRead {
            for line in file.lines {
                guard case .path(let named) = line.kind, named.map(normalized).contains(folder) else { continue }
                return DevEnvironmentPathSource(file: file.path, line: line.number)
            }
        }
        return nil
    }

    private static func status(of folder: String, found: DevEnvironmentFolder?, firstNumber: Int?) -> DevEnvironmentPathEntry.Status {
        guard folder.isEmpty == false else { return .empty }
        if let firstNumber {
            return .twice(firstNumber: firstNumber)
        }
        switch found?.state {
        case .folder: return .ok
        case .notFolder: return .notFolder
        case .missing, nil: return .missing
        }
    }
}
