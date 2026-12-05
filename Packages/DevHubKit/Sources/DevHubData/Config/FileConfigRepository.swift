import Foundation
import DevHubDomain

struct FileConfigRepository: ConfigRepository {
    let home: URL
    let pollInterval: Duration

    func load(projectPath: String) async -> ResolvedConfig {
        let infos = layers(projectPath)
        return await Task.detached {
            ConfigMergePolicy.resolve(infos.map(ConfigFolderReader.read))
        }.value
    }

    func changes(projectPath: String) -> AsyncStream<Void> {
        let paths = layers(projectPath).flatMap { info in
            [info.directory] + ConfigPaths.subfolders.map { info.directory + "/" + $0 }
        }
        let interval = pollInterval
        return AsyncStream { continuation in
            let watcher = ConfigWatcher(paths: paths, pollInterval: interval) {
                continuation.yield()
            }
            continuation.onTermination = { _ in
                watcher.stop()
            }
        }
    }

    func createExample(projectPath: String) async throws -> String {
        let folder = ProjectPath(projectPath).expanded + "/" + ConfigPaths.folderName
        try await Task.detached {
            try ExampleConfigWriter.write(ExampleConfig.files, into: folder)
        }.value
        return folder
    }

    func createStarter(projectPath: String, projectJSON: String) async throws -> String {
        let folder = ProjectPath(projectPath).expanded + "/" + ConfigPaths.folderName
        let file = folder + "/project.json"
        try await Task.detached {
            let manager = FileManager.default
            guard manager.fileExists(atPath: file) == false else {
                throw ConfigError.starterExists(file)
            }
            try manager.createDirectory(atPath: folder, withIntermediateDirectories: true)
            try (projectJSON + "\n").write(toFile: file, atomically: true, encoding: .utf8)
        }.value
        return file
    }

    func existingFolder(projectPath: String) async -> String? {
        let infos = layers(projectPath)
        return await Task.detached {
            let preferred: [ConfigLayer] = [.project, .user, .global]
            return preferred.lazy
                .compactMap { layer in infos.first { $0.layer == layer } }
                .first { FileManager.default.fileExists(atPath: $0.directory) }?
                .directory
        }.value
    }

    func writePrompt(_ text: String, key: String, layer: ConfigLayer, projectPath: String) async throws -> String {
        let file = try promptPath(key: key, layer: layer, projectPath: projectPath)
        try await Task.detached {
            let folder = (file as NSString).deletingLastPathComponent
            try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
            try (text.trimmingCharacters(in: .whitespacesAndNewlines) + "\n").write(toFile: file, atomically: true, encoding: .utf8)
        }.value
        return file
    }

    func removePrompt(key: String, layer: ConfigLayer, projectPath: String) async throws {
        let file = try promptPath(key: key, layer: layer, projectPath: projectPath)
        try await Task.detached {
            guard FileManager.default.fileExists(atPath: file) else { return }
            try FileManager.default.removeItem(atPath: file)
        }.value
    }

    private func promptPath(key: String, layer: ConfigLayer, projectPath: String) throws -> String {
        guard key.isEmpty == false, key.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }) else {
            throw ConfigError.invalid("\(key) is not a prompt key.")
        }
        guard let info = layers(projectPath).first(where: { $0.layer == layer }) else {
            throw ConfigError.invalid("No \(layer.rawValue) layer for \(projectPath).")
        }
        return info.directory + "/" + ConfigPaths.promptFile(key: key)
    }

    private func layers(_ projectPath: String) -> [ConfigLayerInfo] {
        ConfigPaths.layers(projectPath: ProjectPath(projectPath).expanded, home: home.path)
    }
}
