import Foundation

package protocol ListeningPortRepository: Sendable {
    var ownProcessID: Int32 { get }
    func list() async throws -> [ListeningPort]
    func send(_ signal: ListeningProcessSignal, to pid: Int32) async throws
}
