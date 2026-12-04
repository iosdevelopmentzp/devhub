import Foundation
import DevHubDomain

enum SimctlDeviceDataParser {
    private struct Device: Decodable {
        let udid: String
        let name: String?
        let state: String?
        let dataPath: String?
        let dataPathSize: Int64?
        let isAvailable: Bool?
        let lastBootedAt: String?
    }

    private struct DeviceList: Decodable {
        let devices: [String: [Device]]
    }

    static func items(from data: Data, minimumSize: Int64) throws -> [DiskCleanupItem] {
        let list: DeviceList
        do {
            list = try JSONDecoder().decode(DeviceList.self, from: data)
        } catch {
            throw DiskCleanupError.command("simctl list devices returned an answer DevHub cannot read.")
        }
        let items = list.devices.flatMap { runtime, devices in
            devices.compactMap { item(for: $0, runtime: runtime, minimumSize: minimumSize) }
        }
        return items.sorted { lhs, rhs in
            if lhs.size != rhs.size { return (lhs.size ?? 0) > (rhs.size ?? 0) }
            return lhs.id < rhs.id
        }
    }

    static func runtimeName(_ identifier: String) -> String {
        let parts = (identifier.split(separator: ".").last.map(String.init) ?? identifier).split(separator: "-").map(String.init)
        guard let platform = parts.first else { return identifier }
        guard parts.count > 1 else { return platform }
        return platform + " " + parts.dropFirst().joined(separator: ".")
    }

    private static func item(for device: Device, runtime: String, minimumSize: Int64) -> DiskCleanupItem? {
        guard device.isAvailable ?? false, let size = device.dataPathSize, size >= minimumSize else { return nil }
        return DiskCleanupItem(
            id: "simulatorData:" + device.udid,
            kind: .simulatorData,
            name: device.name,
            detail: runtimeName(runtime),
            paths: device.dataPath.map { [$0] } ?? [],
            size: size,
            lastUsed: device.lastBootedAt.flatMap(ISO8601.date(from:)),
            deviceID: device.udid,
            isInUse: device.state != "Shutdown"
        )
    }
}
