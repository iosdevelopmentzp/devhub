import DevHubDomain
import Foundation

package final class SpyDevEnvironmentRepository: DevEnvironmentRepository, @unchecked Sendable {
    package enum Call: Hashable {
        case paths
        case developerDirectory
        case folders([String])
        case tools(terminalPath: [String], developerDirectory: DevEnvironmentDeveloperDirectory)
        case shellFiles(DevEnvironmentShell)
        case homebrew
        case outdated
    }

    private let lock = NSLock()
    private var _calls: [Call] = []
    private var _pathsResult = DevEnvironmentPaths(shell: .zsh, home: "/Users/alex", terminal: "/usr/bin:/bin", app: "/usr/bin:/bin")
    private var _developerDirectoryResult = DevEnvironmentDeveloperDirectory.xcode("/Applications/Xcode.app/Contents/Developer")
    private var _foldersResult: [String: DevEnvironmentFolder] = [:]
    private var _toolsResult: [DevEnvironmentTool] = []
    private var _shellFilesResult: [DevEnvironmentShellFile] = []
    private var _homebrewResult: Result<DevEnvironmentHomebrew, any Error> = .failure(DevEnvironmentError.homebrewMissing)
    private var _outdatedResult: Result<[DevEnvironmentOutdatedPackage], any Error> = .success([])

    package init() {}

    package var calls: [Call] {
        lock.withLock { _calls }
    }

    package var pathsResult: DevEnvironmentPaths {
        get { lock.withLock { _pathsResult } }
        set { lock.withLock { _pathsResult = newValue } }
    }

    package var developerDirectoryResult: DevEnvironmentDeveloperDirectory {
        get { lock.withLock { _developerDirectoryResult } }
        set { lock.withLock { _developerDirectoryResult = newValue } }
    }

    package var foldersResult: [String: DevEnvironmentFolder] {
        get { lock.withLock { _foldersResult } }
        set { lock.withLock { _foldersResult = newValue } }
    }

    package var toolsResult: [DevEnvironmentTool] {
        get { lock.withLock { _toolsResult } }
        set { lock.withLock { _toolsResult = newValue } }
    }

    package var shellFilesResult: [DevEnvironmentShellFile] {
        get { lock.withLock { _shellFilesResult } }
        set { lock.withLock { _shellFilesResult = newValue } }
    }

    package var homebrewResult: Result<DevEnvironmentHomebrew, any Error> {
        get { lock.withLock { _homebrewResult } }
        set { lock.withLock { _homebrewResult = newValue } }
    }

    package var outdatedResult: Result<[DevEnvironmentOutdatedPackage], any Error> {
        get { lock.withLock { _outdatedResult } }
        set { lock.withLock { _outdatedResult = newValue } }
    }

    package func paths() async -> DevEnvironmentPaths {
        record(.paths) { _pathsResult }
    }

    package func developerDirectory() async -> DevEnvironmentDeveloperDirectory {
        record(.developerDirectory) { _developerDirectoryResult }
    }

    package func folders(_ paths: [String]) async -> [String: DevEnvironmentFolder] {
        record(.folders(paths)) { _foldersResult.filter { paths.contains($0.key) } }
    }

    package func tools(_ specs: [DevEnvironmentToolSpec], terminalPath: [String], developerDirectory: DevEnvironmentDeveloperDirectory) async -> [DevEnvironmentTool] {
        record(.tools(terminalPath: terminalPath, developerDirectory: developerDirectory)) { _toolsResult }
    }

    package func shellFiles(for shell: DevEnvironmentShell) async -> [DevEnvironmentShellFile] {
        record(.shellFiles(shell)) { _shellFilesResult }
    }

    package func homebrew() async throws -> DevEnvironmentHomebrew {
        try record(.homebrew) { try _homebrewResult.get() }
    }

    package func outdated() async throws -> [DevEnvironmentOutdatedPackage] {
        try record(.outdated) { try _outdatedResult.get() }
    }

    private func record<T>(_ call: Call, _ result: () throws -> T) rethrows -> T {
        try lock.withLock {
            _calls.append(call)
            return try result()
        }
    }
}
