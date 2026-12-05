import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AILaunchTouchpointTests {
    @Test func everyKeyOfTheADRExists() {
        #expect(AILaunchTouchpoint.allCases.map(\.rawValue) == [
            "buildErrors", "failedTests", "crash", "reviewThreads", "reviewThread", "ciJob", "ciChecks", "conflicts", "session",
            "baseBranchCI", "review", "ticket", "logs", "networkRequest", "failedCommand",
        ])
        #expect(AILaunchTouchpoint.allCases.filter { $0.priority == 2 } == [.baseBranchCI, .review, .ticket, .logs, .networkRequest, .failedCommand])
    }

    @Test func everyTouchpointButANewSessionHasAnInstruction() {
        for touchpoint in AILaunchTouchpoint.allCases {
            #expect(touchpoint.defaultInstruction.isEmpty == (touchpoint == .session))
        }
    }

    @Test func attachmentNamesMatchTheConfig() {
        #expect(AIAttachmentKind.allCases.map(\.rawValue) == [
            "issues", "buildLog", "resultBundle", "testPictures", "crashReport", "appLog", "jobLog", "failedTests", "ciArtifacts", "links", "diffLines", "request", "ticketText", "output", "screenshot",
        ])
        #expect(AIAttachmentKind.allCases.filter { $0.isOnByDefault == false } == [.ciArtifacts, .screenshot])
    }
}
