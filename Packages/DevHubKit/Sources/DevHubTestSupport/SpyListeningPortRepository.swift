import DevHubDomain
import Foundation

package final class SpyListeningPortRepository: ListeningPortRepository, @unchecked Sendable {
    package enum Call: Hashable {
        case list
        case send(ListeningProcessSignal, pid: Int32)
    }

    private let lock = NSLock()
    private var _calls: [Call] = []
    private var _ownProcessID: Int32 = 99_999
    private var _listResult: Result<[ListeningPort], any Error> = .success([])
    private var _listResults: [Result<[ListeningPort], any Error>] = []
    private var _sendError: (any Error)?

    package init() {}

    package var calls: [Call] {
        lock.withLock { _calls }
    }

    package var ownProcessID: Int32 {
        get { lock.withLock { _ownProcessID } }
        set { lock.withLock { _ownProcessID = newValue } }
    }

    package var listResult: Result<[ListeningPort], any Error> {
        get { lock.withLock { _listResult } }
        set { lock.withLock { _listResult = newValue } }
    }

    package var listResults: [Result<[ListeningPort], any Error>] {
        get { lock.withLock { _listResults } }
        set { lock.withLock { _listResults = newValue } }
    }

    package var sendError: (any Error)? {
        get { lock.withLock { _sendError } }
        set { lock.withLock { _sendError = newValue } }
    }

    package func list() async throws -> [ListeningPort] {
        try lock.withLock {
            _calls.append(.list)
            guard _listResults.isEmpty else { return try _listResults.removeFirst().get() }
            return try _listResult.get()
        }
    }

    package func send(_ signal: ListeningProcessSignal, to pid: Int32) async throws {
        try lock.withLock {
            _calls.append(.send(signal, pid: pid))
            if let _sendError { throw _sendError }
        }
    }
}
