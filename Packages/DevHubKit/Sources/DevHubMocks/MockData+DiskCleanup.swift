import Foundation
import DevHubDomain

extension MockData {
    package static let diskCleanupStatus = DiskCleanupStatus(
        volume: DiskVolume(name: "Macintosh HD", total: 994_662_584_320, available: 212_400_000_000),
        isXcodeRunning: true
    )

    package static let diskCleanupItems: [DiskCleanupItem] = [
        DiskCleanupItem(id: "staleDerivedData", kind: .staleDerivedData, paths: ["/Users/alex/Library/Developer/Xcode/DerivedData/OldApp-abc"], count: 4),
        DiskCleanupItem(
            id: "derivedData:/Users/alex/Library/Developer/Xcode/DerivedData/ExampleApp-def",
            kind: .derivedData,
            name: "ExampleApp.xcworkspace",
            detail: "/Users/alex/Developer/example-app/ExampleApp.xcworkspace",
            paths: ["/Users/alex/Library/Developer/Xcode/DerivedData/ExampleApp-def"]
        ),
        DiskCleanupItem(
            id: "derivedData:/Users/alex/Library/Developer/Xcode/DerivedData/ExampleWidget-ghi",
            kind: .derivedData,
            name: "ExampleWidget.xcodeproj",
            detail: "/Users/alex/Developer/example-widget/ExampleWidget.xcodeproj",
            paths: ["/Users/alex/Library/Developer/Xcode/DerivedData/ExampleWidget-ghi"]
        ),
        DiskCleanupItem(
            id: "sharedBuildCaches",
            kind: .sharedBuildCaches,
            paths: ["/Users/alex/Library/Developer/Xcode/DerivedData/ModuleCache.noindex", "/Users/alex/Library/Developer/Xcode/DerivedData/SourcePackages.noindex"],
            count: 2
        ),
        DiskCleanupItem(id: "documentationCache", kind: .documentationCache, paths: ["/Users/alex/Library/Developer/Xcode/DocumentationCache"]),
        DiskCleanupItem(
            id: "deviceSupport:/Users/alex/Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 26.4 (23E244)",
            kind: .deviceSupport,
            name: "iPhone17,1 26.4 (23E244)",
            detail: "iOS",
            paths: ["/Users/alex/Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 26.4 (23E244)"],
            lastUsed: Date(timeIntervalSince1970: 1_776_000_000)
        ),
        DiskCleanupItem(
            id: "deviceSupport:/Users/alex/Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 18.6 (22G86)",
            kind: .deviceSupport,
            name: "iPhone17,1 18.6 (22G86)",
            detail: "iOS",
            paths: ["/Users/alex/Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 18.6 (22G86)"],
            lastUsed: Date(timeIntervalSince1970: 1_761_000_000)
        ),
        DiskCleanupItem(
            id: "archive:/Users/alex/Library/Developer/Xcode/Archives/2026-10-01/ExampleApp 01.10.2026, 12.30.xcarchive",
            kind: .archives,
            name: "ExampleApp 01.10.2026, 12.30",
            detail: "2.0 (34)",
            paths: ["/Users/alex/Library/Developer/Xcode/Archives/2026-10-01/ExampleApp 01.10.2026, 12.30.xcarchive"],
            lastUsed: Date(timeIntervalSince1970: 1_790_850_600)
        ),
        DiskCleanupItem(id: "unavailableSimulators", kind: .unavailableSimulators, count: 2, size: 3_200_000_000),
        DiskCleanupItem(
            id: "previewSimulators",
            kind: .previewSimulators,
            paths: ["/Users/alex/Library/Developer/Xcode/UserData/Previews/Simulator Devices"],
            count: 5
        ),
        DiskCleanupItem(id: "simulatorLogs", kind: .simulatorLogs, paths: ["/Users/alex/Library/Logs/CoreSimulator/A1B2"], count: 40),
        DiskCleanupItem(
            id: "simulatorData:A1B2",
            kind: .simulatorData,
            name: "iPhone 17 Pro",
            detail: "iOS 26.4",
            paths: ["/Users/alex/Library/Developer/CoreSimulator/Devices/A1B2/data"],
            size: 6_796_025_856,
            lastUsed: Date(timeIntervalSince1970: 1_776_000_000),
            deviceID: "A1B2",
            isInUse: true
        ),
        DiskCleanupItem(
            id: "simulatorData:C3D4",
            kind: .simulatorData,
            name: "iPhone 16",
            detail: "iOS 18.6",
            paths: ["/Users/alex/Library/Developer/CoreSimulator/Devices/C3D4/data"],
            size: 4_061_921_280,
            lastUsed: Date(timeIntervalSince1970: 1_761_000_000),
            deviceID: "C3D4"
        ),
        DiskCleanupItem(
            id: "runtime:4B1E1916",
            kind: .simulatorRuntime,
            name: "iOS 26.4",
            detail: "23E244",
            size: 8_485_747_282,
            lastUsed: Date(timeIntervalSince1970: 1_776_000_000),
            runtimeID: "4B1E1916"
        ),
        DiskCleanupItem(
            id: "runtime:6D0773D6",
            kind: .simulatorRuntime,
            name: "iOS 18.6",
            detail: "22G86",
            size: 8_838_255_185,
            lastUsed: Date(timeIntervalSince1970: 1_761_000_000),
            runtimeID: "6D0773D6"
        ),
        DiskCleanupItem(id: "swiftPMCache", kind: .swiftPMCache, paths: ["/Users/alex/Library/Caches/org.swift.swiftpm"]),
        DiskCleanupItem(id: "homebrewCache", kind: .homebrewCache, paths: ["/Users/alex/Library/Caches/Homebrew"]),
        DiskCleanupItem(id: "npmCache", kind: .npmCache, paths: ["/Users/alex/.npm/_cacache"]),
    ]

    package static let diskCleanupSizes: [DiskCleanupItem.ID: Int64] = [
        "staleDerivedData": 12_400_000_000,
        "derivedData:/Users/alex/Library/Developer/Xcode/DerivedData/ExampleApp-def": 9_100_000_000,
        "derivedData:/Users/alex/Library/Developer/Xcode/DerivedData/ExampleWidget-ghi": 1_300_000_000,
        "sharedBuildCaches": 9_300_000_000,
        "documentationCache": 2_000_000_000,
        "deviceSupport:/Users/alex/Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 26.4 (23E244)": 6_400_000_000,
        "deviceSupport:/Users/alex/Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 18.6 (22G86)": 4_800_000_000,
        "archive:/Users/alex/Library/Developer/Xcode/Archives/2026-10-01/ExampleApp 01.10.2026, 12.30.xcarchive": 460_000_000,
        "previewSimulators": 8_900_000_000,
        "simulatorLogs": 1_300_000_000,
        "swiftPMCache": 2_800_000_000,
        "homebrewCache": 125_000_000,
        "npmCache": 448_000_000,
    ]
}
