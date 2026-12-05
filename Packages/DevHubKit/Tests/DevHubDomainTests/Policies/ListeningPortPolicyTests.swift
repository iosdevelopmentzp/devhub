import DevHubDomain
import Foundation
import Testing

@Suite struct ListeningPortPolicyTests {
    @Test(arguments: [
        ("127.0.0.1", ListeningPortScope.thisMac),
        ("127.0.0.53", .thisMac),
        ("::1", .thisMac),
        ("localhost", .thisMac),
        ("::ffff:127.0.0.1", .thisMac),
        ("*", .network),
        ("0.0.0.0", .network),
        ("192.168.1.20", .network),
        ("fe80::1", .network),
    ])
    func scopeOfAnAddress(address: String, scope: ListeningPortScope) {
        #expect(ListeningPortPolicy.scope(ofAddress: address) == scope)
    }

    @Test func browserLinkUsesLocalhostAndThePort() {
        #expect(ListeningPortPolicy.browserLink(for: ListeningPortFixture.node) == "http://localhost:3000")
    }

    @Test func aProcessOfTheUserCanStop() {
        #expect(ListeningPortPolicy.canStop(ListeningPortFixture.node, ownProcessID: 100))
    }

    @Test func devHubItselfCannotStop() {
        #expect(ListeningPortPolicy.canStop(ListeningPortFixture.node, ownProcessID: 4312) == false)
        #expect(ListeningPortPolicy.isOwn(ListeningPortFixture.node, ownProcessID: 4312))
    }

    @Test(arguments: [
        "/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter",
        "/usr/libexec/rapportd",
    ])
    func aProcessOfMacOSCannotStop(command: String) {
        let port = ListeningPortFixture.port(pid: 668, command: command)

        #expect(ListeningPortPolicy.isSystem(port))
        #expect(ListeningPortPolicy.canStop(port, ownProcessID: 100) == false)
    }

    @Test func launchdCannotStopEvenWithoutACommand() {
        #expect(ListeningPortPolicy.canStop(ListeningPortFixture.port(pid: 1, command: nil), ownProcessID: 100) == false)
        #expect(ListeningPortPolicy.canStop(ListeningPortFixture.port(pid: 500, command: nil), ownProcessID: 100))
    }

    @Test func sameProcessNeedsThePidThePortAndTheStartTime() {
        var otherPort = ListeningPortFixture.node
        otherPort.port = 3001

        #expect(ListeningPortPolicy.isSameProcess(ListeningPortFixture.node, as: ListeningPortFixture.node))
        #expect(ListeningPortPolicy.isSameProcess(ListeningPortFixture.nodeRestarted, as: ListeningPortFixture.node) == false)
        #expect(ListeningPortPolicy.isSameProcess(otherPort, as: ListeningPortFixture.node) == false)
    }

    @Test func ownerIsTheDeepestFolderThatHoldsTheProcess() {
        let owners = [
            ListeningPortOwner(name: "example-app", path: "/Users/alex/Projects/example-app", kind: .project),
            ListeningPortOwner(name: "feature/ABC-123", path: "/Users/alex/Projects/example-app/web", kind: .worktree),
            ListeningPortOwner(name: "example", path: "/Users/alex/Projects/example", kind: .project),
        ]

        #expect(ListeningPortPolicy.owner(ofFolder: "/Users/alex/Projects/example-app/web/src", in: owners)?.name == "feature/ABC-123")
        #expect(ListeningPortPolicy.owner(ofFolder: "/Users/alex/Projects/example-app", in: owners)?.name == "example-app")
        #expect(ListeningPortPolicy.owner(ofFolder: "/Users/alex/Projects/example-apps", in: owners) == nil)
        #expect(ListeningPortPolicy.owner(ofFolder: "/", in: owners) == nil)
        #expect(ListeningPortPolicy.owner(ofFolder: nil, in: owners) == nil)
    }
}
