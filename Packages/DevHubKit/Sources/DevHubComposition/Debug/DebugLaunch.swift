#if DEBUG
import Foundation
import DevHubPresentation

@MainActor
enum DebugLaunch {
    static func apply(assembly: PresentationAssembly, windows: AppWindows) {
        let environment = ProcessInfo.processInfo.environment
        if let mode = environment["DEVHUB_WINDOW_MODE"] {
            assembly.debugSetWindowMode(mode)
        }
        if let path = environment["DEVHUB_PROJECT"] {
            assembly.debugAddProject(path: path)
        }
        if let state = environment["DEVHUB_UPDATE_STATE"] {
            assembly.debugSetUpdateState(state)
        }
        if let size = environment["DEVHUB_PANEL_SIZE"] {
            assembly.debugSetPanelSize(size)
        }
        let runs = (environment["DEVHUB_RUN_ACTION"] ?? "").split(separator: ",").map(String.init)
        let request = environment["DEVHUB_REQUEST_ACTION"]
        if runs.isEmpty == false || request != nil {
            Task {
                for id in runs {
                    await assembly.debugRunAction(id, prompt: false)
                }
                if let request {
                    await assembly.debugRunAction(request, prompt: true)
                }
            }
        }
        if let target = environment["DEVHUB_BUILD_RUN"] {
            Task {
                await assembly.debugBuildRun(target: target, profile: environment["DEVHUB_BUILD_PROFILE"], identity: environment["DEVHUB_LAUNCH_ID"], branch: environment["DEVHUB_BUILD_BRANCH"], lastBuild: environment["DEVHUB_BUILD_LAST"] == "1")
            }
        }
        if let pin = environment["DEVHUB_BUILD_PIN"] {
            Task {
                await assembly.debugPinBuildSource(pin)
            }
        }
        if let mocks = environment["DEVHUB_MOCK"] {
            Task {
                await assembly.debugApplyMocks(mocks)
            }
        }
        if let streams = environment["DEVHUB_LOG_STREAMS"] {
            Task {
                await assembly.debugStreamLogs(streams.split(separator: ",").map(String.init))
            }
        }
        if environment["DEVHUB_CLIPBOARD"] == "on" {
            Task {
                await assembly.debugTurnOnClipboard()
            }
        }
        if let script = environment["DEVHUB_GIT_OPS"] {
            Task {
                await assembly.debugRunGitOps(script)
            }
        }
        guard environment["DEVHUB_OPEN_PANEL"] == "1" else { return }
        if let tab = environment["DEVHUB_TAB"] {
            assembly.debugShowTab(tab)
        }
        if let section = environment["DEVHUB_GIT_SECTION"] {
            assembly.debugShowGitSection(section)
        }
        if let scope = environment["DEVHUB_GIT_SCOPE"] {
            assembly.debugShowGitScope(scope)
        }
        if let row = environment["DEVHUB_GIT_EXPAND"] {
            Task {
                await assembly.debugExpandGitRow(row)
            }
        }
        if let layout = environment["DEVHUB_DIFF_LAYOUT"] {
            assembly.debugSetDiffLayout(layout)
        }
        if let iid = environment["DEVHUB_PULL_REQUEST"] {
            if environment["DEVHUB_PULL_REQUEST_WINDOW"] == "1" {
                Task {
                    guard let summary = await assembly.debugPullRequest(iid) else { return }
                    windows.showPullRequestWindow(summary)
                }
            } else {
                assembly.debugShowPullRequest(iid)
            }
            if let path = environment["DEVHUB_REVEAL_FILE"] {
                Task {
                    await assembly.debugRevealFile(path, in: iid)
                }
            }
            if let path = environment["DEVHUB_SCROLL_BENCH"], let number = Int(iid) {
                Task {
                    await windows.debugScrollBench(iid: number, to: path, assembly: assembly)
                }
            }
            if let text = environment["DEVHUB_FIND"] {
                Task {
                    await assembly.debugFind(text, in: iid)
                }
            }
        }
        if let key = environment["DEVHUB_TICKET"] {
            Task {
                await assembly.debugShowTicket(key)
            }
        }
        if let query = environment["DEVHUB_PALETTE"] {
            assembly.debugOpenPalette(query: query)
        }
        if environment["DEVHUB_SHOW_OUTPUT"] == "1" {
            assembly.debugShowOutput()
        }
        if let key = environment["DEVHUB_AI_LAUNCH_CARD"] {
            assembly.debugOpenLaunchCard(key)
        }
        if let command = environment["DEVHUB_COMMAND_LINE"] {
            Task {
                await assembly.debugRunCommandLine(command)
            }
        }
        let delay = Double(environment["DEVHUB_SNAPSHOT_DELAY"] ?? "") ?? 1.0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if environment["DEVHUB_PULL_REQUEST_WINDOW"] != "1" {
                windows.debugShowPanel()
            }
            guard let path = environment["DEVHUB_SNAPSHOT"] else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                windows.debugSnapshot(to: path)
            }
        }
    }
}
#endif
