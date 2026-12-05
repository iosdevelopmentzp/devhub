import Foundation
import DevHubDomain
import DevHubUI

struct ListeningPortRowModel: Identifiable, Equatable {
    let id: ListeningPort.ID
    var portText: String
    var title: String
    var pidText: String
    var detail: String
    var command: String
    var detailHint: String
    var scope: TagModel
    var ownerTag: TagModel?
    var searchText: String
    var link: String
    var pid: String
    var canStop: Bool
    var stopHint: String
    var isBusy: Bool
    var canForceStop: Bool
    var confirmTitle: String
    var forceStopTitle: String

    static let preview = ListeningPortRowModel(
        id: "4312|127.0.0.1|3000",
        portText: "3000",
        title: "node",
        pidText: "pid 4312",
        detail: "127.0.0.1:3000 · started 2 hr. ago",
        command: "/opt/homebrew/bin/node server.js",
        detailHint: "/opt/homebrew/bin/node server.js",
        scope: TagModel("this Mac only", tint: .secondary, systemImage: "lock", hint: "Only apps on this Mac can connect to this port"),
        ownerTag: TagModel("example-app", tint: .indigo, systemImage: "folder", hint: "Runs in ~/Documents/Projects/example-app"),
        searchText: "3000 node 4312 example-app",
        link: "http://localhost:3000",
        pid: "4312",
        canStop: true,
        stopHint: "Stop node: sends SIGTERM to pid 4312",
        isBusy: false,
        canForceStop: false,
        confirmTitle: "Stop node (pid 4312)? Work that it did not save is lost.",
        forceStopTitle: "node still listens 3 seconds after Stop. Force Stop ends it at once (SIGKILL)."
    )
}
