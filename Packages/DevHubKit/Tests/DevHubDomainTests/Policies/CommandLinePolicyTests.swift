import Foundation
import Testing
@testable import DevHubDomain

@Suite struct CommandLinePolicyTests {
    // MARK: Request

    @Test func requestTrimsTheCommandAndKeepsTheFolder() throws {
        let request = try #require(CommandLinePolicy.request(command: "  git log -3 \n", folder: "/repo", context: ActionContext()))

        #expect(request.command == "git log -3")
        #expect(request.folder == "/repo")
    }

    @Test func blankCommandGivesNoRequest() {
        #expect(CommandLinePolicy.request(command: "   ", folder: "/repo", context: ActionContext()) == nil)
    }

    @Test func requestCarriesTheScriptVariablesAndTheTerminalVariables() throws {
        var context = ActionContext()
        context.checkoutPath = "/repo"
        context.branch = "feature/ABC-123-short-title"

        let request = try #require(CommandLinePolicy.request(command: "git log", folder: "/repo", context: context))

        #expect(request.environment["DEVHUB_CHECKOUT_PATH"] == "/repo")
        #expect(request.environment["DEVHUB_BRANCH"] == "feature/ABC-123-short-title")
        #expect(request.environment["GIT_PAGER"] == "cat")
        #expect(request.environment["PAGER"] == "cat")
        #expect(request.environment["TERM"] == "dumb")
        #expect(request.environment["GIT_TERMINAL_PROMPT"] == "0")
    }

    // MARK: Git

    @Test(arguments: [
        ("git status", true),
        ("git fetch && git rebase origin/main", true),
        ("ls; git stash", true),
        ("GIT_TRACE=1 git log", true),
        ("/usr/bin/git log", false),
        ("echo git", false),
        ("ls -la", false),
        ("gitk", false),
    ])
    func gitCommandsChangeTheRepository(command: String, expected: Bool) {
        #expect(CommandLinePolicy.changesRepository(command) == expected)
    }

    // MARK: Interactive

    @Test(arguments: [
        "git rebase -i origin/main",
        "git rebase --interactive HEAD~3",
        "git add -p",
        "git commit",
        "git commit --amend",
        "vim README.md",
        "less build.log",
        "sudo ls",
        "ssh example.com",
        "python3",
        "git fetch && git commit",
    ])
    func waitsForInput(command: String) {
        #expect(CommandLinePolicy.looksInteractive(command))
    }

    @Test(arguments: [
        "git log --oneline -20",
        "git reflog",
        "git commit -m 'Fix'",
        "git commit -am 'Fix'",
        "git commit --amend --no-edit",
        "git commit --message=Fix",
        "python3 script.py",
        "ls -la | grep swift",
    ])
    func doesNotWaitForInput(command: String) {
        #expect(CommandLinePolicy.looksInteractive(command) == false)
    }

    // MARK: History

    @Test func appendingPutsTheCommandLastWithoutADuplicate() {
        let history = CommandLinePolicy.appending("git log", to: ["git log", "git status"])

        #expect(history == ["git status", "git log"])
    }

    @Test func appendingIgnoresABlankCommand() {
        #expect(CommandLinePolicy.appending("  ", to: ["git log"]) == ["git log"])
    }

    @Test(arguments: ["export GITHUB_TOKEN=abc", "curl -H 'Authorization: Bearer abc' https://api.example.com", "mysql --password=abc"])
    func appendingSkipsACommandWithASecret(command: String) {
        #expect(CommandLinePolicy.appending(command, to: ["git log"]) == ["git log"])
    }

    @Test func appendingKeepsTheLastFifty() {
        let history = (1...50).map { "echo \($0)" }

        let updated = CommandLinePolicy.appending("git log", to: history)

        #expect(updated.count == 50)
        #expect(updated.first == "echo 2")
        #expect(updated.last == "git log")
    }

    // MARK: Lines

    @Test func keepingLastAddsTheChunkUnderTheLimit() {
        #expect(CommandLinePolicy.keepingLast(["one"], adding: ["two", "three"]) == ["one", "two", "three"])
    }

    @Test func keepingLastDropsTheOldestLinesOverTheLimit() {
        let lines = (1...CommandLinePolicy.lineLimit).map(String.init)

        let kept = CommandLinePolicy.keepingLast(lines, adding: ["new"])

        #expect(kept.count == CommandLinePolicy.lineLimit)
        #expect(kept.first == "2")
        #expect(kept.last == "new")
    }
}
