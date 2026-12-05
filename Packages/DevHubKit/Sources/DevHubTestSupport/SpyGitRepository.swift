import DevHubDomain
import Foundation

package final class SpyGitRepository: GitRepository, @unchecked Sendable {
    package enum Call: Hashable {
        case state(checkoutPath: String, mainPath: String)
        case perform(GitCommand, path: String)
        case webURL(checkoutPath: String)
        case commitSubjects(base: String, head: String, path: String)
        case pullRequestTemplate(path: String)
        case userEmail(path: String)
        case branchAuthors(tips: [String], base: String, path: String)
    }

    private static let emptyState = GitRepositoryState(
        snapshot: GitSnapshot(
            branch: nil,
            head: "",
            upstream: nil,
            ahead: 0,
            behind: 0,
            changedFiles: 0,
            stashCount: 0,
            operation: nil,
            baseBranch: "",
            aheadOfBase: 0,
            behindBase: 0,
            lastFetch: nil,
            webURL: nil
        ),
        localBranches: [],
        remoteBranches: [],
        history: []
    )

    private let lock = NSLock()
    private var _calls: [Call] = []
    private var _settings: [GitSettings] = []
    private var _remotes: [String] = []
    private var _templateFiles: [String] = []
    private var _stateResult: Result<GitRepositoryState, any Error> = .success(SpyGitRepository.emptyState)
    private var _performError: (any Error)? = nil
    private var _commandErrors: [GitCommand: any Error] = [:]
    private var _webURLResult: URL? = nil
    private var _subjectsResult: [String] = []
    private var _templateResult: String? = nil
    private var _userEmailResult: String? = nil
    private var _branchAuthorsResult: Result<[String: [BranchAuthorCommit]], any Error> = .success([:])

    package init() {}

    package var calls: [Call] {
        lock.withLock { _calls }
    }

    package var stateResult: Result<GitRepositoryState, any Error> {
        get { lock.withLock { _stateResult } }
        set { lock.withLock { _stateResult = newValue } }
    }

    package var performError: (any Error)? {
        get { lock.withLock { _performError } }
        set { lock.withLock { _performError = newValue } }
    }

    package var commandErrors: [GitCommand: any Error] {
        get { lock.withLock { _commandErrors } }
        set { lock.withLock { _commandErrors = newValue } }
    }

    package var subjectsResult: [String] {
        get { lock.withLock { _subjectsResult } }
        set { lock.withLock { _subjectsResult = newValue } }
    }

    package var templateResult: String? {
        get { lock.withLock { _templateResult } }
        set { lock.withLock { _templateResult = newValue } }
    }

    package var userEmailResult: String? {
        get { lock.withLock { _userEmailResult } }
        set { lock.withLock { _userEmailResult = newValue } }
    }

    package var branchAuthorsResult: Result<[String: [BranchAuthorCommit]], any Error> {
        get { lock.withLock { _branchAuthorsResult } }
        set { lock.withLock { _branchAuthorsResult = newValue } }
    }

    package func userEmail(in path: String) async -> String? {
        record(.userEmail(path: path)) { _userEmailResult }
    }

    package func branchAuthors(tips: [String], base: String, in path: String) async throws -> [String: [BranchAuthorCommit]] {
        try record(.branchAuthors(tips: tips, base: base, path: path)) { try _branchAuthorsResult.get() }
    }

    package func commitSubjects(from base: String, to head: String, in path: String) async throws -> [String] {
        record(.commitSubjects(base: base, head: head, path: path)) { _subjectsResult }
    }

    package func pullRequestTemplate(in path: String, file: String) async -> String? {
        lock.withLock { _templateFiles.append(file) }
        return record(.pullRequestTemplate(path: path)) { _templateResult }
    }

    package var templateFiles: [String] {
        lock.withLock { _templateFiles }
    }

    package var settings: [GitSettings] {
        lock.withLock { _settings }
    }

    package var remotes: [String] {
        lock.withLock { _remotes }
    }

    package var webURLResult: URL? {
        get { lock.withLock { _webURLResult } }
        set { lock.withLock { _webURLResult = newValue } }
    }

    package func state(checkoutPath: String, mainPath: String, settings: GitSettings) async throws -> GitRepositoryState {
        try record(.state(checkoutPath: checkoutPath, mainPath: mainPath)) {
            _settings.append(settings)
            return try _stateResult.get()
        }
    }

    package func perform(_ command: GitCommand, in path: String) async throws {
        let error = record(.perform(command, path: path)) { _commandErrors[command] ?? _performError }
        if let error { throw error }
    }

    package func webURL(checkoutPath: String, remote: String) async -> URL? {
        record(.webURL(checkoutPath: checkoutPath)) {
            _remotes.append(remote)
            return _webURLResult
        }
    }

    private func record<Value>(_ call: Call, _ value: () throws -> Value) rethrows -> Value {
        try lock.withLock {
            _calls.append(call)
            return try value()
        }
    }
}
