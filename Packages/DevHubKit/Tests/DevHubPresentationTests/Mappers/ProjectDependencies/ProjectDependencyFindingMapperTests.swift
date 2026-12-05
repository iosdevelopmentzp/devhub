import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ProjectDependencyFindingMapperTests {
    private let checkout = "/p/app"

    private func model(_ finding: ProjectDependencyFinding) -> ProjectDependencyFindingModel {
        ProjectDependencyFindingMapper.model(finding, id: "0", checkout: checkout)
    }

    @Test func thePodsOutOfSyncNameTheBuildErrorAndTheCommand() {
        let model = model(.podsOutOfSync(lockFile: "/p/app/Podfile.lock"))

        #expect(model.title == "The installed pods do not match Podfile.lock")
        #expect(model.reason.contains("The sandbox is not in sync with the Podfile.lock"))
        #expect(model.command == "pod install")
        #expect(model.tint == .orange)
        #expect(model.dependencyID == nil)
    }

    @Test func aMissingResolvedFileNamesTheProjectFile() {
        let model = model(.noResolvedFile(requiredBy: "/p/app/App.xcodeproj/project.pbxproj"))

        #expect(model.reason.hasPrefix("App.xcodeproj/project.pbxproj asks for Swift packages"))
        #expect(model.command == "xcodebuild -resolvePackageDependencies")
    }

    @Test func aVersionConflictOffersAnUpdate() {
        let model = model(.podVersionMismatch(id: "cocoaPods:samplecore", name: "SampleCore", version: "7.10.0", neededBy: "SamplePod", rule: "~> 7.11"))

        #expect(model.title == "SampleCore 7.10.0 does not fit SamplePod")
        #expect(model.reason == "SamplePod needs SampleCore ~> 7.11, but Podfile.lock has 7.10.0.")
        #expect(model.command == "pod update SampleCore")
        #expect(model.dependencyID == "cocoaPods:samplecore")
    }

    @Test func aBranchIsInformation() {
        let model = model(.followsBranch(id: "swiftPackages:a", name: "a", branch: "main"))

        #expect(model.title == "a follows the branch main")
        #expect(model.reason == "The code can change with each resolve.")
        #expect(model.tint == .blue)
    }

    @Test func everyFindingHasATitleAndPackageFindingsHaveATag() {
        let findings: [ProjectDependencyFinding] = [
            .podsOutOfSync(lockFile: "l"),
            .podsNotInstalled(lockFile: "l"),
            .noResolvedFile(requiredBy: "f"),
            .missingLocalPath(id: "x", name: "a", path: "../a"),
            .podVersionMismatch(id: "x", name: "a", version: "1", neededBy: "b", rule: "~> 2"),
            .twoVersions(id: "x", name: "a", versions: ["1", "2"], files: ["f", "g"]),
            .twoAddresses(id: "x", name: "a", addresses: ["u", "v"]),
            .inBothManagers(name: "a", packageID: "x", podID: "y"),
            .followsBranch(id: "x", name: "a", branch: "main"),
            .bareRevision(id: "x", name: "a", revision: "abcdef123"),
        ]

        #expect(findings.allSatisfy { model($0).title.isEmpty == false })
        #expect(findings.map { ProjectDependencyFindingMapper.tag(for: $0, dependencyID: "x")?.text } == [nil, nil, nil, "missing", "version conflict", "2 versions", "2 addresses", "also a pod", "branch", "revision"])
        #expect(ProjectDependencyFindingMapper.tag(for: .inBothManagers(name: "a", packageID: "x", podID: "y"), dependencyID: "y")?.text == "also a package")
        #expect(ProjectDependencyFindingMapper.models(findings, checkout: checkout).map(\.id) == (0..<10).map { "\($0)" })
    }

    @Test func thePreviewIsAWarning() {
        #expect(ProjectDependencyFindingModel.preview.tint == .orange)
    }
}
