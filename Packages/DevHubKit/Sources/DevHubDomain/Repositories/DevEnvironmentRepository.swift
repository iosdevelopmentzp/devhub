import Foundation

package protocol DevEnvironmentRepository: Sendable {
    func paths() async -> DevEnvironmentPaths
    func developerDirectory() async -> DevEnvironmentDeveloperDirectory
    func folders(_ paths: [String]) async -> [String: DevEnvironmentFolder]
    func tools(_ specs: [DevEnvironmentToolSpec], terminalPath: [String], developerDirectory: DevEnvironmentDeveloperDirectory) async -> [DevEnvironmentTool]
    func shellFiles(for shell: DevEnvironmentShell) async -> [DevEnvironmentShellFile]
    func homebrew() async throws -> DevEnvironmentHomebrew
    func outdated() async throws -> [DevEnvironmentOutdatedPackage]
}
