import Foundation
import DevHubDomain

enum ListeningPortLsofParser {
    private struct Socket {
        var transport = "TCP"
        var name: String?
    }

    static func parse(_ output: String) -> [ListeningPort] {
        var ports: [ListeningPort] = []
        var pid: Int32?
        var processName = ""
        var socket: Socket?

        func flush() {
            guard let pid, let name = socket?.name, let endpoint = endpoint(from: name) else { return }
            ports.append(ListeningPort(
                port: endpoint.port,
                transport: socket?.transport ?? "TCP",
                address: endpoint.address,
                pid: pid,
                processName: processName,
                command: nil,
                startTime: nil,
                folder: nil
            ))
        }

        for line in output.split(whereSeparator: \.isNewline) {
            guard let field = line.first else { continue }
            let value = String(line.dropFirst())
            switch field {
            case "p":
                flush()
                socket = nil
                pid = Int32(value)
                processName = ""
            case "c":
                processName = value
            case "f":
                flush()
                socket = Socket()
            case "P":
                socket?.transport = value
            case "n":
                socket?.name = value
            default:
                continue
            }
        }
        flush()
        return unique(ports)
    }

    static func endpoint(from name: String) -> (address: String, port: Int)? {
        guard let colon = name.lastIndex(of: ":"), let port = Int(name[name.index(after: colon)...]) else { return nil }
        var address = String(name[..<colon])
        if address.hasPrefix("["), address.hasSuffix("]") {
            address = String(address.dropFirst().dropLast())
        }
        guard address.isEmpty == false else { return nil }
        return (address, port)
    }

    private static func unique(_ ports: [ListeningPort]) -> [ListeningPort] {
        var seen: Set<ListeningPort.ID> = []
        return ports
            .filter { seen.insert($0.id).inserted }
            .sorted { ($0.port, $0.pid, $0.address) < ($1.port, $1.pid, $1.address) }
    }
}
