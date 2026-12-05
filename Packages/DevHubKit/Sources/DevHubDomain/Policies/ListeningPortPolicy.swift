import Foundation

package enum ListeningPortPolicy {
    private static let loopbackAddresses: Set<String> = ["::1", "localhost"]
    private static let systemFolders = ["/System/", "/usr/libexec/"]

    package static func scope(ofAddress address: String) -> ListeningPortScope {
        if address.hasPrefix("127.") || loopbackAddresses.contains(address) || address.hasPrefix("::ffff:127.") {
            return .thisMac
        }
        return .network
    }

    package static func browserLink(for port: ListeningPort) -> String {
        "http://localhost:\(port.port)"
    }

    package static func isOwn(_ port: ListeningPort, ownProcessID: Int32) -> Bool {
        port.pid == ownProcessID
    }

    package static func isSystem(_ port: ListeningPort) -> Bool {
        guard let command = port.command else { return port.pid <= 1 }
        return port.pid <= 1 || systemFolders.contains { command.hasPrefix($0) }
    }

    package static func canStop(_ port: ListeningPort, ownProcessID: Int32) -> Bool {
        isOwn(port, ownProcessID: ownProcessID) == false && isSystem(port) == false
    }

    package static func isSameProcess(_ current: ListeningPort, as target: ListeningPort) -> Bool {
        current.pid == target.pid && current.port == target.port && current.startTime == target.startTime
    }

    package static func owner(ofFolder folder: String?, in owners: [ListeningPortOwner]) -> ListeningPortOwner? {
        guard let folder, folder != "/" else { return nil }
        return owners
            .filter { contains(folder, in: $0.path) }
            .max { $0.path.count < $1.path.count }
    }

    private static func contains(_ folder: String, in root: String) -> Bool {
        let trimmed = root.hasSuffix("/") ? String(root.dropLast()) : root
        guard trimmed.isEmpty == false else { return false }
        return folder == trimmed || folder.hasPrefix(trimmed + "/")
    }
}
