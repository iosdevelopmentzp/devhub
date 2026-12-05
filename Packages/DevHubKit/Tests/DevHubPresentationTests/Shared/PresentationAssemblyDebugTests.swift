import CoreGraphics
import DevHubDomain
import Testing
@testable import DevHubPresentation

@Suite struct PresentationAssemblyDebugTests {
    @Test func panelSizeReadsWidthAndHeight() {
        #expect(PresentationAssembly.debugPanelSize("640x820") == CGSize(width: 640, height: 820))
        #expect(PresentationAssembly.debugPanelSize("1200X900") == CGSize(width: 1200, height: 900))
    }

    @Test func panelSizeRejectsOtherText() {
        let values = ["", "640", "640x", "x820", "wide", "640x820x10", "-640x820", "640x0"]

        for value in values {
            #expect(PresentationAssembly.debugPanelSize(value) == nil)
        }
    }

    @Test func gitScopeShowsMineAndIgnoresOtherText() {
        let assembly = PresentationAssembly.preview()

        assembly.debugShowGitScope("mine")
        #expect(assembly.branchOwnership.scope == .mine)

        assembly.debugShowGitScope("everything")
        #expect(assembly.branchOwnership.scope == .mine)
    }

    @Test func setPanelSizeChangesTheLayout() {
        let assembly = PresentationAssembly.preview()

        assembly.debugSetPanelSize("640x700")

        #expect(assembly.layout.size == CGSize(width: 640, height: 700))
    }

    @Test func setPanelSizeKeepsTheMinimumSize() {
        let assembly = PresentationAssembly.preview()

        assembly.debugSetPanelSize("100x100")

        #expect(assembly.layout.size == WindowLayout.minimumSize)
    }

    @Test func setPanelSizeLogsAValueItCannotRead() {
        let assembly = PresentationAssembly.preview()

        assembly.debugSetPanelSize("wide")

        #expect(assembly.layout.size == WindowLayout.defaultSize)
        #expect(assembly.activity.events.contains { $0.title == "Debug panel size" && $0.outcome == .failure })
    }
}
