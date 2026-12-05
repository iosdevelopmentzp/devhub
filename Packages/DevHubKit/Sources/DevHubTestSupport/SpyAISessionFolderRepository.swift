import DevHubDomain
import Foundation

package final class SpyAISessionFolderRepository: AISessionFolderRepository, @unchecked Sendable {
    package enum Call: Hashable {
        case create(projectFolder: String, name: String)
        case write(String, name: String, folder: String)
        case writeLines([String], name: String, folder: String)
        case copy(String, name: String, folder: String, redacting: Bool, byteLimit: Int64)
        case remove([String])
        case folders
    }

    private let lock = NSLock()
    private var _calls: [Call] = []
    private var _mainThreadCalls = 0
    private var _createError: (any Error)?
    private var _writeError: (any Error)?
    private var _folders: [AISessionFolder] = []
    private var _oversizedSources: Set<String> = []

    package init() {}

    package var calls: [Call] {
        lock.withLock { _calls }
    }

    package var mainThreadCalls: Int {
        lock.withLock { _mainThreadCalls }
    }

    package var createError: (any Error)? {
        get { lock.withLock { _createError } }
        set { lock.withLock { _createError = newValue } }
    }

    package var writeError: (any Error)? {
        get { lock.withLock { _writeError } }
        set { lock.withLock { _writeError = newValue } }
    }

    package var foldersResult: [AISessionFolder] {
        get { lock.withLock { _folders } }
        set { lock.withLock { _folders = newValue } }
    }

    package var oversizedSources: Set<String> {
        get { lock.withLock { _oversizedSources } }
        set { lock.withLock { _oversizedSources = newValue } }
    }

    package var writtenTexts: [String: String] {
        var texts: [String: String] = [:]
        for call in calls {
            if case let .write(text, name, _) = call {
                texts[name] = text
            }
        }
        return texts
    }

    package func create(projectFolder: String, name: String) async throws -> String {
        try record(.create(projectFolder: projectFolder, name: name)) {
            if let error = _createError { throw error }
            return "/sessions/\(projectFolder)/\(name)"
        }
    }

    package func write(_ text: String, named name: String, in folder: String) async throws -> Int64 {
        try record(.write(text, name: name, folder: folder)) {
            if let error = _writeError { throw error }
            return Int64(text.utf8.count)
        }
    }

    package func write(lines: [String], named name: String, in folder: String) async throws -> Int64 {
        try record(.writeLines(lines, name: name, folder: folder)) {
            if let error = _writeError { throw error }
            return Int64(lines.count * 10)
        }
    }

    package func copy(_ source: String, named name: String, in folder: String, redacting: Bool, byteLimit: Int64) async throws -> Int64? {
        try record(.copy(source, name: name, folder: folder, redacting: redacting, byteLimit: byteLimit)) {
            if let error = _writeError { throw error }
            return _oversizedSources.contains(source) ? nil : 2_048
        }
    }

    package func remove(_ folders: [String]) async {
        record(.remove(folders)) {}
    }

    package func folders() async -> [AISessionFolder] {
        record(.folders) { _folders }
    }

    private func record<Value>(_ call: Call, _ value: () throws -> Value) rethrows -> Value {
        let isMain = pthread_main_np() != 0
        return try lock.withLock {
            _calls.append(call)
            if isMain {
                _mainThreadCalls += 1
            }
            return try value()
        }
    }
}
