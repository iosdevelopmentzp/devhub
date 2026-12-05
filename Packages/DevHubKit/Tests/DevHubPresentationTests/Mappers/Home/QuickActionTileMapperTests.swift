import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@Suite struct QuickActionTileMapperTests {
    @Test func buildRunNamesTheSchemeAndFollowsTheBuild() {
        let idle = QuickActionTileMapper.model(for: .builtin(.buildRun), scheme: "ExampleApp", branch: "main", words: .gitLab, isBuildRunning: false, isRunning: false)
        let busy = QuickActionTileMapper.model(for: .builtin(.buildRun), scheme: "ExampleApp", branch: "main", words: .gitLab, isBuildRunning: true, isRunning: false)

        #expect(idle.title == "Build & Run")
        #expect(idle.subtitle == "Scheme ExampleApp")
        #expect(idle.tint == .green)
        #expect(idle.isEnabled)
        #expect(busy.isRunning)
        #expect(busy.isEnabled == false)
    }

    @Test func buildFollowsTheBuildAndStaysOffTheDefaultGrid() {
        let idle = QuickActionTileMapper.model(for: .builtin(.build), scheme: "ExampleApp", branch: nil, words: .gitLab, isBuildRunning: false, isRunning: false)
        let busy = QuickActionTileMapper.model(for: .builtin(.build), scheme: nil, branch: nil, words: .gitLab, isBuildRunning: true, isRunning: false)

        #expect(idle.title == "Build")
        #expect(idle.subtitle == "Scheme ExampleApp, no launch")
        #expect(idle.isEnabled)
        #expect(busy.subtitle == "Compile only, no launch")
        #expect(busy.isRunning)
        #expect(busy.isEnabled == false)
        #expect(BuiltinAction.homeDefaults.contains(.build) == false)
    }

    @Test func theLastBuildActionsFollowTheBuildAndStayOffTheDefaultGrid() {
        let run = QuickActionTileMapper.model(for: .builtin(.runLastBuild), scheme: "ExampleApp", branch: nil, words: .gitLab, isBuildRunning: false, isRunning: false)
        let attach = QuickActionTileMapper.model(for: .builtin(.attachLastBuild), scheme: "ExampleApp", branch: nil, words: .gitLab, isBuildRunning: true, isRunning: false)

        #expect(run.id == "builtin.runLastBuild")
        #expect(run.title == "Run Last Build")
        #expect(run.isEnabled)
        #expect(attach.id == "builtin.attachLastBuild")
        #expect(attach.title == "Attach Last Build")
        #expect(attach.isRunning)
        #expect(attach.isEnabled == false)
        #expect(BuiltinAction.homeDefaults.contains(.runLastBuild) == false)
        #expect(BuiltinAction.homeDefaults.contains(.attachLastBuild) == false)
    }

    @Test func buildAndAttachKeepsTheOldID() {
        let model = QuickActionTileMapper.model(for: .builtin(.buildAttach), scheme: nil, branch: nil, words: .gitLab, isBuildRunning: false, isRunning: false)

        #expect(model.id == "builtin.runAttach")
        #expect(model.title == "Build & Attach")
        #expect(BuiltinAction.named("builtin.runAttach") == .buildAttach)
    }

    @Test func copyBranchNeedsABranch() {
        #expect(QuickActionTileMapper.model(for: .builtin(.copyBranch), scheme: nil, branch: nil, words: .gitLab, isBuildRunning: false, isRunning: false).isEnabled == false)
        #expect(QuickActionTileMapper.model(for: .builtin(.copyBranch), scheme: nil, branch: "main", words: .gitLab, isBuildRunning: false, isRunning: false).subtitle == "main")
    }

    @Test func everyBuiltInHasItsOwnIcon() {
        #expect(Set(BuiltinAction.allCases.map(QuickActionTileMapper.systemImage)).count == BuiltinAction.allCases.count)
    }

    @Test func aConfigActionUsesItsOwnFields() {
        var action = ConfigSample.action("clean")
        action.config.subtitle = "Removes DerivedData"
        action.config.tint = .red

        let model = QuickActionTileMapper.model(for: .config(action), scheme: nil, branch: nil, words: .gitLab, isBuildRunning: true, isRunning: true)

        #expect(model.id == "clean")
        #expect(model.subtitle == "Removes DerivedData")
        #expect(model.tint == .red)
        #expect(model.isRunning)
        #expect(model.isEnabled == false)
    }
    @Test func onlyAnAIConfigActionShowsTheAIMark() {
        let ai = QuickActionTileMapper.model(for: .config(ConfigSample.action("review", run: .ai("Review {branch}", tool: nil))), scheme: nil, branch: nil, words: .gitHub, isBuildRunning: false, isRunning: false)
        let script = QuickActionTileMapper.model(for: .config(ConfigSample.action("hello")), scheme: nil, branch: nil, words: .gitHub, isBuildRunning: false, isRunning: false)
        let builtin = QuickActionTileMapper.model(for: .builtin(.terminal), scheme: nil, branch: nil, words: .gitHub, isBuildRunning: false, isRunning: false)

        #expect(ai.isAI)
        #expect(script.isAI == false)
        #expect(builtin.isAI == false)
    }
}
