import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class ListeningPortsStore {
    private(set) var ports: [ListeningPort] = []
    private(set) var rows: [ListeningPortRowModel] = []
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private(set) var failure: String?
    private(set) var busyIDs: Set<ListeningPort.ID> = []
    private(set) var forceStopIDs: Set<ListeningPort.ID> = []

    @ObservationIgnored private let repository: any ListeningPortRepository
    @ObservationIgnored private let stopProcess: StopListeningProcessUseCase
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let owners: () -> [ListeningPortOwner]
    @ObservationIgnored private let wait: @Sendable (Duration) async throws -> Void
    @ObservationIgnored private let refreshTask = RefreshTask()

    static let refreshDelay = Duration.seconds(1)
    static let forceStopDelay = Duration.seconds(2)

    init(
        repository: any ListeningPortRepository,
        stopProcess: StopListeningProcessUseCase,
        activity: ActivityLog,
        owners: @escaping () -> [ListeningPortOwner],
        wait: @escaping @Sendable (Duration) async throws -> Void
    ) {
        self.repository = repository
        self.stopProcess = stopProcess
        self.activity = activity
        self.owners = owners
        self.wait = wait
    }

    func refresh() async {
        await refreshTask.run { [weak self] in
            guard let self else { return }
            isLoading = true
            defer { isLoading = false }
            do {
                let loaded = try await repository.list()
                try Task.checkCancellation()
                failure = nil
                hasLoaded = true
                forceStopIDs.formIntersection(loaded.map(\.id))
                guard loaded != ports else { return }
                ports = loaded
                rebuildRows()
            } catch {
                try Task.checkCancellation()
                failure = error.localizedDescription
                hasLoaded = true
                activity.log("Cannot read the open ports", detail: error.localizedDescription, outcome: .failure)
            }
        }
    }

    func stop(_ id: ListeningPort.ID) {
        send(.terminate, to: id)
    }

    func forceStop(_ id: ListeningPort.ID) {
        send(.kill, to: id)
    }

    func dismissForceStop(_ id: ListeningPort.ID) {
        guard forceStopIDs.remove(id) != nil else { return }
        rebuildRows()
    }

    private func send(_ signal: ListeningProcessSignal, to id: ListeningPort.ID) {
        guard let port = ports.first(where: { $0.id == id }), busyIDs.contains(id) == false else { return }
        busyIDs.insert(id)
        forceStopIDs.remove(id)
        rebuildRows()
        let title = ListeningPortRowMapper.stopTitle(for: port, signal: signal)
        Task { [weak self] in
            guard let self else { return }
            do {
                let outcome = try await stopProcess.execute(port, signal: signal)
                activity.log(title, detail: ListeningPortRowMapper.outcomeText(outcome, port: port, signal: signal), outcome: .success)
                try await wait(Self.refreshDelay)
                await finishStop(id)
                guard signal == .terminate, outcome == .signalSent else { return }
                try await wait(Self.forceStopDelay)
                await offerForceStopIfStillListening(port)
            } catch {
                busyIDs.remove(id)
                rebuildRows()
                activity.log("\(title) failed", detail: error.localizedDescription, outcome: .failure)
            }
        }
    }

    private func finishStop(_ id: ListeningPort.ID) async {
        await refresh()
        busyIDs.remove(id)
        rebuildRows()
    }

    private func offerForceStopIfStillListening(_ port: ListeningPort) async {
        await refresh()
        guard ports.contains(where: { ListeningPortPolicy.isSameProcess($0, as: port) }) else { return }
        forceStopIDs.insert(port.id)
        rebuildRows()
    }

    private func rebuildRows() {
        rows = ListeningPortRowMapper.rows(
            for: ports,
            ownProcessID: repository.ownProcessID,
            owners: owners(),
            busyIDs: busyIDs,
            forceStopIDs: forceStopIDs
        )
    }
}
