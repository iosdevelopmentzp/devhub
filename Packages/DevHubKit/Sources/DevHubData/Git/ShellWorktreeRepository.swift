import Foundation
import DevHubDomain

struct ShellWorktreeRepository: WorktreeRepository {
    let shell: ShellRunner
    let git: GitCommandRunner
    let mergedBranches: MergedBranchesQuery

    init(shell: ShellRunner) {
        self.shell = shell
        git = GitCommandRunner(shell: shell)
        mergedBranches = MergedBranchesQuery(git: git)
    }

    func list(projectPath: String, settings: GitSettings) async throws -> [Worktree] {
        try await listing(projectPath: projectPath, settings: settings).worktrees
    }

    func listing(projectPath: String, settings: GitSettings) async throws -> WorktreeListing {
        let root = (projectPath as NSString).expandingTildeInPath
        let listing = try await git.run(["worktree", "list", "--porcelain"], in: root)
        let entries = WorktreePorcelainParser.parse(listing)
        guard let mainPath = entries.first?.path else { throw WorktreeError.notARepository(projectPath) }

        let base = await base(in: root, settings: settings)
        async let merged = merged(in: root, remote: settings.remote, base: base)
        async let tracking = trackingInfo(in: root, base: base)
        let (mergedSet, trackingMap) = await (merged, tracking)

        let worktrees = await withTaskGroup(of: (Int, Worktree).self) { group in
            for (index, entry) in entries.enumerated() {
                group.addTask {
                    (index, await details(for: entry, index: index, mainPath: mainPath, merged: mergedSet, tracking: trackingMap, settings: settings.worktrees, remote: settings.remote))
                }
            }
            var result: [(Int, Worktree)] = []
            for await item in group {
                result.append(item)
            }
            return result.sorted { $0.0 < $1.0 }.map(\.1)
        }
        return WorktreeListing(worktrees: worktrees, localBranches: trackingMap.keys.sorted())
    }

    func status(of checkoutPath: String, settings: GitSettings) async throws -> CheckoutStatus {
        let path = (checkoutPath as NSString).expandingTildeInPath
        async let output = git.run(["status", "--porcelain=v2", "--branch"], in: path)
        async let distance = baseDistance(in: path, settings: settings)
        var status = GitStatusParser.checkout(try await output)
        let counts = await distance
        status.local.aheadOfBase = counts?.ahead
        status.local.behindBase = counts?.behind
        status.local.operation = GitOperationReader.operation(inCheckout: path)
        return status
    }

    func baseBranch(projectPath: String, remote: String) async -> String {
        let root = (projectPath as NSString).expandingTildeInPath
        let reference = (try? await git.run(["symbolic-ref", "--short", "refs/remotes/\(remote)/HEAD"], in: root))?.trimmed
        guard let reference, reference.isEmpty == false else { return GitSettingsPolicy.baseRef(remote: remote) }
        return reference
    }

    func fetch(projectPath: String, remote: String) async throws {
        _ = try await git.run(["fetch", "--prune", remote], in: (projectPath as NSString).expandingTildeInPath)
    }

    func remove(_ worktree: Worktree, projectPath: String) async throws {
        let root = (projectPath as NSString).expandingTildeInPath
        var arguments = ["worktree", "remove"]
        if worktree.isDirty || worktree.isLocked {
            arguments += ["--force", "--force"]
        }
        _ = try await git.run(arguments + [worktree.path], in: root)
    }

    func deleteBranch(_ branch: String, projectPath: String) async throws {
        _ = try await git.run(["branch", "-d", branch], in: (projectPath as NSString).expandingTildeInPath)
    }

    func prune(projectPath: String) async throws {
        _ = try await git.run(["worktree", "prune"], in: (projectPath as NSString).expandingTildeInPath)
    }

    func location(projectPath: String, settings: GitSettings) async -> WorktreeLocation {
        if let folder = settings.worktrees.folder {
            return .configured(folder: folder)
        }
        return await ignoresProjectFolder(in: (projectPath as NSString).expandingTildeInPath) ? .insideProject : .nextToProject
    }

