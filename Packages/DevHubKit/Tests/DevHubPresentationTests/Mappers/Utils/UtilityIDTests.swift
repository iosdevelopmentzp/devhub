import Testing
@testable import DevHubPresentation

@Suite struct UtilityIDTests {
    @Test func theToolsComeInTheOrderOfTheCatalog() {
        #expect(UtilityID.allCases == [.compressVideo, .tickets, .disk, .ports, .environment, .clipboard])
        #expect(UtilityCatalog.tools.map(\.id) == UtilityID.allCases)
    }

    @Test func everyFilterPromptStartsWithFilter() {
        #expect(UtilityID.allCases.map(\.searchPrompt) == ["Filter videos", "Filter tickets", "Filter folders", "Filter ports", "Filter tools and folders", "Filter the clipboard history"])
        for id in UtilityID.allCases {
            #expect(id.searchPrompt.hasPrefix("Filter "))
        }
    }

    @Test func everyToolHasATitleAnIconAndItsOwnID() {
        #expect(UtilityID.allCases.map(\.title) == ["Compress Video", "Tickets", "Disk", "Ports", "Environment", "Clipboard"])
        #expect(UtilityID.allCases.map(\.systemImage) == ["film", "ticket", "internaldrive", "network", "wrench.and.screwdriver", "doc.on.clipboard"])
        #expect(Set(UtilityID.allCases.map(\.rawValue)).count == UtilityID.allCases.count)
    }

    @Test func aRawValueReadsBackOnlyForAKnownTool() {
        #expect(UtilityID(rawValue: "tickets") == .tickets)
        #expect(UtilityID(rawValue: "disk")?.rawValue == "disk")
        #expect(UtilityID(rawValue: "removedTool") == nil)
        #expect(UtilityID(rawValue: "") == nil)
    }
}
