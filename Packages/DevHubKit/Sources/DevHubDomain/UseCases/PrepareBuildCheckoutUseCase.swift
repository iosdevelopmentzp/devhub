import Foundation

package struct PrepareBuildCheckoutUseCase: Sendable {
    package struct Prepared: Sendable {
        package let path: String
        package let worktreeName: String?
        package let createdWorktree: Bool
        package let bootstrapped: Bool
        package let worktreeListWasStale: Bool

        package init(path: String, worktreeName: String?, createdWorktree: Bool, bootstrapped: Bool, worktreeListWasStale: Bool) {
            self.path = path
            self.worktreeName = worktreeName
            self.createdWorktree = createdWorktree
            self.bootstrapped = bootstrapped
            self.worktreeListWasStale = worktreeListWasStale
        }
    }

    package let worktrees: any WorktreeRepository
    package let createWorktree: CreateWorktreeUseCase

    package func execute(
        source: BuildSourceChoice,
        worktrees known: [Worktree],
        mainCheckoutPath: String,
        contextPath: String,
        projectName: String,
        projectPath: String,
        baseBranch: String,
        settings: GitSettings,
        onStep: @escaping @Sendable (String) -> Void,
        onBootstrap: @escaping @Sendable (_ path: String, _ isRunning: Bool) -> Void
    ) async throws -> Prepared {
        var current = known
        var createdWorktree = false
        var worktreeListWasStale = false
        if case .branch(let name) = source, BuildSourceResolver.checkoutPath(forBranch: name, in: current, remote: settings.remote) == nil {
            current = try await freshList(branch: name, projectPath: projectPath, settings: settings)
            if BuildSourceResolver.checkoutPath(forBranch: name, in: current, remote: settings.remote) == nil {
                onStep("Creating a worktree for \(name)")
                current = try await create(branch: name, baseBranch: baseBranch, projectPath: projectPath, settings: settings)
                createdWorktree = true
            } else {
                worktreeListWasStale = true
            }
        }
        let path = BuildSourceResolver.resolve(
            source: source,
            worktrees: current,
            mainCheckoutPath: mainCheckoutPath,
            contextPath: contextPath,
            projectName: projectName,
            remote: settings.remote
        ).path
        let worktree = current.first { $0.path == path }
        guard let worktree, let script = settings.worktrees.bootstrap, needsBootstrap(worktree, created: createdWorktree, settings: settings.worktrees) else {
            return Prepared(
                path: path,
                worktreeName: worktree?.displayName,
                createdWorktree: createdWorktree,
                bootstrapped: false,
                worktreeListWasStale: worktreeListWasStale
            )
        }
        onStep("Running \(script) in \(worktree.displayName)")
        onBootstrap(worktree.path, true)
        defer { onBootstrap(worktree.path, false) }
        do {
            try await worktrees.bootstrap(worktreePath: worktree.path, script: script) { _ in }
        } catch {
            throw BuildSourceError.bootstrapFailed(
                worktreeName: worktree.displayName,
                path: worktree.path,
                createdWorktree: createdWorktree,
                message: error.localizedDescription
            )
        }
        return Prepared(
            path: path,
            worktreeName: worktree.displayName,
            createdWorktree: createdWorktree,
            bootstrapped: true,
            worktreeListWasStale: worktreeListWasStale
        )
    }

    private func needsBootstrap(_ worktree: Worktree, created: Bool, settings: WorktreeSettings) -> Bool {
        worktree.needsBootstrap || (created && worktree.isMain == false && settings.bootstrapMarker == nil)
    }

    private func freshList(branch name: String, projectPath: String, settings: GitSettings) async throws -> [Worktree] {
        do {
            return try await worktrees.list(projectPath: projectPath, settings: settings)
        } catch {
            throw BuildSourceError.creationFailed(branch: name, message: error.localizedDescription)
        }
    }

    private func create(branch name: String, baseBranch: String, projectPath: String, settings: GitSettings) async throws -> [Worktree] {
        let created: NewWorktree?
        do {
            created = try await createWorktree.execute(branch: name, base: baseBranch, projectPath: projectPath, settings: settings)
        } catch {
            throw BuildSourceError.creationFailed(branch: name, message: error.localizedDescription)
        }
        guard let created else { throw BuildSourceError.worktreeNotCreated(name) }
        let listed = (try? await worktrees.list(projectPath: projectPath, settings: settings)) ?? []
        guard listed.contains(where: { $0.path == created.path }) else { throw BuildSourceError.worktreeNotCreated(name) }
        return listed
    }
}
