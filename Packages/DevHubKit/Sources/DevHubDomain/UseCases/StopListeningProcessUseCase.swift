import Foundation

package struct StopListeningProcessUseCase: Sendable {
    package let repository: any ListeningPortRepository

    package init(repository: any ListeningPortRepository) {
        self.repository = repository
    }

    package func execute(_ port: ListeningPort, signal: ListeningProcessSignal) async throws -> ListeningProcessStopOutcome {
        guard ListeningPortPolicy.canStop(port, ownProcessID: repository.ownProcessID) else {
            throw ListeningPortError.protected(port.processName)
        }
        let current = try await repository.list()
        guard current.contains(where: { ListeningPortPolicy.isSameProcess($0, as: port) }) else {
            return .alreadyStopped
        }
        try await repository.send(signal, to: port.pid)
        return .signalSent
    }
}
