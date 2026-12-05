import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite(.tags(.integration)) struct ShellWorktreeRepositoryIntegrationTests {
    private let repo: TemporaryGitRepository
    private let repository: ShellWorktreeRepository

    init() async throws {
        repo = try await TemporaryGitRepository()
        repository = ShellWorktreeRepository(shell: repo.shell)
    }

    @Test func listsTheMainAndTheLinkedWorktree() async throws {
        let worktrees = try await repository.list(projectPath: repo.path, settings: .standard)

        #expect(worktrees.map(\.path) == [repo.path, repo.linkedPath])
        #expect(worktrees.map(\.kind) == [.main, .linked])
        #expect(worktrees.map(\.branch) == ["main", "linked"])
        #expect(worktrees.allSatisfy { $0.head.count == 9 && $0.isMissing == false && $0.isLocked == false })
        #expect(worktrees.allSatisfy { $0.lastCommit == "Second commit" && $0.lastActivity != nil })
        #expect(worktrees.allSatisfy { $0.upstream == nil && $0.isMerged == false && $0.needsBootstrap == false })
    }

    @Test func theListingNamesEveryLocalBranchWithTheSameNumberOfCommands() async throws {
        let before = repo.recorder.events.count
        _ = try await repository.list(projectPath: repo.path, settings: .standard)
        let listCommands = repo.recorder.events.count - before

        let listing = try await repository.listing(projectPath: repo.path, settings: .standard)

        #expect(listing.localBranches == ["feature", "linked", "main", "merged-branch"])
        #expect(listing.worktrees.map(\.branch) == ["main", "linked"])
        #expect(repo.recorder.events.count - before == listCommands * 2)
    }

    @Test func countsChangedFilesPerWorktree() async throws {
        try repo.write("dirty\n", at: (repo.linkedPath as NSString).appendingPathComponent("dirty.txt"))

        let worktrees = try await repository.list(projectPath: repo.path, settings: .standard)

        #expect(worktrees.map(\.changedFiles) == [0, 1])
    }

    @Test func listReadsTheDistanceToAConfiguredBaseBranchWithTheSameNumberOfCommands() async throws {
        var settings = GitSettings.standard
        settings.baseBranch = "feature"
        let before = repo.recorder.events.count

        let worktrees = try await repository.list(projectPath: repo.path, settings: settings)

        #expect(worktrees.map(\.aheadOfBase) == [0, 0])
        #expect(worktrees.map(\.behindBase) == [1, 1])
        #expect(worktrees.map(\.operation) == [nil, nil])
        let commands = startedCommands(after: before)
        #expect(commands.count == 7)
        #expect(commands.filter { $0.hasPrefix("git status") }.allSatisfy { $0 == "git status --porcelain=v2" })
    }

    @Test func listWithoutABaseBranchRefLeavesTheDistanceUnknown() async throws {
        let worktrees = try await repository.list(projectPath: repo.path, settings: .standard)

        #expect(worktrees.map(\.aheadOfBase) == [nil, nil])
        #expect(worktrees.map(\.upstream) == [nil, nil])
    }

    @Test func listNamesAnOperationInProgress() async throws {
        try await startConflictingMerge()

        let worktrees = try await repository.list(projectPath: repo.path, settings: .standard)

        #expect(worktrees.map(\.operation) == [.merge, nil])
        #expect(worktrees.first?.changedFiles == 1)
    }

    @Test func statusReadsOneCheckoutWithTwoCommands() async throws {
        try repo.write("dirty\n", at: (repo.linkedPath as NSString).appendingPathComponent("dirty.txt"))
        var settings = GitSettings.standard
        settings.baseBranch = "feature"
        let before = repo.recorder.events.count

        let status = try await repository.status(of: repo.linkedPath, settings: settings)

        #expect(status.branch == "linked")
        #expect(status.local.head.count == 9)
        #expect(status.local.upstream == nil)
        #expect(status.local.changedFiles == 1)
        #expect(status.local.aheadOfBase == 0)
        #expect(status.local.behindBase == 1)
        #expect(status.local.operation == nil)
        #expect(startedCommands(after: before) == ["git status --porcelain=v2 --branch", "git rev-list --left-right --count HEAD...feature"])
    }

    @Test func statusWithoutABaseBranchRefTriesTheRemoteDefaults() async throws {
        let before = repo.recorder.events.count

        let status = try await repository.status(of: repo.path, settings: .standard)

        #expect(status.branch == "main")
        #expect(status.local.aheadOfBase == nil)
        #expect(startedCommands(after: before).filter { $0.hasPrefix("git rev-list") } == [
            "git rev-list --left-right --count HEAD...origin/HEAD",
            "git rev-list --left-right --count HEAD...origin/main",
        ])
    }

    @Test func statusSeesAnUpstreamAndAMerge() async throws {
        let remote = (repo.root as NSString).appendingPathComponent("upstream.git")
        try await repo.git("init", "-q", "--bare", remote)
        try await repo.git("remote", "add", "origin", remote)
        try await repo.git("push", "-q", "-u", "origin", "main")
        try await repo.git("remote", "set-head", "origin", "main")
        try await startConflictingMerge()

        let status = try await repository.status(of: repo.path, settings: .standard)

        #expect(status.local.upstream == "origin/main")
        #expect(status.local.ahead == 1)
        #expect(status.local.behind == 0)
        #expect(status.local.aheadOfBase == 1)
        #expect(status.local.behindBase == 0)
        #expect(status.local.operation == .merge)
    }

    @Test func statusOutsideARepositoryThrows() async throws {
        let outside = (repo.root as NSString).appendingPathComponent("outside")
        try FileManager.default.createDirectory(atPath: outside, withIntermediateDirectories: true)

        await #expect(throws: WorktreeError.self) {
            try await repository.status(of: outside, settings: .standard)
        }
    }

    @Test func listOutsideARepositoryThrows() async throws {
        let outside = (repo.root as NSString).appendingPathComponent("outside")
        try FileManager.default.createDirectory(atPath: outside, withIntermediateDirectories: true)

        await #expect(throws: WorktreeError.self) {
            try await repository.list(projectPath: outside, settings: .standard)
        }
    }

    @Test func baseBranchFallsBackWithoutARemote() async {
        #expect(await repository.baseBranch(projectPath: repo.path, remote: "origin") == "origin/main")
        #expect(await repository.baseBranch(projectPath: repo.path, remote: "upstream") == "upstream/main")
    }

    @Test func createsAWorktreeForANewBranchNextToTheProject() async throws {
        let created = try await repository.create(branch: "topic/new", base: "main", projectPath: repo.path, settings: .standard)

        #expect(created.branch == "topic/new")
        #expect(created.path == (repo.root as NSString).appendingPathComponent("repo-topic-new"))
        #expect(repo.exists(created.path))
        let worktrees = try await repository.list(projectPath: repo.path, settings: .standard)
        #expect(worktrees.map(\.branch).contains("topic/new"))
    }

    @Test func createsAWorktreeForAnExistingBranch() async throws {
        let created = try await repository.create(branch: "feature", base: "main", projectPath: repo.path, settings: .standard)

        #expect(repo.exists((created.path as NSString).appendingPathComponent("feature.txt")))
    }

    @Test func createsTheWorktreeInTheConfiguredFolderAndCopiesIncludedFiles() async throws {
        try repo.write("KEY = 1\n", to: "Secrets.xcconfig")
        try repo.write("<plist/>\n", to: "Config/Keys.plist")
        var settings = GitSettings.standard
        settings.worktrees.folder = ".worktrees"
        settings.worktrees.include = ["Secrets.xcconfig", "/Config/Keys.plist", "*.local", "Missing.txt"]

        let created = try await repository.create(branch: "topic/task", base: "main", projectPath: repo.path, settings: settings)

        #expect(created.path == (repo.path as NSString).appendingPathComponent(".worktrees/topic-task"))
        #expect(repo.exists((created.path as NSString).appendingPathComponent("Secrets.xcconfig")))
        #expect(repo.exists((created.path as NSString).appendingPathComponent("Config/Keys.plist")))
        #expect(repo.exists((created.path as NSString).appendingPathComponent("Missing.txt")) == false)
        let worktrees = try await repository.list(projectPath: repo.path, settings: settings)
        #expect(worktrees.first { $0.branch == "topic/task" }?.kind == .linked)
    }

    // MARK: Location

    @Test func withoutAnIgnoreRuleWorktreesGoNextToTheProject() async {
        #expect(await repository.location(projectPath: repo.path, settings: .standard) == .nextToProject)
    }

    @Test func theConfiguredFolderWins() async throws {
        try await repository.keepInsideProject(projectPath: repo.path)
        var settings = GitSettings.standard
        settings.worktrees.folder = "../trees"

        #expect(await repository.location(projectPath: repo.path, settings: settings) == .configured(folder: "../trees"))
    }

    @Test func keepInsideProjectAddsThePatternToTheExcludeOnce() async throws {
        try await repository.keepInsideProject(projectPath: repo.path)
        try await repository.keepInsideProject(projectPath: repo.path)

        let exclude = try String(contentsOfFile: (repo.path as NSString).appendingPathComponent(".git/info/exclude"), encoding: .utf8)
        #expect(exclude.components(separatedBy: "\n").filter { $0 == ".worktrees/" }.count == 1)
        #expect(await repository.location(projectPath: repo.path, settings: .standard) == .insideProject)
    }

    @Test func aGitignoreRuleAlsoPutsWorktreesInside() async throws {
        try repo.write(".worktrees/\n", to: ".gitignore")

        #expect(await repository.location(projectPath: repo.path, settings: .standard) == .insideProject)
    }

    @Test func afterKeepInsideProjectANewWorktreeIsInsideAndTheMainCheckoutStaysClean() async throws {
        try await repository.keepInsideProject(projectPath: repo.path)

        let created = try await repository.create(branch: "topic/inside", base: "main", projectPath: repo.path, settings: .standard)

        #expect(created.path == (repo.path as NSString).appendingPathComponent(".worktrees/topic-inside"))
        #expect(repo.exists(created.path))
        #expect(try await repo.git("status", "--porcelain").isEmpty)
    }

    @Test func aNegatedGitignoreRuleFailsTheChange() async throws {
        try repo.write("!.worktrees/\n", to: ".gitignore")

        await #expect(throws: WorktreeError.self) {
            try await repository.keepInsideProject(projectPath: repo.path)
        }
    }

    @Test func aWorktreeNeedsBootstrapWhenTheMarkerIsOnlyInTheMainCheckout() async throws {
        try repo.write("echo hi\n", at: (repo.linkedPath as NSString).appendingPathComponent("scripts/bootstrap.sh"))
        try FileManager.default.createDirectory(atPath: (repo.path as NSString).appendingPathComponent("Pods"), withIntermediateDirectories: true)

        let worktrees = try await repository.list(projectPath: repo.path, settings: .withBootstrap)

        #expect(worktrees.map(\.needsBootstrap) == [false, true])
        #expect(try await repository.list(projectPath: repo.path, settings: .standard).map(\.needsBootstrap) == [false, false])
    }

    @Test func invalidBranchNameThrows() async throws {
        let error = await #expect(throws: WorktreeError.self) {
            try await repository.create(branch: "bad..name", base: "main", projectPath: repo.path, settings: .standard)
        }
        guard case .invalidBranchName? = error else {
            Issue.record("Expected .invalidBranchName, got \(String(describing: error))")
            return
        }
    }

    @Test func removesADirtyWorktree() async throws {
        try repo.write("dirty\n", at: (repo.linkedPath as NSString).appendingPathComponent("dirty.txt"))
        let linked = try #require(try await repository.list(projectPath: repo.path, settings: .standard).last)

        try await repository.remove(linked, projectPath: repo.path)

        #expect(try await repository.list(projectPath: repo.path, settings: .standard).count == 1)
        #expect(repo.exists(repo.linkedPath) == false)
    }

    @Test func prunesAMissingWorktree() async throws {
        try FileManager.default.removeItem(atPath: repo.linkedPath)
        let before = try await repository.list(projectPath: repo.path, settings: .standard)

        try await repository.prune(projectPath: repo.path)

        #expect(before.last?.isMissing == true)
        #expect(try await repository.list(projectPath: repo.path, settings: .standard).count == 1)
    }

    @Test func deletesOnlyMergedBranches() async throws {
        try await repository.deleteBranch("merged-branch", projectPath: repo.path)

        #expect(try await repo.git("branch", "--list", "merged-branch").isEmpty)
        await #expect(throws: WorktreeError.self) {
            try await repository.deleteBranch("feature", projectPath: repo.path)
        }
    }

    @Test func fetchWithoutARemoteThrows() async {
        await #expect(throws: WorktreeError.self) {
            try await repository.fetch(projectPath: repo.path, remote: "origin")
        }
    }

    @Test func bootstrapStreamsTheScript() async throws {
        try repo.write("echo boot\necho done\n", at: (repo.linkedPath as NSString).appendingPathComponent("scripts/bootstrap.sh"))
        let lines = LineBox()

        try await repository.bootstrap(worktreePath: repo.linkedPath, script: "scripts/bootstrap.sh") { lines.append($0) }

        #expect(lines.values == ["boot", "done"])
    }

    @Test func bootstrapRunsABashScriptWithoutTheExecutableBitThroughBash() async throws {
        let script = "#!/bin/bash\nset -eu\ncd \"$(dirname \"${BASH_SOURCE[0]}\")\"\nbasename \"$(pwd)\"\n"
        try repo.write(script, at: (repo.linkedPath as NSString).appendingPathComponent("scripts/init.sh"))
        let lines = LineBox()

        try await repository.bootstrap(worktreePath: repo.linkedPath, script: "scripts/init.sh") { lines.append($0) }

        #expect(lines.values == ["scripts"])
    }

    @Test func bootstrapRunsAnEnvShebangThroughTheNamedShell() async throws {
        try repo.write("#!/usr/bin/env bash\necho \"${BASH_VERSION:+bash}\"\n", at: (repo.linkedPath as NSString).appendingPathComponent("init.sh"))
        let lines = LineBox()

        try await repository.bootstrap(worktreePath: repo.linkedPath, script: "init.sh") { lines.append($0) }

        #expect(lines.values == ["bash"])
    }

    @Test func failingBootstrapThrows() async throws {
        try repo.write("exit 3\n", at: (repo.linkedPath as NSString).appendingPathComponent("setup.sh"))

        let error = await #expect(throws: WorktreeError.self) {
            try await repository.bootstrap(worktreePath: repo.linkedPath, script: "setup.sh") { _ in }
        }
        guard case .command(let message)? = error else {
            Issue.record("Expected .command, got \(String(describing: error))")
            return
        }
        #expect(message == "setup.sh exited with code 3.")
    }

    private func startedCommands(after index: Int) -> [String] {
        repo.recorder.events.dropFirst(index).compactMap { event in
            guard case .started(let command, _, _, _) = event.payload else { return nil }
            return command
        }
    }

    private func startConflictingMerge() async throws {
        try await repo.git("switch", "-q", "-c", "clash")
        try repo.write("clash\n", to: "README.md")
        try await repo.commitAll("Clash")
        try await repo.git("switch", "-q", "main")
        try repo.write("main side\n", to: "README.md")
        try await repo.commitAll("Main side")
        let merge = try await repo.shell.run("git", ["merge", "clash"], cwd: repo.path, environment: [:])
        #expect(merge.exitCode != 0)
    }
}

private final class LineBox: @unchecked Sendable {
    private let lock = NSLock()
    private var lines: [String] = []

    var values: [String] {
        lock.withLock { lines }
    }

    func append(_ line: String) {
        lock.withLock { lines.append(line) }
    }
}
