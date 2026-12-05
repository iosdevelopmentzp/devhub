import Foundation
import DevHubDomain
import DevHubUI

enum ListeningPortRowMapper {
    static let networkHint = "Other devices in your network can connect to this port"
    static let thisMacHint = "Only apps on this Mac can connect to this port"

    static func rows(
        for ports: [ListeningPort],
        ownProcessID: Int32,
        owners: [ListeningPortOwner],
        busyIDs: Set<ListeningPort.ID>,
        forceStopIDs: Set<ListeningPort.ID>
    ) -> [ListeningPortRowModel] {
        ports.map {
            model(for: $0, ownProcessID: ownProcessID, owners: owners, isBusy: busyIDs.contains($0.id), canForceStop: forceStopIDs.contains($0.id))
        }
    }

    static func model(
        for port: ListeningPort,
        ownProcessID: Int32,
        owners: [ListeningPortOwner],
        isBusy: Bool,
        canForceStop: Bool
    ) -> ListeningPortRowModel {
        let owner = ownerTag(for: port, ownProcessID: ownProcessID, owners: owners)
        let canStop = ListeningPortPolicy.canStop(port, ownProcessID: ownProcessID)
        return ListeningPortRowModel(
            id: port.id,
            portText: "\(port.port)",
            title: port.processName,
            pidText: "pid \(port.pid)",
            detail: detail(for: port),
            command: port.command ?? "",
            detailHint: port.command ?? port.processName,
            scope: scopeTag(for: port),
            ownerTag: owner,
            searchText: [String(port.port), port.processName, String(port.pid), port.command ?? "", owner?.text ?? ""].joined(separator: " "),
            link: ListeningPortPolicy.browserLink(for: port),
            pid: String(port.pid),
            canStop: canStop && isBusy == false,
            stopHint: stopHint(for: port, ownProcessID: ownProcessID),
            isBusy: isBusy,
            canForceStop: canForceStop && canStop,
            confirmTitle: "Stop \(port.processName) (pid \(port.pid))? Work that it did not save is lost.",
            forceStopTitle: "\(port.processName) still listens 3 seconds after Stop. Force Stop ends it at once (SIGKILL)."
        )
    }

    static func countText(visible: Int, total: Int) -> String {
        guard visible != total else { return CountText.count(total, "port") }
        return "\(visible) of \(CountText.count(total, "port"))"
    }

    static func stopTitle(for port: ListeningPort, signal: ListeningProcessSignal) -> String {
        switch signal {
        case .terminate: "Stop \(port.processName) (pid \(port.pid))"
        case .kill: "Force stop \(port.processName) (pid \(port.pid))"
        }
    }

    static func outcomeText(_ outcome: ListeningProcessStopOutcome, port: ListeningPort, signal: ListeningProcessSignal) -> String {
        switch (outcome, signal) {
        case (.alreadyStopped, _): "\(port.processName) had already stopped"
        case (.signalSent, .terminate): "Sent SIGTERM to pid \(port.pid), port \(port.port)"
        case (.signalSent, .kill): "Sent SIGKILL to pid \(port.pid), port \(port.port)"
        }
    }

    private static func detail(for port: ListeningPort) -> String {
        let address = port.address == "*" ? "every interface" : displayAddress(port)
        let started = port.startTime.map { "started \($0.relativeDescription)" }
        return [address, started].compactMap { $0 }.joined(separator: " · ")
    }

    private static func displayAddress(_ port: ListeningPort) -> String {
        port.address.contains(":") ? "[\(port.address)]:\(port.port)" : "\(port.address):\(port.port)"
    }

    private static func scopeTag(for port: ListeningPort) -> TagModel {
        switch ListeningPortPolicy.scope(ofAddress: port.address) {
        case .thisMac:
            TagModel("this Mac only", tint: .secondary, systemImage: "lock", hint: thisMacHint)
        case .network:
            TagModel("open to the network", tint: .orange, systemImage: "network", hint: networkHint)
        }
    }

    private static func ownerTag(for port: ListeningPort, ownProcessID: Int32, owners: [ListeningPortOwner]) -> TagModel? {
        if ListeningPortPolicy.isOwn(port, ownProcessID: ownProcessID) {
            return TagModel("DevHub mock server", tint: .purple, systemImage: "server.rack", hint: "DevHub serves the mock data of the Network tab on this port")
        }
        guard let owner = ListeningPortPolicy.owner(ofFolder: port.folder, in: owners) else { return nil }
        let path = ProjectPath(port.folder ?? owner.path).abbreviated
        switch owner.kind {
        case .project:
            return TagModel(owner.name, tint: .indigo, systemImage: "folder", hint: "Runs in \(path)")
        case .worktree:
            return TagModel(owner.name, tint: .blue, systemImage: "arrow.triangle.branch", hint: "Runs in the worktree \(path)")
        }
    }

    private static func stopHint(for port: ListeningPort, ownProcessID: Int32) -> String {
        if ListeningPortPolicy.isOwn(port, ownProcessID: ownProcessID) {
            return "DevHub does not stop itself. Turn the mock server off in the Network tab"
        }
        if ListeningPortPolicy.isSystem(port) {
            return "\(port.processName) belongs to macOS. DevHub does not stop it"
        }
        return "Stop \(port.processName): sends SIGTERM to pid \(port.pid)"
    }
}
