import Foundation
import Testing
@testable import DevHubDomain

@Suite struct TerminalCommandPolicyTests {
    @Test func terminalIsTheDefaultAndCmuxIsOffered() {
        #expect(TerminalCommandPolicy.defaultApp == "Terminal")
        #expect(TerminalCommandPolicy.apps == ["Terminal", "iTerm2", "Ghostty", "Warp", "cmux"])
        #expect(AppSettings().terminal == TerminalCommandPolicy.defaultApp)
    }

    @Test(arguments: [
        ("Terminal", ["-a", "Terminal", "/repo"]),
        ("iTerm2", ["-a", "iTerm2", "/repo"]),
        ("Warp", ["-a", "Warp", "/repo"]),
        ("cmux", ["-a", "cmux", "/repo"]),
        ("Ghostty", ["-na", "Ghostty", "--args", "--working-directory=/repo"]),
    ])
    func openFolderArguments(app: String, expected: [String]) {
        #expect(TerminalCommandPolicy.openFolder("/repo", app: app) == expected)
    }

    @Test(arguments: [
        ("Terminal", ["-a", "Terminal", "/tmp/run.command"]),
        ("iTerm2", ["-a", "iTerm2", "/tmp/run.command"]),
        ("Warp", ["-a", "Warp", "/tmp/run.command"]),
        ("cmux", ["-a", "cmux", "/tmp/run.command"]),
        ("Ghostty", ["-na", "Ghostty", "--args", "--working-directory=/repo", "-e", "/tmp/run.command"]),
    ])
    func runScriptArguments(app: String, expected: [String]) {
        #expect(TerminalCommandPolicy.runScript("/tmp/run.command", in: "/repo", app: app) == expected)
    }
}
