import SwiftUI
import DevHubDomain
import DevHubUI

extension View {

    func inject(_ assembly: PresentationAssembly) -> some View {
        self
            .aiLaunchDebugOverlay()
            .environment(assembly.commandLog)
            .environment(assembly.commandLine)
            .environment(assembly.session)
            .environment(assembly.config)
            .environment(assembly.navigator)
            .environment(assembly.activity)
            .environment(assembly.operations)
            .environment(assembly.toaster)
            .environment(assembly.notifier)
            .environment(assembly.doctor)
            .environment(assembly.crashes)
            .environment(assembly.xcodes)
            .environment(assembly.keepAwake)
            .environment(assembly.simulatorQA)
            .environment(assembly.media)
            .environment(assembly.appData)
            .environment(assembly.diskCleanup)
            .environment(assembly.listeningPorts)
            .environment(assembly.devEnvironment)
            .environment(assembly.clipboard)
            .environment(assembly.projectDependencies)
            .environment(assembly.videoCompression)
            .environment(assembly.tickets)
            .environment(assembly.pullRequestReviews)
            .environment(assembly.flakyTests)
            .environment(assembly.supportBundle)
            .environment(assembly.appCrash)
            .environment(assembly.output)
            .environment(assembly.layout)
            .environment(assembly.settings)
            .environment(assembly.usage)
            .environment(assembly.worktrees)
            .environment(assembly.git)
            .environment(assembly.workContext)
            .environment(assembly.branchMarks)
            .environment(assembly.branchOwnership)
            .environment(assembly.scriptList)
            .environment(assembly.changes)
            .environment(assembly.hiddenFiles)
            .environment(assembly.history)
            .environment(assembly.branchStatus)
            .environment(assembly.ciBranchRuns)
            .environment(assembly.pullRequests)
            .environment(assembly.openPullRequests)
            .environment(assembly.ciWatch)
            .environment(assembly.ciDiagnostics)
            .environment(assembly.inbox)
            .environment(assembly.newPullRequest)
            .environment(assembly.aiText)
            .environment(assembly.pullRequestDetails)
            .environment(assembly.pullRequestPeople)
            .environment(assembly.pullRequestSubscriptions)
            .environment(assembly.ciAutoRerun)
            .environment(assembly.simulators)
            .environment(assembly.identity)
            .environment(assembly.build)
            .environment(assembly.testRuns)
            .environment(assembly.simulatorStatuses)
            .environment(assembly.configActions)
            .environment(assembly.logs)
            .environment(assembly.mockSets)
            .environment(assembly.mockServer)
            .environment(assembly.network)
            .environment(assembly.messaging)
            .environment(assembly.aiSessions)
            .environment(assembly.aiLaunch)
            .environment(assembly.aiActivity)
            .environment(assembly.updates)
            .environment(assembly.appActions)
            .modifier(CodeHostWordsModifier(remote: assembly.codeHostRemote))
            .modifier(DiffFontSizeModifier(settings: assembly.settings))
            .environment(\.hintCenter, assembly.hints)
            .environment(\.copyToPasteboard, { value, label in assembly.toaster.copy(value, label: label) })
    }

    @ViewBuilder
    private func aiLaunchDebugOverlay() -> some View {
        #if DEBUG
        overlay { AILaunchDebugOverlay() }
        #else
        self
        #endif
    }
}
