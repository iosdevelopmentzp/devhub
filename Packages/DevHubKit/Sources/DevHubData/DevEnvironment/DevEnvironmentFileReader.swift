import Foundation
import DevHubDomain

struct DevEnvironmentFileReader: Sendable {
    let root: String
    let home: String

    static let byteLimit = 1_000_000

    init(root: String, home: String) {
        self.root = root
        self.home = home
    }

    func folder(at path: String) -> DevEnvironmentFolder {
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: full(path), isDirectory: &isFolder) else {
            return DevEnvironmentFolder(path: path, state: .missing, commandCount: 0)
        }
        guard isFolder.boolValue else {
            return DevEnvironmentFolder(path: path, state: .notFolder, commandCount: 0)
        }
        return DevEnvironmentFolder(path: path, state: .folder, commandCount: commandCount(in: path))
    }

    func isExecutableFile(_ path: String) -> Bool {
        var isFolder: ObjCBool = false
        let full = full(path)
        guard FileManager.default.fileExists(atPath: full, isDirectory: &isFolder), isFolder.boolValue == false else { return false }
        return FileManager.default.isExecutableFile(atPath: full)
    }

    func resolved(_ path: String) -> String {
        let real = URL(fileURLWithPath: full(path)).resolvingSymlinksInPath().path
        guard root.isEmpty == false else { return real }
        let realRoot = URL(fileURLWithPath: root).resolvingSymlinksInPath().path
        guard real.hasPrefix(realRoot) else { return real }
        return String(real.dropFirst(realRoot.count))
    }

    func exists(_ path: String) -> Bool {
        FileManager.default.fileExists(atPath: full(path))
    }

    func text(at path: String) -> String? {
        guard let handle = FileHandle(forReadingAtPath: full(path)) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: Self.byteLimit) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    func files(in folder: String) -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: full(folder))) ?? []
        return names.filter { $0.hasPrefix(".") == false }.sorted().map { folder + "/" + $0 }
    }

    private func commandCount(in folder: String) -> Int {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: full(folder))) ?? []
        return names.count { isExecutableFile(folder + "/" + $0) }
    }

    private func full(_ path: String) -> String {
        root + path
    }
}
