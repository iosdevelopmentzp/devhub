import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct DiskFolderScannerTests {
    private let home: TemporaryDirectory

    init() throws {
        home = try TemporaryDirectory()
    }

    private var derivedDataRoot: URL {
        home.url.appendingPathComponent("Library/Developer/Xcode/DerivedData")
    }

    private var items: [DiskCleanupItem] {
        DiskFolderScanner.items(home: home.url, derivedDataRoot: derivedDataRoot)
    }

    private func ends(_ paths: [String], with relativePaths: [String]) -> Bool {
        paths.count == relativePaths.count && zip(paths, relativePaths).allSatisfy { $0.hasSuffix(home.path($1)) }
    }

    private func plist(_ body: String) -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict>\(body)</dict></plist>
        """
    }

    @Test func aCacheFolderWithFilesIsOneItemAndAnEmptyOneIsLeftOut() throws {
        _ = try home.write("x", to: "Library/Caches/Homebrew/downloads/a.tar.gz")
        _ = try home.write("x", to: ".npm/_cacache/index-v5/a")
        _ = try home.write("x", to: ".gradle/caches/modules-2/a")
        try FileManager.default.createDirectory(atPath: home.path("Library/Caches/pip"), withIntermediateDirectories: true)

        #expect(items.map(\.kind) == [.homebrewCache, .npmCache, .gradleCache])
        #expect(items.map(\.id) == ["homebrewCache", "npmCache", "gradleCache"])
        #expect(items[1].paths == [home.path(".npm/_cacache")])
    }

    @Test func everyCacheFolderOfTheTableIsFound() throws {
        for folder in DiskFolderScanner.cacheFolders {
            _ = try home.write("x", to: folder.path + "/a")
        }

        #expect(items.map(\.kind) == DiskFolderScanner.cacheFolders.map(\.kind))
    }

    @Test func derivedDataIsSplitByTheProjectThatStillExists() throws {
        let workspace = try home.write("", to: "Developer/example-app/ExampleApp.xcworkspace/contents.xcworkspacedata").deletingLastPathComponent()
        _ = try home.write(plist("<key>WorkspacePath</key><string>\(workspace.path)</string>"), to: "Library/Developer/Xcode/DerivedData/ExampleApp-abc/info.plist")
        _ = try home.write(plist("<key>WorkspacePath</key><string>/gone/Old.xcodeproj</string>"), to: "Library/Developer/Xcode/DerivedData/Old-def/info.plist")

        #expect(items.map(\.kind) == [.staleDerivedData, .derivedData])
        #expect(ends(items[0].paths, with: ["Library/Developer/Xcode/DerivedData/Old-def"]))
        #expect(items[1].name == "ExampleApp.xcworkspace")
        #expect(ends(items[1].paths, with: ["Library/Developer/Xcode/DerivedData/ExampleApp-abc"]))
    }

    @Test func theSharedCachesOfDerivedDataAreOneItem() throws {
        _ = try home.write("x", to: "Library/Developer/Xcode/DerivedData/ModuleCache.noindex/a.pcm")
        _ = try home.write("x", to: "Library/Developer/Xcode/DerivedData/SourcePackages.noindex/b")
        try FileManager.default.createDirectory(atPath: home.path("Library/Developer/Xcode/DerivedData/SymbolCache.noindex"), withIntermediateDirectories: true)

        let item = try #require(items.first)

        #expect(items.count == 1)
        #expect(item.kind == .sharedBuildCaches)
        #expect(item.count == 2)
        #expect(ends(item.paths, with: ["Library/Developer/Xcode/DerivedData/ModuleCache.noindex", "Library/Developer/Xcode/DerivedData/SourcePackages.noindex"]))
    }

    @Test func deviceSupportIsOneItemPerVersion() throws {
        _ = try home.write("x", to: "Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 26.4 (23E244)/Symbols/a")
        _ = try home.write("x", to: "Library/Developer/Xcode/watchOS DeviceSupport/Watch7,1 26.0 (23R100)/Symbols/a")

        #expect(items.map(\.kind) == [.deviceSupport, .deviceSupport])
        #expect(items.map(\.name) == ["iPhone17,1 26.4 (23E244)", "Watch7,1 26.0 (23R100)"])
        #expect(items.map(\.detail) == ["iOS", "watchOS"])
        #expect(items[0].id == "deviceSupport:" + items[0].paths[0])
        #expect(ends(items[0].paths, with: ["Library/Developer/Xcode/iOS DeviceSupport/iPhone17,1 26.4 (23E244)"]))
        #expect(items[0].lastUsed != nil)
    }

    @Test func everyArchiveIsOneItemWithItsVersionAndDate() throws {
        let info = plist("""
        <key>CreationDate</key><date>2026-10-01T10:30:00Z</date>
        <key>ApplicationProperties</key><dict>
        <key>CFBundleShortVersionString</key><string>2.0</string><key>CFBundleVersion</key><string>34</string>
        </dict>
        """)
        _ = try home.write(info, to: "Library/Developer/Xcode/Archives/2026-10-01/ExampleApp 01.10.2026, 12.30.xcarchive/Info.plist")
        _ = try home.write("x", to: "Library/Developer/Xcode/Archives/2026-10-02/ExampleApp 02.10.2026, 09.00.xcarchive/dSYMs/a")
        _ = try home.write("x", to: "Library/Developer/Xcode/Archives/2026-10-02/notes.txt")

        #expect(items.map(\.kind) == [.archives, .archives])
        #expect(items[0].name == "ExampleApp 01.10.2026, 12.30")
        #expect(items[0].detail == "2.0 (34)")
        #expect(items[0].lastUsed == ISO8601DateFormatter().date(from: "2026-10-01T10:30:00Z"))
        #expect(ends(items[0].paths, with: ["Library/Developer/Xcode/Archives/2026-10-01/ExampleApp 01.10.2026, 12.30.xcarchive"]))
        #expect(items[1].detail == nil)
        #expect(items[1].lastUsed != nil)
    }

    @Test func theSimulatorLogsAreOneItemWithEveryFolder() throws {
        _ = try home.write("x", to: "Library/Logs/CoreSimulator/A1B2/system.log")
        _ = try home.write("x", to: "Library/Logs/CoreSimulator/C3D4/system.log")

        #expect(items.map(\.kind) == [.simulatorLogs])
        #expect(items[0].count == 2)
        #expect(ends(items[0].paths, with: ["Library/Logs/CoreSimulator/A1B2", "Library/Logs/CoreSimulator/C3D4"]))
    }

    @Test func aSimulatorSetCountsItsDevicesAndAnEmptySetIsLeftOut() throws {
        _ = try home.write("x", to: "Library/Developer/Xcode/UserData/Previews/Simulator Devices/A1B2/device.plist")
        _ = try home.write("x", to: "Library/Developer/Xcode/UserData/Previews/Simulator Devices/C3D4/device.plist")
        _ = try home.write("x", to: "Library/Developer/Xcode/UserData/Previews/Simulator Devices/device_set.plist")
        _ = try home.write("x", to: "Library/Developer/XCTestDevices/device_set.plist")

        #expect(items.map(\.kind) == [.previewSimulators])
        #expect(items[0].count == 2)
        #expect(items[0].paths == [home.path("Library/Developer/Xcode/UserData/Previews/Simulator Devices")])
    }

    @Test func anEmptyHomeGivesNothing() {
        #expect(items.isEmpty)
    }
}
