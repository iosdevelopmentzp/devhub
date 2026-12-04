import Foundation
import DevHubDomain

struct CommandLineEnvironment {
    let config: ConfigStore
    let session: ProjectSession
    let checkout: any CheckoutContext
    let worktrees: any WorktreeLookup
    let build: any BuildLookup
    let codeHosts: any CodeHostLookup
    let simulators: any SimulatorLookup
    let appVersion: String
    let home: String

    var location: CommandLineLocation {
        let projectPath = session.hasProject ? ProjectPath(session.selectedProject.path).expanded : ""
        let checkoutPath = checkout.checkoutPath.isEmpty ? projectPath : ProjectPath(checkout.checkoutPath).expanded
        let folder = checkoutPath.isEmpty ? home : checkoutPath
        let branch = checkout.currentBranch ?? worktrees.worktree(atPath: checkout.checkoutPath)?.branch
        return CommandLineLocation(folder: folder, branch: session.hasProject ? branch : nil)
    }

    func context(at location: CommandLineLocation) -> ActionContext {
        let project = session.selectedProject
        let target = build.target
        let simulator = target.flatMap { simulators.simulator(id: $0.id) }
        return ActionContextPolicy.make(ActionContextInputs(
            projectPath: ProjectPath(project.path).expanded,
            projectName: project.name,
            checkoutPath: location.folder,
            branch: location.branch ?? "",
            effective: config.effective(detectedSchemes: build.schemeOptions, detectedBaseBranch: worktrees.baseBranch),
            simulatorUDID: target?.id ?? "",
            simulatorName: target?.name ?? "",
            appPath: build.lastBuiltAppPath() ?? "",
            configDir: "",
            item: .none,
            inputs: [:],
            version: appVersion,
            profileID: target.flatMap { build.profile(for: $0.id) }?.id ?? "",
            hostKind: codeHosts.kind,
            containers: .none,
            simulatorState: simulator?.state,
            isPhysicalDevice: simulator?.isPhysical == true
        ))
    }
}
