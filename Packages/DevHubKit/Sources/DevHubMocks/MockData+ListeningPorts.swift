import Foundation
import DevHubDomain

extension MockData {
    package static let listeningPortsOwnProcessID: Int32 = 4100

    package static let listeningPorts: [ListeningPort] = [
        ListeningPort(
            port: 3000,
            transport: "TCP",
            address: "127.0.0.1",
            pid: 4312,
            processName: "node",
            command: "/opt/homebrew/bin/node server.js",
            startTime: Date(timeIntervalSinceNow: -2 * 3600),
            folder: NSHomeDirectory() + "/Documents/Projects/example-app/web"
        ),
        ListeningPort(
            port: 5173,
            transport: "TCP",
            address: "*",
            pid: 4520,
            processName: "node",
            command: "/opt/homebrew/bin/node ./node_modules/.bin/vite --host",
            startTime: Date(timeIntervalSinceNow: -25 * 60),
            folder: NSHomeDirectory() + "/Documents/Projects/second-app"
        ),
        ListeningPort(
            port: 8000,
            transport: "TCP",
            address: "::1",
            pid: 5021,
            processName: "Python",
            command: "/usr/bin/python3 -m http.server 8000 --bind ::1",
            startTime: Date(timeIntervalSinceNow: -6 * 60),
            folder: NSHomeDirectory() + "/Downloads"
        ),
        ListeningPort(
            port: 7000,
            transport: "TCP",
            address: "*",
            pid: 668,
            processName: "ControlCenter",
            command: "/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter",
            startTime: Date(timeIntervalSinceNow: -3 * 86_400),
            folder: "/"
        ),
        ListeningPort(
            port: 52_000,
            transport: "TCP",
            address: "127.0.0.1",
            pid: listeningPortsOwnProcessID,
            processName: "DevHub",
            command: "/Applications/DevHub.app/Contents/MacOS/DevHub",
            startTime: Date(timeIntervalSinceNow: -40 * 60),
            folder: "/"
        )
    ]
}
