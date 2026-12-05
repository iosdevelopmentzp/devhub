import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing

@Suite struct StopListeningProcessUseCaseTests {
    private let spy = SpyListeningPortRepository()

    private var useCase: StopListeningProcessUseCase {
        StopListeningProcessUseCase(repository: spy)
    }

    @Test func theSameProcessGetsTheSignal() async throws {
        spy.listResult = .success([ListeningPortFixture.node])

        let outcome = try await useCase.execute(ListeningPortFixture.node, signal: .terminate)

        #expect(outcome == .signalSent)
        #expect(spy.calls == [.list, .send(.terminate, pid: 4312)])
    }

    @Test func forceStopSendsKill() async throws {
        spy.listResult = .success([ListeningPortFixture.node])

        _ = try await useCase.execute(ListeningPortFixture.node, signal: .kill)

        #expect(spy.calls == [.list, .send(.kill, pid: 4312)])
    }

    @Test func anotherProcessOnThePidGetsNoSignal() async throws {
        spy.listResult = .success([ListeningPortFixture.nodeRestarted])

        let outcome = try await useCase.execute(ListeningPortFixture.node, signal: .terminate)

        #expect(outcome == .alreadyStopped)
        #expect(spy.calls == [.list])
    }

    @Test func aGoneProcessIsAlreadyStopped() async throws {
        spy.listResult = .success([])

        let outcome = try await useCase.execute(ListeningPortFixture.node, signal: .terminate)

        #expect(outcome == .alreadyStopped)
        #expect(spy.calls == [.list])
    }

    @Test func aProtectedProcessIsNeverRead() async {
        spy.ownProcessID = 4312

        await #expect(throws: ListeningPortError.protected("node")) {
            try await useCase.execute(ListeningPortFixture.node, signal: .terminate)
        }
        #expect(spy.calls.isEmpty)
    }

    @Test func aFailedSignalThrows() async {
        spy.listResult = .success([ListeningPortFixture.node])
        spy.sendError = ListeningPortError.signal("Operation not permitted")

        await #expect(throws: ListeningPortError.signal("Operation not permitted")) {
            try await useCase.execute(ListeningPortFixture.node, signal: .terminate)
        }
    }
}