    func keepInsideProject(projectPath: String) async throws {
        let root = (projectPath as NSString).expandingTildeInPath
        let excludePath = try await git.run(["rev-parse", "--git-path", "info/exclude"], in: root).trimmed
        let file = excludePath.hasPrefix("/") ? excludePath : (root as NSString).appendingPathComponent(excludePath)
        let existing = (try? String(contentsOfFile: file, encoding: .utf8)) ?? ""
        if let updated = WorktreePathPolicy.exclude(addingProjectFolderTo: existing) {
            try FileManager.default.createDirectory(atPath: (file as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
            try updated.write(toFile: file, atomically: true, encoding: .utf8)
        }
        guard await ignoresProjectFolder(in: root) else { throw WorktreeError.projectFolderNotIgnored }
    }

    func create(branch: String, base: String, projectPath: String, settings: GitSettings) async throws -> NewWorktree {
        let root = (projectPath as NSString).expandingTildeInPath
        let check = try await git.result(["check-ref-format", "--branch", branch], in: root)
        guard check.exitCode == 0 else { throw WorktreeError.invalidBranchName }

        let folder = WorktreePathPolicy.folder(for: await location(projectPath: root, settings: settings))
        let path = WorktreePathPolicy.path(forBranch: branch, root: root, folder: folder)
        let localExists = (try? await git.run(["rev-parse", "--verify", "--quiet", "refs/heads/\(branch)"], in: root)) != nil
        let remoteBranch = "\(settings.remote)/\(branch)"
        let remoteExists = (try? await git.run(["rev-parse", "--verify", "--quiet", "refs/remotes/\(remoteBranch)"], in: root)) != nil

        if localExists {
            _ = try await git.run(["worktree", "add", path, branch], in: root)
        } else if remoteExists {
            _ = try await git.run(["worktree", "add", "--track", "-b", branch, path, remoteBranch], in: root)
        } else {
            _ = try await git.run(["worktree", "add", "--no-track", "-b", branch, path, base], in: root)
        }
        copyIncludedFiles(settings.worktrees.include, from: root, to: path)
        return NewWorktree(path: path, branch: branch)
    }

    func bootstrap(worktreePath: String, script: String, onLine: @escaping @Sendable (String) -> Void) async throws {
        let path = (worktreePath as NSString).expandingTildeInPath
        let file = (path as NSString).appendingPathComponent(script)
        let invocation = ScriptInterpreter.invocation(file: file, arguments: [])
        let exitCode = try await shell.stream(invocation.executable, invocation.arguments, cwd: path, onLine: onLine)
        try Task.checkCancellation()
        guard exitCode == 0 else { throw WorktreeError.command("\(script) exited with code \(exitCode).") }
    }

    // MARK: Details

    private func details(
        for entry: WorktreePorcelainParser.Entry,
        index: Int,
        mainPath: String,
        merged: Set<String>,
        tracking: [String: TrackingInfoParser.Tracking],
        settings: WorktreeSettings,
        remote: String
    ) async -> Worktree {
        let exists = FileManager.default.fileExists(atPath: entry.path)
        var worktree = Worktree(
            id: entry.path,
            path: entry.path,
            branch: entry.branch,
            head: String(entry.head.prefix(9)),
            kind: index == 0 ? .main : .linked,
            isLocked: entry.isLocked,
            isMissing: entry.isPrunable || exists == false,
            changedFiles: 0,
            upstream: nil,
            isUpstreamGone: false,
            ahead: 0,
            behind: 0,
            isMerged: false,
            lastCommit: "",
            lastActivity: nil,
            needsBootstrap: false
        )
        guard worktree.isMissing == false else { return worktree }

        if let branch = entry.branch {
            let info = tracking[branch]
            worktree.upstream = info?.upstream
            worktree.isUpstreamGone = info?.isGone ?? false
            worktree.ahead = info?.ahead ?? 0
            worktree.behind = info?.behind ?? 0
            worktree.aheadOfBase = info?.aheadOfBase
            worktree.behindBase = info?.behindBase
            worktree.isMerged = index > 0 && MergedBranchPolicy.isMerged(
                branch: branch,
                upstream: info?.upstream,
                ahead: info?.ahead ?? 0,
                mergedBranches: merged,
                remote: remote
            )
        }

        async let status = try? git.run(["status", "--porcelain=v2"], in: entry.path)
        async let log = try? git.run(["log", "-1", "--format=%s%n%ct"], in: entry.path)
        let (statusOutput, logOutput) = await (status, log)

        worktree.changedFiles = statusOutput.map { GitStatusParser.checkout($0).local.changedFiles ?? 0 } ?? 0
        worktree.operation = GitOperationReader.operation(inCheckout: entry.path)
        let logLines = logOutput?.split(separator: "\n", maxSplits: 1).map(String.init) ?? []
        worktree.lastCommit = logLines.first ?? ""
        if logLines.count > 1, let seconds = TimeInterval(logLines[1].trimmed) {
            worktree.lastActivity = Date(timeIntervalSince1970: seconds)
        }
        worktree.needsBootstrap = index > 0 && needsBootstrap(entry.path, mainPath: mainPath, settings: settings)
        return worktree
    }

    private func needsBootstrap(_ path: String, mainPath: String, settings: WorktreeSettings) -> Bool {
        guard let script = settings.bootstrap, let marker = settings.bootstrapMarker else { return false }
        let manager = FileManager.default
        guard manager.fileExists(atPath: (path as NSString).appendingPathComponent(script)) else { return false }
        guard manager.fileExists(atPath: (mainPath as NSString).appendingPathComponent(marker)) else { return false }
        return manager.fileExists(atPath: (path as NSString).appendingPathComponent(marker)) == false
    }

    private func trackingInfo(in root: String, base: String) async -> [String: TrackingInfoParser.Tracking] {
        let format = "%(refname:short)%09%(upstream:short)%09%(upstream:track,nobracket)"
        if let output = try? await git.run(["for-each-ref", "--format=\(format)%09%(ahead-behind:\(base))", "refs/heads"], in: root) {
            return TrackingInfoParser.parse(output)
        }
        guard let output = try? await git.run(["for-each-ref", "--format=\(format)", "refs/heads"], in: root) else { return [:] }
        return TrackingInfoParser.parse(output)
    }

    private func base(in root: String, settings: GitSettings) async -> String {
        if let configured = settings.baseBranch { return configured }
        return await baseBranch(projectPath: root, remote: settings.remote)
    }

    private func merged(in root: String, remote: String, base: String) async -> Set<String> {
        await mergedBranches.branches(mergedInto: base, in: root).subtracting([BranchName(base, remote: remote).local])
    }

    private func baseDistance(in path: String, settings: GitSettings) async -> (ahead: Int, behind: Int)? {
        let bases = settings.baseBranch.map { [$0] } ?? ["\(settings.remote)/HEAD", GitSettingsPolicy.baseRef(remote: settings.remote)]
        for base in bases {
            guard let output = try? await git.run(["rev-list", "--left-right", "--count", "HEAD...\(base)"], in: path) else { continue }
            return TrackingInfoParser.baseDistance(output)
        }
        return nil
    }

    // MARK: Create helpers

    private func ignoresProjectFolder(in root: String) async -> Bool {
        let result = try? await git.result(["check-ignore", "-q", WorktreePathPolicy.ignorePattern], in: root)
        return result?.exitCode == 0
    }

    private func copyIncludedFiles(_ include: [String], from root: String, to path: String) {
        let manager = FileManager.default
        for entry in include {
            let relative = entry.trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard relative.isEmpty == false, relative.contains("*") == false else { continue }
            let source = (root as NSString).appendingPathComponent(relative)
            let destination = (path as NSString).appendingPathComponent(relative)
            guard manager.fileExists(atPath: source), manager.fileExists(atPath: destination) == false else { continue }
            try? manager.createDirectory(atPath: (destination as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
            try? manager.copyItem(atPath: source, toPath: destination)
        }
    }
}
