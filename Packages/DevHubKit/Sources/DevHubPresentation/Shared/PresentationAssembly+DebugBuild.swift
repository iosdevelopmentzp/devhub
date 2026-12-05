#if DEBUG
import Foundation
import DevHubDomain

package extension PresentationAssembly {
    func debugBuildRun(target: String, profile: String?, identity: String?, branch: String?, lastBuild: Bool) async {
        await worktrees.refresh()
        await simulators.refresh()
        await config.reload()
        await build.refreshSchemes()
        guard let simulator = simulators.all.first(where: { $0.id == target || $0.name == target }) else {
            activity.log("Debug build", detail: "No simulator \(target).", outcome: .failure)
            return
        }
        build.selectTarget(id: simulator.id)
        if let profile {
            build.setProfile(profile)
        }
        if let identity {
            self.identity.setDesiredDeviceID(identity, for: simulator.id)
        }
        switch (branch, lastBuild) {
        case (let branch?, true):
            build.pin(branch: branch)
            build.runLastBuild()
        case (let branch?, false):
            build.run(branch: branch)
        case (nil, true):
            build.runLastBuild()
        case (nil, false):
            build.run()
        }
        for _ in 0..<3_000 {
            try? await Task.sleep(for: .milliseconds(100))
            guard build.isRunning else { break }
        }
        activity.log("Debug build", detail: "Finished: \(build.state.phase)", outcome: .info)
    }

    func debugPinBuildSource(_ value: String) async {
        await worktrees.refresh()
        if value == "context" {
            build.useContext()
        } else if value == "main" {
            build.pin(worktreeID: worktrees.mainCheckoutPath)
        } else if worktrees.worktree(atPath: value) != nil {
            build.pin(worktreeID: value)
        } else {
            build.pin(branch: value)
        }
    }
}
#endif
