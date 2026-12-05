import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct FileProjectDependencyRepositoryTests {
    private let folder: TemporaryDirectory

    init() throws {
        folder = try TemporaryDirectory()
    }

    private var checkout: String {
        folder.path("app")
    }

    private func repository(derivedData: String? = nil) -> FileProjectDependencyRepository {
        let checkout = URL(fileURLWithPath: checkout).standardizedFileURL.path
        return FileProjectDependencyRepository { path in
            guard let derivedData, URL(fileURLWithPath: path).standardizedFileURL.path == checkout else { return nil }
            return URL(fileURLWithPath: derivedData)
        }
    }

    @Test func aFolderWithoutFilesGivesAnEmptySnapshot() async throws {
        _ = try folder.write("readme", to: "app/README.md")

        let snapshot = await repository().snapshot(checkout: checkout, container: nil)

        #expect(snapshot.isEmpty)
        #expect(snapshot.files.isEmpty)
    }

    @Test func findsTheFilesAtTheTopInTheXcodeContainersAndOneLevelDown() async throws {
        _ = try folder.write(ProjectDependencyFixture.resolvedVersion2, to: "app/Package.resolved")
        _ = try folder.write(ProjectDependencyFixture.projectFile, to: "app/App.xcodeproj/project.pbxproj")
        _ = try folder.write(ProjectDependencyFixture.resolvedVersion1, to: "app/App.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved")
        _ = try folder.write(ProjectDependencyFixture.resolvedVersion1, to: "app/ios/Mobile.xcworkspace/xcshareddata/swiftpm/Package.resolved")
        _ = try folder.write(ProjectDependencyFixture.resolvedVersion1, to: "app/deep/er/App.xcworkspace/xcshareddata/swiftpm/Package.resolved")
        _ = try folder.write(ProjectDependencyFixture.manifest, to: "app/Packages/Package.swift")

        let snapshot = await repository().snapshot(checkout: checkout, container: nil)

        #expect(snapshot.resolvedFiles.map(\.path) == [
            folder.path("app/Package.resolved"),
            folder.path("app/App.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"),
            folder.path("app/ios/Mobile.xcworkspace/xcshareddata/swiftpm/Package.resolved"),
        ])
        #expect(snapshot.requirementFiles.map(\.path) == [folder.path("app/App.xcodeproj/project.pbxproj")])
    }

    @Test func readsThePackageOfAPackageProjectAndTheContainerOfTheConfig() async throws {
        _ = try folder.write(ProjectDependencyFixture.manifest, to: "app/Package.swift")
        _ = try folder.write(ProjectDependencyFixture.projectFile, to: "app/client/apps/App.xcodeproj/project.pbxproj")

        let snapshot = await repository().snapshot(checkout: checkout, container: "client/apps/App.xcodeproj")

        #expect(snapshot.requirementFiles.map(\.origin) == [.packageManifest, .xcodeProject])
    }

    @Test func readsTheCheckoutsOnDiskForTheLinks() async throws {
        _ = try folder.write(ProjectDependencyFixture.resolvedVersion2, to: "app/Package.resolved")
        _ = try folder.write(".package(url: \"https://github.com/example/sample-pinned.git\", from: \"1.0.0\")", to: "derived/SourcePackages/checkouts/sample-logging/Package.swift")
        _ = try folder.write("let package = Package(name: \"P\")", to: "app/.build/checkouts/sample-pinned/Package.swift")

        let snapshot = await repository(derivedData: folder.path("derived")).snapshot(checkout: checkout, container: nil)

        #expect(snapshot.packageManifests == ["sample-logging": ["sample-pinned"], "sample-pinned": []])
        #expect(snapshot.checkoutFolders["sample-logging"] == folder.path("derived/SourcePackages/checkouts/sample-logging"))
    }

    @Test func aLocalPackageIsReadAndAMissingOneIsNamed() async throws {
        _ = try folder.write(ProjectDependencyFixture.projectFile, to: "app/App.xcodeproj/project.pbxproj")
        _ = try folder.write("let package = Package(name: \"SharedKit\")", to: "SharedKit/Package.swift")

        let present = await repository().snapshot(checkout: checkout, container: nil)
        try FileManager.default.removeItem(atPath: folder.path("SharedKit"))
        let missing = await repository().snapshot(checkout: checkout, container: nil)

        #expect(present.packageManifests["sharedkit"] == [])
        #expect(present.missingLocalPaths.isEmpty)
        #expect(missing.missingLocalPaths == ["../SharedKit"])
    }

    @Test func comparesTheInstalledPodsWithTheLockFile() async throws {
        _ = try folder.write(ProjectDependencyFixture.podfileLock, to: "app/Podfile.lock")
        _ = try folder.write(ProjectDependencyFixture.podfile, to: "app/Podfile")
        _ = try folder.write("", to: "SampleLocal/SampleLocal.podspec")

        let notInstalled = await repository().snapshot(checkout: checkout, container: nil)
        _ = try folder.write(ProjectDependencyFixture.podfileLock + "\n", to: "app/Pods/Manifest.lock")
        let inSync = await repository().snapshot(checkout: checkout, container: nil)
        _ = try folder.write(ProjectDependencyFixture.podfileLock.replacingOccurrences(of: "7.10.0", with: "7.9.0"), to: "app/Pods/Manifest.lock")
        let outOfSync = await repository().snapshot(checkout: checkout, container: nil)

        #expect(notInstalled.podManifestState == .notInstalled)
        #expect(inSync.podManifestState == .inSync)
        #expect(outOfSync.podManifestState == .outOfSync)
        #expect(inSync.podLock?.pods.count == 8)
        #expect(inSync.podfileTargets.map(\.name) == ["", "App", "AppTests", "Widgets"])
        #expect(inSync.missingLocalPaths.isEmpty)
        #expect(inSync.files == [folder.path("app/Podfile.lock"), folder.path("app/Pods/Manifest.lock"), folder.path("app/Podfile")])
    }

    @Test func aBrokenFileIsNamed() async throws {
        _ = try folder.write("not json", to: "app/Package.resolved")

        let snapshot = await repository().snapshot(checkout: checkout, container: nil)

        #expect(snapshot.unreadableFiles == [folder.path("app/Package.resolved")])
    }
}
