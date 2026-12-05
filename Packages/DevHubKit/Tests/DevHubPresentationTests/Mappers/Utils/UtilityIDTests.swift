import Testing
@testable import DevHubPresentation

@Suite struct UtilityIDTests {
    @Test func theToolsComeInTheOrderOfTheCatalog() {
        #expect(UtilityID.allCases == [.compressVideo, .tickets, .disk, .ports, .environment, .clipboard, .dependencies])
        #expect(UtilityCatalog.tools.map(\.id) == UtilityID.allCases)
    }

    @Test func everyFilterPromptStartsWithFilter() {
        #expect(UtilityID.allCases.map(\.searchPrompt) == ["Filter videos", "Filter tickets", "Filter folders", "Filter ports", "Filter tools and folders", "Filter the clipboard history", "Filter packages"])
        for id in UtilityID.allCases {
            #expect(id.searchPrompt.hasPrefix("Filter "))
        }
    }

    @Test func everyToolHasATitleAnIconAndItsOwnID() {
        #expect(UtilityID.allCases.map(\.title) == ["Compress Video", "Tickets", "Disk", "Ports", "Environment", "Clipboard", "Dependencies"])
        #expect(UtilityID.allCases.map(\.systemImage) == ["film", "ticket", "internaldrive", "network", "wrench.and.screwdriver", "doc.on.clipboard", "shippingbox"])
        #expect(Set(UtilityID.allCases.map(\.rawValue)).count == UtilityID.allCases.count)
    }

    @Test func aRawValueReadsBackOnlyForAKnownTool() {
        #expect(UtilityID(rawValue: "tickets") == .tickets)
        #expect(UtilityID(rawValue: "disk")?.rawValue == "disk")
        #expect(UtilityID(rawValue: "removedTool") == nil)
        #expect(UtilityID(rawValue: "") == nil)
    }
}
