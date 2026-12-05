import DevHubDomain
import Foundation

enum ListeningPortSample {
    static let node = ListeningPort(
        port: 3000,
        transport: "TCP",
        address: "127.0.0.1",
        pid: 4312,
        processName: "node",
        command: "/opt/homebrew/bin/node server.js",
        startTime: Date(timeIntervalSince1970: 1_796_000_000),
        folder: "\(ProjectSample.path)/server"
    )

    static let vite = ListeningPort(
        port: 5173,
        transport: "TCP",
        address: "*",
        pid: 4520,
        processName: "node",
        command: "/opt/homebrew/bin/node vite --host",
        startTime: Date(timeIntervalSince1970: 1_796_000_100),
        folder: nil
    )
}
