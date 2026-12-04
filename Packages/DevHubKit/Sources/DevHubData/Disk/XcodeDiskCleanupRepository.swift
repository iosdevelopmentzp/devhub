import Foundation
import DevHubDomain

struct XcodeDiskCleanupRepository: DiskCleanupRepository {
    let shell: ShellRunner
    let simctl: SimctlRunner
    let home: URL
    let derivedDataRoot: URL

    init(shell: ShellRunner, home: URL, derivedDataRoot: URL) {
        self.shell = shell
        simctl = SimctlRunner(shell: shell)
        self.home = home
        self.derivedDataRoot = derivedDataRoot
    }

    func status() async -> DiskCleanupStatus {
        let xcode = try? await shell.run("pgrep", ["-x", "Xcode"], cwd: nil)
        return DiskCleanupStatus(volume: Self.volume(at: home), isXcodeRunning: xcode?.exitCode == 0)
    }

    func items() async throws -> [DiskCleanupItem] {
        let folders = await Task.detached(priority: .utility) { [home, derivedDataRoot] in
            DiskFolderScanner.items(home: home, derivedDataRoot: derivedDataRoot)
        }.value
        let devices = try await simctl.run(["list", "devices", "-j"], failure: DiskCleanupError.command)
        let runtimes = try await simctl.run(["runtime", "list", "-j"], failure: DiskCleanupError.command)
        let deviceList = Data(devices.stdout.utf8)
        let unavailable = try SimctlUnavailableDeviceParser.item(from: deviceList)
        let deviceData = try SimctlDeviceDataParser.items(from: deviceList, minimumSize: DiskCleanupPolicy.minimumSimulatorDataSize)
        return folders + (unavailable.map { [$0] } ?? []) + deviceData + (try SimctlRuntimeListParser.items(from: Data(runtimes.stdout.utf8)))
    }

    func size(of item: DiskCleanupItem) async -> Int64? {
        if let size = item.size { return size }
        guard item.paths.isEmpty == false else { return nil }
        guard let result = try? await shell.run("du", Self.sizeArguments(item.paths), cwd: nil) else { return nil }
        return Self.total(fromDu: result.stdout)
    }

    func clean(_ item: DiskCleanupItem) async throws {
        switch item.kind {
        case .unavailableSimulators:
            try await simctl.run(["delete", "unavailable"], failure: DiskCleanupError.command)
        case .simulatorRuntime:
            guard let runtimeID = item.runtimeID else { return }
            try await simctl.run(["runtime", "delete", runtimeID], failure: DiskCleanupError.command)
        case .simulatorData:
            guard let deviceID = item.deviceID else { return }
            try await simctl.run(["erase", deviceID], failure: DiskCleanupError.command)
        case .previewSimulators:
            try await deleteDeviceSet("previews")
        case .testSimulators:
            try await deleteDeviceSet("testing")
        case .staleDerivedData, .derivedData, .sharedBuildCaches, .documentationCache, .xcodeCache, .deviceSupport, .archives, .simulatorLogs,
             .swiftPMCache, .cocoaPodsCache, .carthageCache, .homebrewCache, .npmCache, .yarnCache, .pipCache, .gradleCache, .goBuildCache:
            try await remove(item.paths)
        }
    }

    static func volume(at url: URL) -> DiskVolume? {
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey, .volumeLocalizedNameKey]
        guard let values = try? url.resourceValues(forKeys: keys), let total = values.volumeTotalCapacity else { return nil }
        let important = values.volumeAvailableCapacityForImportantUsage ?? 0
        let available = important > 0 ? important : Int64(values.volumeAvailableCapacity ?? 0)
        return DiskVolume(name: values.volumeLocalizedName, total: Int64(total), available: available)
    }

    static func sizeArguments(_ paths: [String]) -> [String] {
        ["-sck"] + paths
    }

    static func total(fromDu output: String) -> Int64? {
        let lines = output.split(separator: "\n").filter { $0.hasSuffix("\ttotal") }
        guard let kilobytes = lines.last?.split(separator: "\t").first.flatMap({ Int64($0) }) else { return nil }
        return kilobytes * 1024
    }

    static func removeArguments(_ paths: [String]) -> [String] {
        ["-rf", "--"] + paths
    }

    static func deviceSetArguments(_ set: String, _ action: String) -> [String] {
        ["--set", set, action, "all"]
    }

    private func deleteDeviceSet(_ set: String) async throws {
        try await simctl.run(Self.deviceSetArguments(set, "shutdown"), failure: DiskCleanupError.command)
        try await simctl.run(Self.deviceSetArguments(set, "delete"), failure: DiskCleanupError.command)
    }

    private func remove(_ paths: [String]) async throws {
        let roots = DiskCleanupPolicy.roots(home: home, derivedDataRoot: derivedDataRoot)
            + DiskCleanupPolicy.roots(home: home.resolvingSymlinksInPath(), derivedDataRoot: derivedDataRoot.resolvingSymlinksInPath())
        if let refused = paths.first(where: { DiskCleanupPolicy.isRemovable($0, roots: roots) == false }) {
            throw DiskCleanupError.notAllowed(refused)
        }
        guard paths.isEmpty == false else { return }
        let result = try await shell.run("/bin/rm", Self.removeArguments(paths), cwd: nil)
        guard result.exitCode == 0 else {
            throw DiskCleanupError.command(result.stderr.trimmed.isEmpty ? "rm exited with code \(result.exitCode)." : result.stderr.trimmed)
        }
    }
}
