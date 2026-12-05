import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AIToolEnvironmentPolicyTests {
    @Test func theVariablesOfAParentSessionAreRemoved() {
        let base = [
            "CLAUDECODE": "1",
            "CLAUDE_PID": "4242",
            "CLAUDE_CODE_ENTRYPOINT": "cli",
            "CLAUDE_CODE_SESSION_ID": "abc",
            "CLAUDE_CODE_EXECPATH": "/Users/alex/.local/bin/claude",
        ]

        #expect(AIToolEnvironmentPolicy.environment(base).isEmpty)
    }

    @Test func theLoginAndTelemetryVariablesOfTheToolStay() {
        let base = [
            "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1",
            "CLAUDE_CODE_OAUTH_TOKEN": "token",
            "CLAUDE_CODE_USE_BEDROCK": "1",
            "CLAUDE_CODE_USE_VERTEX": "1",
            "CLAUDE_CODE_USE_FOUNDRY": "1",
            "CLAUDE_CODE_SKIP_BEDROCK_AUTH": "1",
            "CLAUDE_CODE_SKIP_VERTEX_AUTH": "1",
            "CLAUDE_CODE_SKIP_FOUNDRY_AUTH": "1",
            "ANTHROPIC_API_KEY": "key",
            "ANTHROPIC_BASE_URL": "https://api.example.com",
        ]

        #expect(AIToolEnvironmentPolicy.environment(base) == base)
    }

    @Test func theVariablesOfOtherToolsStay() {
        let base = ["PATH": "/usr/bin", "HOME": "/Users/alex", "GH_TOKEN": "x", "CLAUDE_CONFIG_DIR": "/Users/alex/.claude", "DEVELOPER_DIR": "/Applications/Xcode.app"]

        #expect(AIToolEnvironmentPolicy.environment(base) == base)
    }
}
