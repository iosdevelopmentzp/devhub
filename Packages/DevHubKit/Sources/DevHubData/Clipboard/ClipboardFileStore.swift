import Foundation
import DevHubDomain

struct ClipboardFileStore: Sendable {
    static let historyName = "history.json"
    static let imagesName = "images"
    static let thumbnailsName = "thumbnails"
    static let folderMode = 0o700
    static let fileMode = 0o600

    let permanentRoot: URL
    let temporaryRoot: URL

    private var fileManager: FileManager {
        FileManager.default
    }

    func readHistory() throws -> [ClipboardItem] {
        let url = permanentRoot.appendingPathComponent(Self.historyName)
        guard fileManager.fileExists(atPath: url.path) else { return [] }
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(ClipboardHistoryFile.self, from: data).items
    }

    func writeHistory(_ items: [ClipboardItem]) throws {
        try prepare(permanentRoot)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(ClipboardHistoryFile(version: ClipboardHistoryFile.currentVersion, items: items))
        try write(data, to: permanentRoot.appendingPathComponent(Self.historyName))
    }

    func writeImage(_ image: ClipboardPreparedImage, id: String, temporary: Bool) throws {
        let root = root(temporary: temporary)
        try prepare(root)
        try write(image.png, to: imageURL(id: id, in: root))
        try write(image.thumbnail, to: thumbnailURL(id: id, in: root))
    }

    func moveImage(id: String, toTemporary temporary: Bool) throws {
        let source = root(temporary: temporary == false)
        let target = root(temporary: temporary)
        try prepare(target)
        for (from, to) in [(imageURL(id: id, in: source), imageURL(id: id, in: target)), (thumbnailURL(id: id, in: source), thumbnailURL(id: id, in: target))] {
            guard fileManager.fileExists(atPath: from.path) else { continue }
            try? fileManager.removeItem(at: to)
            try fileManager.moveItem(at: from, to: to)
        }
    }

    func removeImage(id: String) {
        for root in [permanentRoot, temporaryRoot] {
            try? fileManager.removeItem(at: imageURL(id: id, in: root))
            try? fileManager.removeItem(at: thumbnailURL(id: id, in: root))
        }
    }

    func thumbnail(id: String, temporary: Bool) -> Data? {
        try? Data(contentsOf: thumbnailURL(id: id, in: root(temporary: temporary)))
    }

    func image(id: String, temporary: Bool) -> URL? {
        let url = imageURL(id: id, in: root(temporary: temporary))
        return fileManager.fileExists(atPath: url.path) ? url : nil
    }

    func emptyTemporary() {
        try? fileManager.removeItem(at: temporaryRoot)
    }

    func removeOrphans(keeping ids: Set<String>) {
        for folder in [Self.imagesName, Self.thumbnailsName] {
            let url = permanentRoot.appendingPathComponent(folder, isDirectory: true)
            let names = (try? fileManager.contentsOfDirectory(atPath: url.path)) ?? []
            for name in names where ids.contains((name as NSString).deletingPathExtension) == false {
                try? fileManager.removeItem(at: url.appendingPathComponent(name))
            }
        }
    }

    private func root(temporary: Bool) -> URL {
        temporary ? temporaryRoot : permanentRoot
    }

    private func imageURL(id: String, in root: URL) -> URL {
        root.appendingPathComponent(Self.imagesName, isDirectory: true).appendingPathComponent("\(id).png")
    }

    private func thumbnailURL(id: String, in root: URL) -> URL {
        root.appendingPathComponent(Self.thumbnailsName, isDirectory: true).appendingPathComponent("\(id).png")
    }

    private func prepare(_ root: URL) throws {
        for folder in [root, root.appendingPathComponent(Self.imagesName, isDirectory: true), root.appendingPathComponent(Self.thumbnailsName, isDirectory: true)] {
            try fileManager.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: Self.folderMode])
            try fileManager.setAttributes([.posixPermissions: Self.folderMode], ofItemAtPath: folder.path)
        }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = root
        try url.setResourceValues(values)
    }

    private func write(_ data: Data, to url: URL) throws {
        let staging = url.deletingLastPathComponent().appendingPathComponent(".\(url.lastPathComponent).\(UUID().uuidString)")
        guard fileManager.createFile(atPath: staging.path, contents: data, attributes: [.posixPermissions: Self.fileMode]) else {
            throw ClipboardError.cannotWrite(url.lastPathComponent)
        }
        guard rename(staging.path, url.path) == 0 else {
            try? fileManager.removeItem(at: staging)
            throw ClipboardError.cannotWrite(url.lastPathComponent)
        }
    }
}
