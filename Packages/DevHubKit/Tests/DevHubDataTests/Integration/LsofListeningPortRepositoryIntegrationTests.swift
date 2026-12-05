import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite(.tags(.integration)) struct LsofListeningPortRepositoryIntegrationTests {
    private let recorder = SpyCommandRecorder()

    private var repository: LsofListeningPortRepository {
        LsofListeningPortRepository(shell: ShellRunner(recorder: recorder), ownProcessID: 1, timeZone: .current)
    }

    @Test func aLocalSocketOfThisTestShowsInTheList() async throws {
        let socket = try ListeningTestSocket()
        defer { socket.close() }

        let ports = try await repository.list()

        let own = try #require(ports.first { $0.port == socket.port })
        #expect(own.pid == getpid())
        #expect(own.address == "127.0.0.1")
        #expect(ListeningPortPolicy.scope(ofAddress: own.address) == .thisMac)
        #expect(own.startTime != nil)
        #expect(own.command?.isEmpty == false)
        #expect(own.folder?.hasPrefix("/") == true)
    }

    @Test func everyCommandIsARead() async throws {
        let socket = try ListeningTestSocket()
        defer { socket.close() }

        _ = try await repository.list()

        let kinds = recorder.events.compactMap { event -> CommandKind? in
            guard case .started(_, _, let kind, _) = event.payload else { return nil }
            return kind
        }
        #expect(kinds == [.read, .read, .read])
    }

    @Test func aSignalToAGoneProcessIsNotAnError() async throws {
        try await repository.send(.terminate, to: 999_999)
    }
}

private struct ListeningTestSocket {
    let descriptor: Int32
    let port: Int

    init() throws {
        let descriptor = socket(AF_INET, SOCK_STREAM, 0)
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let bound = withUnsafeMutablePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(descriptor, $0, length) == 0 && listen(descriptor, 1) == 0 && getsockname(descriptor, $0, &length) == 0 }
        }
        guard descriptor >= 0, bound else { throw TestError.scripted("Cannot open a local socket") }
        self.descriptor = descriptor
        port = Int(UInt16(bigEndian: address.sin_port))
    }

    func close() {
        Darwin.close(descriptor)
    }
}
