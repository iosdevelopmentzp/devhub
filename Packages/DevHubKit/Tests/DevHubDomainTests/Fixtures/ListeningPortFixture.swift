import DevHubDomain
import Foundation

enum ListeningPortFixture {
    static let started = Date(timeIntervalSince1970: 1_796_000_000)

    static let node = ListeningPort(
        port: 3000,
        transport: "TCP",
        address: "127.0.0.1",
        pid: 4312,
        processName: "node",
        command: "/opt/homebrew/bin/node server.js",
        startTime: started,
        folder: "/Users/alex/Projects/example-app/web"
    )

    static let nodeRestarted = ListeningPort(
        port: 3000,
        transport: "TCP",
        address: "127.0.0.1",
        pid: 4312,
        processName: "node",
        command: "/opt/homebrew/bin/node server.js",
        startTime: started.addingTimeInterval(60),
        folder: "/Users/alex/Projects/example-app/web"
    )

    static func port(pid: Int32, command: String?) -> ListeningPort {
        var port = node
        port.pid = pid
        port.command = command
        return port
    }
}
