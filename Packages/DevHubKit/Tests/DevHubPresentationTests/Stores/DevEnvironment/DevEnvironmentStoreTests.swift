import Foundation
import Testing
import DevHubDomain
import DevHubMocks
import DevHubTestSupport
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentStoreTests {
    private let harness = StoreHarness()
    private let readAt = Date(timeIntervalSince1970: 1_800_000_000)

    private var repository: SpyDevEnvironmentRepository {
        harness.spies.devEnvironment
    }

    private var activity: ActivityLog {
        harness.activity
    }

    private var store: DevEnvironmentStore {
        harness.devEnvironment
    }

    init() {
        repository.pathsResult = DevEnvironmentPaths(shell: .zsh, home: "/Users/alex", terminal: "/opt/homebrew/bin:/usr/local/go/bin:/usr/bin", app: "/usr/bin:/bin")
        repository.foldersResult = [
            "/opt/homebrew/bin": DevEnvironmentFolder(path: "/opt/homebrew/bin", state: .folder, commandCount: 2),
            "/usr/bin": DevEnvironmentFolder(path: "/usr/bin", state: .folder, commandCount: 900),
            "/bin": DevEnvironmentFolder(path: "/bin", state: .folder, commandCount: 30),
        ]
        repository.toolsResult = [
            DevEnvironmentTool(spec: spec("gh"), terminalCopies: ["/opt/homebrew/bin/gh"], resolvedPath: nil, appPath: "/opt/homebrew/bin/gh", version: "2.80.0", appVersion: nil, isSkipped: false),
        ]
    }

    @Test func openingReadsEverythingButHomebrew() async {
        await store.open()

        #expect(repository.calls.contains(.homebrew) == false)
        #expect(repository.calls.contains(.paths))
        #expect(repository.calls.contains(.shellFiles(.zsh)))
        #expect(repository.calls.contains(.tools(terminalPath: ["/opt/homebrew/bin", "/usr/local/go/bin", "/usr/bin"], developerDirectory: .xcode("/Applications/Xcode.app/Contents/Developer"))))
        #expect(store.readAt == readAt)
        #expect(store.terminalPathRows?.map(\.status.text) == ["OK", "Missing", "OK"])
        #expect(store.appPathRows?.map(\.path) == ["/usr/bin", "/bin"])
        #expect(store.toolSections?.first?.rows.map(\.name) == ["xcode-select -p"])
        #expect(store.findings.map(\.title) == ["The PATH folder /usr/local/go/bin does not exist"])
        #expect(store.terminalNotice == nil)
    }

    @Test func aSecondOpenReadsNothingAndRefreshReadsAgain() async {
        await store.open()
        let first = repository.calls.count

        await store.open()
        #expect(repository.calls.count == first)

        await store.refresh()
        #expect(repository.calls.count == first * 2)
    }

    @Test func homebrewLoadsOnlyWhenAskedAndOnce() async {
        repository.homebrewResult = .success(MockData.devEnvironmentHomebrew)
        await store.open()

        await store.loadHomebrew()
        await store.loadHomebrew()

        #expect(repository.calls.filter { $0 == .homebrew }.count == 1)
        #expect(store.homebrewModel?.onRequest.map(\.name) == ["gh", "glab", "node", "python@3.13", "ffmpeg"])
        #expect(store.homebrewModel?.outdated == nil)
    }

    @Test func refreshReadsHomebrewAgainOnlyWhenItWasLoaded() async {
        repository.homebrewResult = .success(MockData.devEnvironmentHomebrew)
        await store.refresh()
        #expect(repository.calls.contains(.homebrew) == false)

        await store.loadHomebrew()
        await store.refresh()

        #expect(repository.calls.filter { $0 == .homebrew }.count == 2)
    }

    @Test func newerVersionsComeOnlyFromTheButton() async {
        repository.homebrewResult = .success(MockData.devEnvironmentHomebrew)
        repository.outdatedResult = .success(MockData.devEnvironmentOutdated)
        await store.loadHomebrew()
        #expect(repository.calls.contains(.outdated) == false)

        await store.checkOutdated()

        #expect(repository.calls.filter { $0 == .outdated }.count == 1)
        #expect(store.homebrewModel?.outdated?.map(\.upgradeCommand) == ["brew upgrade gh", "brew upgrade node"])
    }

    @Test func homebrewThatIsMissingIsShownWithoutAFailureInTheLog() async {
        await store.loadHomebrew()

        #expect(store.homebrewState == .failed("Homebrew is not installed."))
        #expect(activity.events.isEmpty)
    }

    @Test func aFailedHomebrewReadIsLogged() async {
        repository.homebrewResult = .failure(DevEnvironmentError.command("Error: broken"))

        await store.loadHomebrew()

        #expect(store.homebrewState == .failed("Error: broken"))
        #expect(activity.events.first?.title == "Cannot read Homebrew")
    }

    @Test func aFailedTerminalReadShowsANoticeAndThePathOfDevHub() async {
        repository.pathsResult = DevEnvironmentPaths(shell: .zsh, home: "/Users/alex", terminal: nil, app: "/usr/bin:/bin")

        await store.refresh()

        #expect(store.terminalNotice == DevEnvironmentText.terminalUnknown)
        #expect(store.terminalPathRows?.map(\.path) == ["/usr/bin", "/bin"])
        #expect(repository.calls.contains(.tools(terminalPath: ["/usr/bin", "/bin"], developerDirectory: .xcode("/Applications/Xcode.app/Contents/Developer"))))
        #expect(store.findings.isEmpty)
        #expect(activity.events.first?.title == "Cannot read the terminal setup")
    }

    @Test func anotherShellShowsANoticeWithoutALogLine() async {
        repository.pathsResult = DevEnvironmentPaths(shell: .other("fish"), home: "/Users/alex", terminal: nil, app: "/usr/bin")

        await store.refresh()

        #expect(store.terminalNotice == DevEnvironmentText.terminalNotRead(shell: .other("fish")))
        #expect(activity.events.isEmpty)
    }

    private func spec(_ name: String) -> DevEnvironmentToolSpec {
        DevEnvironmentToolSpec(group: .codeHostsAndAI, tool: DoctorTool(name: name, versionArguments: ["--version"], purpose: "", installCommand: ""))
    }
}
