import Foundation

package struct ListeningPort: Identifiable, Hashable, Sendable {
    package var id: String {
        "\(pid)|\(address)|\(port)"
    }

    package var port: Int
    package var transport: String
    package var address: String
    package var pid: Int32
    package var processName: String
    package var command: String?
    package var startTime: Date?
    package var folder: String?

    package init(
        port: Int,
        transport: String,
        address: String,
        pid: Int32,
        processName: String,
        command: String?,
        startTime: Date?,
        folder: String?
    ) {
        self.port = port
        self.transport = transport
        self.address = address
        self.pid = pid
        self.processName = processName
        self.command = command
        self.startTime = startTime
        self.folder = folder
    }
}
