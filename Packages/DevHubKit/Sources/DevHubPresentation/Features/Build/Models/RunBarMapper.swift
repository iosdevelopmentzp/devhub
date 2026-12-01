import Foundation
import DevHubDomain
import DevHubUI

enum RunBarMapper {

    static func model(
        state: BuildState,
        target: Simulator?,
        runtime: String?,
        identity: IdentityContext?,
        mockState: MockServerState?,
        hasLog: Bool,
        isLoadingSimulators: Bool,
        lastBuild: LastBuild?,
        isCommandProject: Bool = false
    ) -> RunBarModel {
        let isPhysical = target?.isPhysical == true
        let canUseXcode = target != nil && isCommandProject == false
        return RunBarModel(
            targetLabel: "Target",
            target: target.map { targetModel(for: $0, runtime: runtime, identity: identity, mockState: mockState, cleanInstallIsOn: state.cleanInstall) },
            noTargetText: "No simulator or device selected",
            progress: progress(state.phase),
            outcome: outcome(state.phase, targetName: target?.name, scheme: state.scheme),
            isRunning: state.isRunning,
            canRun: target != nil,
            canAttach: canUseXcode,
            canRunLastBuild: canUseXcode,
            runHint: isPhysical ? "Build and launch on the target device (⌘R)" : "Build and launch on the target simulator (⌘R)",
            attachHint: attachHint(isCommandProject: isCommandProject, isPhysical: isPhysical),
            lastBuildTitle: lastBuildTitle(lastBuild, scheme: state.scheme, configuration: state.configuration, isCommandProject: isCommandProject),
            lastBuildHint: isCommandProject
                ? "Run Last Build needs an Xcode project. This project builds with its commands."
                : "Run Last Build (⌃⌘R) or Attach Last Build (⌃⇧⌘R): install the last build and launch it, without a build",
            canShowLog: hasLog,
            canRefreshSimulators: isLoadingSimulators == false
        )
    }

    private static func targetModel(
        for simulator: Simulator,
        runtime: String?,
        identity: IdentityContext?,
        mockState: MockServerState?,
        cleanInstallIsOn: Bool
    ) -> RunBarModel.Target {
        RunBarModel.Target(
            id: simulator.id,
            name: simulator.name,
            icon: SimulatorRowMapper.kindIcon(simulator.kind),
            runtimeTag: runtime.map { TagModel($0) },
            identity: identity.flatMap { $0.isInstalled ? IdentityPanelMapper.summary(context: $0, mockState: mockState) : nil },
            identityMissingText: identity.flatMap { $0.isInstalled ? nil : (simulator.isPhysical ? "App not installed on this device" : "App not installed on this simulator") },
            launch: identity.map { IdentityPanelMapper.launch(context: $0) },
            cleanInstallNote: identity.map { IdentityPanelMapper.cleanInstallNote(context: $0, cleanInstallIsOn: cleanInstallIsOn) }
        )
    }

    private static func lastBuildTitle(_ lastBuild: LastBuild?, scheme: String, configuration: String, isCommandProject: Bool) -> String {
        if isCommandProject { return "Needs an Xcode project" }
        guard let lastBuild else { return "No \(configuration) build of \(scheme) found" }
        return "Last build · \(lastBuild.builtAt.relativeDescription)"
    }

    private static func attachHint(isCommandProject: Bool, isPhysical: Bool) -> String {
        if isCommandProject { return "Build & Attach needs an Xcode project. This project builds with its commands." }
        if isPhysical { return "Build, launch stopped with devicectl --start-stopped and attach Xcode (⇧⌘R). Xcode's console stays empty for an attached process." }
        return "Build, launch frozen with --wait-for-debugger and attach Xcode (⇧⌘R). Xcode's console stays empty for an attached process."
    }

    private static func progress(_ phase: BuildState.Phase) -> RunBarModel.Progress? {
        guard case .running(let step, let value) = phase else { return nil }
        return RunBarModel.Progress(step: step, value: value)
    }

    private static func outcome(_ phase: BuildState.Phase, targetName: String?, scheme: String) -> RunBarModel.Outcome? {
        switch phase {
        case .succeeded(let date, let launched):
            RunBarModel.Outcome(
                tint: .green,
                text: launched ? "Launched on \(targetName ?? "the target") · \(date.relativeDescription)" : "Built \(scheme), not launched · \(date.relativeDescription)",
                isFailure: false
            )
        case .failed(let message):
            RunBarModel.Outcome(tint: .red, text: message, isFailure: true)
        case .idle, .running:
            nil
        }
    }
}
