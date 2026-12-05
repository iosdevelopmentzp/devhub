import Foundation
import DevHubDomain

struct MockListeningPortRepository: ListeningPortRepository {
    var ownProcessID: Int32 {
        MockData.listeningPortsOwnProcessID
    }

    func list() async throws -> [ListeningPort] {
        try? await Task.sleep(for: .milliseconds(200))
        return MockData.listeningPorts
    }

    func send(_ signal: ListeningProcessSignal, to pid: Int32) async throws {
        try? await Task.sleep(for: .milliseconds(200))
    }
}
