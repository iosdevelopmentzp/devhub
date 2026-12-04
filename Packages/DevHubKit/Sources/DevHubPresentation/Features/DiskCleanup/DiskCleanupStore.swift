import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class DiskCleanupStore {
    private(set) var items: [DiskCleanupItem] = []
    private(set) var sizes: [DiskCleanupItem.ID: Int64] = [:]
    private(set) var measuringIDs: Set<DiskCleanupItem.ID> = []
    private(set) var busyIDs: Set<DiskCleanupItem.ID> = []
    private(set) var selection: Set<DiskCleanupItem.ID> = []
    private(set) var status = DiskCleanupStatus(volume: nil, isXcodeRunning: false)
    private(set) var progress: DiskCleanupProgress?
    private(set) var lastResult: DiskCleanupResult?
    private(set) var isScanning = false
    private(set) var hasScanned = false
    private(set) var failure: String?

    @ObservationIgnored private let repository: any DiskCleanupRepository
    @ObservationIgnored private let operations: OperationLog
    @ObservationIgnored private let activity: ActivityLog

    static let measureBatch = 4

    init(repository: any DiskCleanupRepository, operations: OperationLog, activity: ActivityLog) {
        self.repository = repository
        self.operations = operations
        self.activity = activity
    }

    var isCleaning: Bool {
        progress != nil
    }

    // MARK: - Scan

    func open() async {
        guard hasScanned else {
            await scan()
            return
        }
        await refreshStatus()
    }

    func scan() async {
        guard isScanning == false, isCleaning == false else { return }
        isScanning = true
        failure = nil
        status = await repository.status()
        do {
            let loaded = try await repository.items()
            let ids = Set(loaded.map(\.id))
            selection = hasScanned ? selection.intersection(ids) : DiskCleanupPolicy.selection(for: .recommended, in: loaded)
            items = loaded
            sizes = [:]
            hasScanned = true
            await measure()
        } catch {
            failure = error.localizedDescription
            activity.log("Cannot read the disk usage", detail: error.localizedDescription, outcome: .failure)
        }
        isScanning = false
    }

    func refreshStatus() async {
        status = await repository.status()
    }

    // MARK: - Selection

    func toggle(_ id: DiskCleanupItem.ID) {
        setSelected([id], selection.contains(id) == false)
    }

    func setSelected(_ ids: [DiskCleanupItem.ID], _ isSelected: Bool) {
        guard isSelected else {
            selection.subtract(ids)
            return
        }
        let allowed = items.filter { ids.contains($0.id) && DiskCleanupPolicy.canClean($0) }
        selection.formUnion(allowed.map(\.id))
    }

    func select(_ preset: DiskCleanupPreset) {
        selection = DiskCleanupPolicy.selection(for: preset, in: items)
    }

    func dismissResult() {
        lastResult = nil
    }

    // MARK: - Clean

    func clean(_ id: DiskCleanupItem.ID) {
        guard let item = items.first(where: { $0.id == id }), busyIDs.contains(id) == false, DiskCleanupPolicy.canClean(item) else { return }
        let title = DiskCleanupText.operationTitle(for: item)
        busyIDs.insert(id)
        Task { [weak self] in
            guard let self else { return }
            do {
                try await operations.perform(title, at: .disk, retry: { [weak self] in
                    guard let self else { return }
                    clean(id)
                }) { [repository] in
                    try await repository.clean(item)
                }
                activity.log(title, detail: DiskCleanupText.command(for: item), outcome: .success)
                lastResult = DiskCleanupResult(freed: size(of: item), cleanedCount: 1, failedCount: 0)
                forget(id)
            } catch {
                activity.log("\(title) failed", detail: error.localizedDescription, outcome: .failure)
            }
            busyIDs.remove(id)
            await refreshStatus()
        }
    }

    func cleanSelected() {
        let targets = items.filter { selection.contains($0.id) && busyIDs.contains($0.id) == false && DiskCleanupPolicy.canClean($0) }
        guard targets.isEmpty == false, isCleaning == false else { return }
        let title = DiskCleanupText.bulkTitle(count: targets.count)
        progress = DiskCleanupProgress(done: 0, total: targets.count, title: DiskCleanupText.title(for: targets[0]))
        busyIDs.formUnion(targets.map(\.id))
        Task { [weak self] in
            guard let self else { return }
            let operation = operations.start(title, at: .disk, retry: { [weak self] in
                guard let self else { return }
                cleanSelected()
            }, stop: nil)
            let failures = await OperationScope.$current.withValue(operation) {
                await delete(targets)
            }
            finish(operation, title: title, total: targets.count, failures: failures)
            progress = nil
            await refreshStatus()
        }
    }

    private func delete(_ targets: [DiskCleanupItem]) async -> [String] {
        var failures: [String] = []
        var freed: Int64 = 0
        for (index, item) in targets.enumerated() {
            progress = DiskCleanupProgress(done: index, total: targets.count, title: DiskCleanupText.title(for: item))
            do {
                try await repository.clean(item)
                freed += size(of: item)
                forget(item.id)
            } catch {
                failures.append("\(DiskCleanupText.title(for: item)): \(error.localizedDescription)")
            }
            busyIDs.remove(item.id)
        }
        lastResult = DiskCleanupResult(freed: freed, cleanedCount: targets.count - failures.count, failedCount: failures.count)
        return failures
    }

    private func finish(_ operation: OperationRecord.ID, title: String, total: Int, failures: [String]) {
        guard failures.isEmpty == false else {
            operations.succeed(operation)
            activity.log(title, detail: lastResult.map(DiskCleanupText.result) ?? "", outcome: .success)
            return
        }
        let message = failures.joined(separator: "\n")
        operations.fail(operation, message: message)
        activity.log("\(title) failed for \(failures.count) of \(total)", detail: message, outcome: .failure)
    }

    private func size(of item: DiskCleanupItem) -> Int64 {
        sizes[item.id] ?? item.size ?? 0
    }

    private func forget(_ id: DiskCleanupItem.ID) {
        items.removeAll { $0.id == id }
        sizes[id] = nil
        selection.remove(id)
    }

    private func measure() async {
        let pending = items.filter { $0.size == nil }
        measuringIDs = Set(pending.map(\.id))
        let repository = repository
        for start in stride(from: 0, to: pending.count, by: Self.measureBatch) {
            let batch = pending[start ..< min(start + Self.measureBatch, pending.count)]
            await withTaskGroup(of: (DiskCleanupItem.ID, Int64?).self) { group in
                for item in batch {
                    group.addTask {
                        (item.id, await repository.size(of: item))
                    }
                }
                for await (id, size) in group {
                    if let size {
                        sizes[id] = size
                    }
                    measuringIDs.remove(id)
                }
            }
        }
    }
}
