import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ListeningPortLsofParserTests {
    private let ports = ListeningPortLsofParser.parse(ListeningPortFixture.lsof)

    @Test func everyListeningSocketBecomesOnePortSortedByPortNumber() {
        #expect(ports.map(\.port) == [3000, 3000, 5353, 7000, 8080, 9229])
    }

    @Test func everyInterfaceOnIPv4AndIPv6IsOneRow() {
        let controlCenter = ports.filter { $0.pid == 668 }

        #expect(controlCenter.count == 1)
        #expect(controlCenter.first?.address == "*")
        #expect(controlCenter.first?.processName == "ControlCenter")
        #expect(controlCenter.first?.transport == "TCP")
    }

    @Test func ipv6AddressesLoseTheirBrackets() {
        #expect(ports.filter { $0.pid == 4312 && $0.port == 3000 }.map(\.address) == ["127.0.0.1", "::1"])
        #expect(ports.first { $0.port == 8080 }?.address == "fe80:1::1")
    }

    @Test func severalPortsOfOnePidKeepTheProcessName() {
        let node = ports.filter { $0.pid == 4312 }

        #expect(Set(node.map(\.port)) == [3000, 9229])
        #expect(node.allSatisfy { $0.processName == "node" })
    }

    @Test func aNameWithSpacesStaysWhole() {
        #expect(ports.first { $0.port == 5353 }?.processName == "Example App Helper")
    }

    @Test func detailsAreFilledLater() {
        #expect(ports.allSatisfy { $0.command == nil && $0.startTime == nil && $0.folder == nil })
    }

    @Test func emptyOrBrokenOutputGivesNoPorts() {
        #expect(ListeningPortLsofParser.parse("").isEmpty)
        #expect(ListeningPortLsofParser.parse("p12\ncx\nf1\nnnot-an-endpoint\n").isEmpty)
    }

    @Test func endpointSplitsAtTheLastColon() {
        #expect(ListeningPortLsofParser.endpoint(from: "[::1]:8000")?.address == "::1")
        #expect(ListeningPortLsofParser.endpoint(from: "[::1]:8000")?.port == 8000)
        #expect(ListeningPortLsofParser.endpoint(from: ":80") == nil)
        #expect(ListeningPortLsofParser.endpoint(from: "*:http") == nil)
    }
}
