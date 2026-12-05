import DevHubDomain
import Foundation

enum ListeningPortFixture {
    static let ownProcessID: Int32 = 4100

    static let node = ListeningPort(
        port: 3000,
        transport: "TCP",
        address: "127.0.0.1",
        pid: 4312,
        processName: "node",
        command: "/opt/homebrew/bin/node server.js",
        startTime: Date(timeIntervalSince1970: 1_796_000_000),
        folder: "/Users/dev/Projects/ExampleApp-login/web"
    )

    static let vite = ListeningPort(
        port: 5173,
        transport: "TCP",
        address: "*",
        pid: 4520,
        processName: "node",
        command: "/opt/homebrew/bin/node vite --host",
        startTime: nil,
        folder: "/Users/dev/Projects/ExampleApp"
    )

    static let controlCenter = ListeningPort(
        port: 7000,
        transport: "TCP",
        address: "*",
        pid: 668,
        processName: "ControlCenter",
        command: "/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter",
        startTime: nil,
        folder: "/"
    )

    static let mockServer = ListeningPort(
        port: 52_000,
        transport: "TCP",
        address: "127.0.0.1",
        pid: ownProcessID,
        processName: "DevHub",
        command: "/Applications/DevHub.app/Contents/MacOS/DevHub",
        startTime: nil,
        folder: "/Users/dev/Projects/ExampleApp"
    )

    static let owners = [
        ListeningPortOwner(name: "ExampleApp", path: "/Users/dev/Projects/ExampleApp", kind: .project),
        ListeningPortOwner(name: "feature/login", path: "/Users/dev/Projects/ExampleApp-login", kind: .worktree),
    ]
}
