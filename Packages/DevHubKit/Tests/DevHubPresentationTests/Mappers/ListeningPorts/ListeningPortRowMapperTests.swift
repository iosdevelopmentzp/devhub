import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ListeningPortRowMapperTests {
    private func model(_ port: ListeningPort, isBusy: Bool = false, canForceStop: Bool = false) -> ListeningPortRowModel {
        ListeningPortRowMapper.model(
            for: port,
            ownProcessID: ListeningPortFixture.ownProcessID,
            owners: ListeningPortFixture.owners,
            isBusy: isBusy,
            canForceStop: canForceStop
        )
    }

    @Test func aLoopbackPortIsForThisMacOnly() {
        let row = model(ListeningPortFixture.node)

        #expect(row.scope.text == "this Mac only")
        #expect(row.scope.tint == .secondary)
        #expect(row.scope.hint == ListeningPortRowMapper.thisMacHint)
    }

    @Test func everyInterfaceIsOpenToTheNetworkInOrange() {
        let row = model(ListeningPortFixture.vite)

        #expect(row.scope.text == "open to the network")
        #expect(row.scope.tint == .orange)
        #expect(row.scope.hint == "Other devices in your network can connect to this port")
        #expect(row.detail.hasPrefix("every interface"))
    }

    @Test func theWorktreeTagWinsOverTheProject() {
        #expect(model(ListeningPortFixture.node).ownerTag?.text == "feature/login")
        #expect(model(ListeningPortFixture.node).ownerTag?.tint == .blue)
        #expect(model(ListeningPortFixture.vite).ownerTag?.text == "ExampleApp")
        #expect(model(ListeningPortFixture.vite).ownerTag?.tint == .indigo)
        #expect(model(ListeningPortFixture.controlCenter).ownerTag == nil)
    }

    @Test func theOwnPortIsTheMockServerAndCannotStop() {
        let row = model(ListeningPortFixture.mockServer)

        #expect(row.ownerTag?.text == "DevHub mock server")
        #expect(row.canStop == false)
        #expect(row.stopHint.contains("does not stop itself"))
    }

    @Test func aProcessOfMacOSHasNoStop() {
        let row = model(ListeningPortFixture.controlCenter)

        #expect(row.canStop == false)
        #expect(row.canForceStop == false)
        #expect(row.stopHint == "ControlCenter belongs to macOS. DevHub does not stop it")
    }

    @Test func aProcessOfTheUserCanStop() {
        let row = model(ListeningPortFixture.node)

        #expect(row.canStop)
        #expect(row.portText == "3000")
        #expect(row.pidText == "pid 4312")
        #expect(row.pid == "4312")
        #expect(row.link == "http://localhost:3000")
        #expect(row.confirmTitle == "Stop node (pid 4312)? Work that it did not save is lost.")
        #expect(row.detail.hasPrefix("127.0.0.1:3000 · started "))
        #expect(row.detail.contains("/opt/homebrew") == false)
        #expect(row.command == "/opt/homebrew/bin/node server.js")
        #expect(row.detailHint == "/opt/homebrew/bin/node server.js")
    }

    @Test func aBusyRowCannotStopAgain() {
        let row = model(ListeningPortFixture.node, isBusy: true)

        #expect(row.isBusy)
        #expect(row.canStop == false)
    }

    @Test func forceStopShowsOnlyForAStoppableProcess() {
        #expect(model(ListeningPortFixture.node, canForceStop: true).canForceStop)
        #expect(model(ListeningPortFixture.controlCenter, canForceStop: true).canForceStop == false)
    }

    @Test func anIPv6AddressIsInBrackets() {
        var port = ListeningPortFixture.node
        port.address = "::1"

        #expect(model(port).detail.hasPrefix("[::1]:3000"))
    }

    @Test func theSearchTextHoldsThePortTheNameThePidAndTheOwner() {
        let text = model(ListeningPortFixture.node).searchText

        #expect(text.contains("3000"))
        #expect(text.contains("node"))
        #expect(text.contains("4312"))
        #expect(text.contains("feature/login"))
    }

    @Test func rowsKeepTheOrderAndTheFlags() {
        let rows = ListeningPortRowMapper.rows(
            for: [ListeningPortFixture.node, ListeningPortFixture.vite],
            ownProcessID: ListeningPortFixture.ownProcessID,
            owners: [],
            busyIDs: [ListeningPortFixture.vite.id],
            forceStopIDs: [ListeningPortFixture.node.id]
        )

        #expect(rows.map(\.id) == [ListeningPortFixture.node.id, ListeningPortFixture.vite.id])
        #expect(rows.map(\.isBusy) == [false, true])
        #expect(rows.map(\.canForceStop) == [true, false])
    }

    @Test func countTextShowsTheVisibleShareOnlyWhenFiltered() {
        #expect(ListeningPortRowMapper.countText(visible: 1, total: 1) == "1 port")
        #expect(ListeningPortRowMapper.countText(visible: 5, total: 5) == "5 ports")
        #expect(ListeningPortRowMapper.countText(visible: 2, total: 5) == "2 of 5 ports")
    }

    @Test func stopTitlesAndOutcomes() {
        let port = ListeningPortFixture.node

        #expect(ListeningPortRowMapper.stopTitle(for: port, signal: .terminate) == "Stop node (pid 4312)")
        #expect(ListeningPortRowMapper.stopTitle(for: port, signal: .kill) == "Force stop node (pid 4312)")
        #expect(ListeningPortRowMapper.outcomeText(.signalSent, port: port, signal: .terminate) == "Sent SIGTERM to pid 4312, port 3000")
        #expect(ListeningPortRowMapper.outcomeText(.signalSent, port: port, signal: .kill) == "Sent SIGKILL to pid 4312, port 3000")
        #expect(ListeningPortRowMapper.outcomeText(.alreadyStopped, port: port, signal: .terminate) == "node had already stopped")
    }

    @Test func thePreviewBuilds() {
        #expect(ListeningPortRowModel.preview.canStop)
    }
}
