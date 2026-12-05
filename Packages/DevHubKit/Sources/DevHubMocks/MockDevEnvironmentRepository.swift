import Foundation
import DevHubDomain

struct MockDevEnvironmentRepository: DevEnvironmentRepository {
    func paths() async -> DevEnvironmentPaths {
        try? await Task.sleep(for: .milliseconds(300))
        return MockData.devEnvironmentPaths
    }

    func developerDirectory() async -> DevEnvironmentDeveloperDirectory {
        MockData.devEnvironmentDeveloperDirectory
    }

    func folders(_ paths: [String]) async -> [String: DevEnvironmentFolder] {
        MockData.devEnvironmentFolders.filter { paths.contains($0.key) }
    }

    func tools(_ specs: [DevEnvironmentToolSpec], terminalPath: [String], developerDirectory: DevEnvironmentDeveloperDirectory) async -> [DevEnvironmentTool] {
        try? await Task.sleep(for: .milliseconds(400))
        return MockData.devEnvironmentTools.filter { specs.contains($0.spec) }
    }

    func shellFiles(for shell: DevEnvironmentShell) async -> [DevEnvironmentShellFile] {
        MockData.devEnvironmentShellFiles
    }

    func homebrew() async throws -> DevEnvironmentHomebrew {
        try? await Task.sleep(for: .milliseconds(500))
        return MockData.devEnvironmentHomebrew
    }

    func outdated() async throws -> [DevEnvironmentOutdatedPackage] {
        try? await Task.sleep(for: .milliseconds(800))
        return MockData.devEnvironmentOutdated
    }
}
