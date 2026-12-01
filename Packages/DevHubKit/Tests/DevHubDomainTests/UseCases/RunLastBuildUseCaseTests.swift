import Foundation
import DevHubTestSupport
import Testing
@testable import DevHubDomain

@Suite struct RunLastBuildUseCaseTests {
    private let udid = BuildRequestFixture.udid
    private let product = BuildRequestFixture.product

    @Test func installsAndLaunchesTheLastBuildWithoutBuilding() async {
        let (ports, spies) = scriptedPorts()
        let request = BuildRequestFixture.incremental

        let result = await collect(useCase(ports).run(request))

        #expect(result.error == nil)
        #expect(result.events == [
            "step: Locating the last build",
            "output: App: /derived/App.app",
            "step: Booting iPhone 17",
            "step: Installing on iPhone 17",
            "step: Launching com.example.app",
            "launched: - - -",
        ])
        #expect(spies.build.calls == [.lastBuild(projectPath: "/repo", scheme: "App", configuration: "Debug", isPhysicalDevice: false)])
        #expect(spies.simulators.calls == [
            .boot(udid: udid),
            .waitUntilBooted(udid: udid),
            .install(udid: udid, appPath: product.appPath),
            .openInSimulatorApp(udid: udid),
            .launch(udid: udid, bundleID: product.bundleID, waitForDebugger: false, environment: [:]),
        ])
        #expect(spies.attacher.calls.isEmpty)
    }

    @Test func withoutABuildFailsBeforeTheBoot() async {
        let (ports, spies) = Ports.spies()

        let result = await collect(useCase(ports).run(BuildRequestFixture.incremental))

        #expect(result.events == ["step: Locating the last build"])
        #expect(result.error?.localizedDescription == "No Debug build of App in this checkout. Use Build or Build & Run first.")
        #expect(spies.simulators.calls.isEmpty)
    }

    @Test func attachLaunchesWaitingForTheDebuggerAndAttachesXcode() async {
        let (ports, spies) = scriptedPorts()
        spies.simulators.launchResult = .success(55)
        var request = BuildRequestFixture.incremental
        request.attachDebugger = true

        let result = await collect(useCase(ports).run(request))

        #expect(result.error == nil)
        #expect(Array(result.events.suffix(2)) == ["output: Waiting for debugger, pid 55", "step: Attaching Xcode to pid 55"])
        #expect(spies.simulators.calls.last == .launch(udid: udid, bundleID: product.bundleID, waitForDebugger: true, environment: [:]))
        #expect(spies.attacher.calls == [.attach(pid: 55, destination: .simulator(udid), projectPath: "/repo", container: nil)])
    }

    @Test func aPhysicalDeviceAsksForTheDeviceBuildAndSkipsTheBoot() async {
        let (ports, spies) = scriptedPorts()
        var request = BuildRequestFixture.incremental
        request.isPhysicalDevice = true

        let result = await collect(useCase(ports).run(request))

        #expect(result.error == nil)
        #expect(spies.build.calls == [.lastBuild(projectPath: "/repo", scheme: "App", configuration: "Debug", isPhysicalDevice: true)])
        #expect(spies.simulators.calls.isEmpty)
        #expect(spies.devices.calls == [
            .install(udid: udid, appPath: product.appPath),
            .launch(udid: udid, bundleID: product.bundleID, environment: [:]),
        ])
    }

    @Test func cleanInstallDeletesTheAppBeforeInstallingTheLastBuild() async {
        let (ports, spies) = scriptedPorts()
        var request = BuildRequestFixture.incremental
        request.cleanInstall = true

        _ = await collect(useCase(ports).run(request))

        #expect(Array(spies.simulators.calls.prefix(5)) == [
            .boot(udid: udid),
            .waitUntilBooted(udid: udid),
            .uninstallQuietly(udid: udid, bundleID: product.bundleID),
            .resetKeychain(udid: udid),
            .install(udid: udid, appPath: product.appPath),
        ])
    }

    private func scriptedPorts() -> (ports: Ports, spies: PortSpies) {
        let (ports, spies) = Ports.spies()
        spies.build.lastBuildResult = LastBuild(product: product, builtAt: Date(timeIntervalSince1970: 1_800_000_000))
        return (ports, spies)
    }

    private func useCase(_ ports: Ports) -> RunLastBuildUseCase {
        UseCases(ports: ports).runLastBuild
    }
}

private func describe(_ event: BuildEvent) -> String {
    switch event {
    case .step(let title, _): "step: \(title)"
    case .output(let line): "output: \(line)"
    case .launched(let record): "launched: \(record.profileID ?? "-") \(record.identity ?? "-") \(record.baseURL ?? "-")"
    case .issue(let issue): "issue: \(issue.message)"
    }
}

private func collect(_ stream: AsyncThrowingStream<BuildEvent, Error>) async -> (events: [String], error: (any Error)?) {
    var events: [String] = []
    do {
        for try await event in stream {
            events.append(describe(event))
        }
        return (events, nil)
    } catch {
        return (events, error)
    }
}
