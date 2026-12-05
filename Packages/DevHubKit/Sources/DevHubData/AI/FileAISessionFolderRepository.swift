import Foundation
import DevHubDomain

struct FileAISessionFolderRepository: AISessionFolderRepository {
    let root: URL

    func create(projectFolder: String, name: String) async throws -> String {
        let folder = root.appendingPathComponent(Self.safe(projectFolder), isDirectory: true).appendingPathComponent(Self.safe(name), isDirectory: true)
        try await Task.detached {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }.value
        return folder.path
    }

    func write(_ text: String, named name: String, in folder: String) async throws -> Int64 {
        let file = try target(name, in: folder)
        return try await Task.detached {
            try Self.writeRedacted(text, to: file)
        }.value
    }

    func write(lines: [String], named name: String, in folder: String) async throws -> Int64 {
        let file = try target(name, in: folder)
        return try await Task.detached {
            try Self.writeRedacted(lines.joined(separator: "\n") + "\n", to: file)
        }.value
    }

    func copy(_ source: String, named name: String, in folder: String, redacting: Bool, byteLimit: Int64) async throws -> Int64? {
        let file = try target(name, in: folder)
        return try await Task.detached {
            let manager = FileManager.default
            guard Self.size(of: source) <= byteLimit else { return nil }
            try manager.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            if redacting, let text = try? String(contentsOfFile: source, encoding: .utf8) {
                return try Self.writeRedacted(text, to: file)
            }
            if manager.fileExists(atPath: file.path) {
                try manager.removeItem(at: file)
            }
            try manager.copyItem(at: URL(fileURLWithPath: source), to: file)
            return Self.size(of: file.path)
        }.value
    }

    func remove(_ folders: [String]) async {
        let rootPath = root.standardizedFileURL.path + "/"
        await Task.detached {
            for folder in folders where URL(fileURLWithPath: folder).standardizedFileURL.path.hasPrefix(rootPath) {
                try? FileManager.default.removeItem(atPath: folder)
            }
        }.value
    }

    func folders() async -> [AISessionFolder] {
        let root = root
        return await Task.detached {
            let manager = FileManager.default
            let projects = (try? manager.contentsOfDirectory(at: root, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
            return projects.flatMap { project -> [AISessionFolder] in
                let base = root.appendingPathComponent(project.lastPathComponent, isDirectory: true)
                let sessions = (try? manager.contentsOfDirectory(at: base, includingPropertiesForKeys: [.creationDateKey, .isDirectoryKey], options: .skipsHiddenFiles)) ?? []
                return sessions.compactMap { folder in
                    let values = try? folder.resourceValues(forKeys: [.creationDateKey, .isDirectoryKey])
                    guard values?.isDirectory == true else { return nil }
                    let path = base.appendingPathComponent(folder.lastPathComponent, isDirectory: true).path
                    return AISessionFolder(path: path, createdAt: values?.creationDate ?? .distantPast, bytes: Self.size(of: path))
                }
            }
        }.value
    }

    private func target(_ name: String, in folder: String) throws -> URL {
        let base = URL(fileURLWithPath: folder, isDirectory: true).standardizedFileURL
        let file = base.appendingPathComponent(name).standardizedFileURL
        guard file.path.hasPrefix(base.path + "/"), file.path.hasPrefix(root.standardizedFileURL.path + "/") else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        return file
    }

    private static func writeRedacted(_ text: String, to file: URL) throws -> Int64 {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = Data(LogRedactor.redact(text).utf8)
        try data.write(to: file, options: .atomic)
        return Int64(data.count)
    }

    private static func size(of path: String) -> Int64 {
        let manager = FileManager.default
        var isDirectory: ObjCBool = false
        guard manager.fileExists(atPath: path, isDirectory: &isDirectory) else { return 0 }
        guard isDirectory.boolValue else {
            return (try? manager.attributesOfItem(atPath: path)[.size] as? NSNumber)?.int64Value ?? 0
        }
        var total: Int64 = 0
        let enumerator = manager.enumerator(at: URL(fileURLWithPath: path), includingPropertiesForKeys: [.fileSizeKey])
        while let item = enumerator?.nextObject() as? URL {
            total += Int64((try? item.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }

    private static func safe(_ name: String) -> String {
        let cleaned = name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: "..", with: "-")
        return cleaned.isEmpty ? "session" : cleaned
    }
}
