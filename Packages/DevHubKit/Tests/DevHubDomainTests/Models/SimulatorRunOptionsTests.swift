import Foundation
import Testing
@testable import DevHubDomain

@Suite struct SimulatorRunOptionsTests {
    @Test func oldDataWithASavedSourceDecodesWithoutIt() throws {
        let old = Data(#"{"scheme":"App","configuration":"Release","incremental":false,"cleanInstall":true,"source":{"worktree":{"_0":"/worktrees/feature"}},"profileID":"staging"}"#.utf8)

        let options = try JSONDecoder().decode(SimulatorRunOptions.self, from: old)

        #expect(options == SimulatorRunOptions(scheme: "App", configuration: "Release", incremental: false, cleanInstall: true, profileID: "staging"))
    }

    @Test func theCodecWritesNoSource() throws {
        let options = SimulatorRunOptions(scheme: "App", configuration: "Debug", incremental: true, cleanInstall: false, profileID: nil)

        let json = try #require(String(data: JSONEncoder().encode(options), encoding: .utf8))

        #expect(json.contains("source") == false)
        #expect(try JSONDecoder().decode(SimulatorRunOptions.self, from: Data(json.utf8)) == options)
    }
}
