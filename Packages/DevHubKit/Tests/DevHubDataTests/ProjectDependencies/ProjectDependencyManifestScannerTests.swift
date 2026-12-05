import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ProjectDependencyManifestScannerTests {
    @Test func readsEveryFormOfAPackageCall() {
        let file = ProjectDependencyManifestScanner.scan(ProjectDependencyFixture.manifest, path: "/p/Package.swift")

        #expect(file.isUnderstood)
        #expect(file.origin == .packageManifest)
        #expect(file.requirements == [
            ProjectDependencyRequirement(location: "https://github.com/example/sample-from.git", kind: .remote, rule: .upToNextMajor("1.0.0")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-exact.git", kind: .remote, rule: .exact("2.0.0")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-range.git", kind: .remote, rule: .range("1.2.0", "2.0.0")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-branch.git", kind: .remote, rule: .branch("main")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-revision.git", kind: .remote, rule: .revision("abc1234")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-minor.git", kind: .remote, rule: .upToNextMinor("0.4.0")),
            ProjectDependencyRequirement(location: "../SharedKit", kind: .local, rule: .path("../SharedKit")),
            ProjectDependencyRequirement(location: "example.sample-charts", kind: .registry, rule: .upToNextMajor("2.0.0")),
        ])
    }

    @Test func aListBuiltInCodeIsNotUnderstood() {
        let file = ProjectDependencyManifestScanner.scan(ProjectDependencyFixture.manifestInCode, path: "/p/Package.swift")

        #expect(file.isUnderstood == false)
        #expect(file.requirements.map(\.location).contains("https://github.com/example/sample-from.git"))
    }

    @Test func aCallWithoutAnAddressIsNotUnderstood() {
        let file = ProjectDependencyManifestScanner.scan("let p = Package(name: \"A\", dependencies: [.package(url: base + \"/x\", from: \"1.0.0\")])", path: "/p/Package.swift")

        #expect(file.isUnderstood == false)
        #expect(file.requirements.isEmpty)
    }

    @Test func aManifestWithoutPackagesIsUnderstood() {
        let file = ProjectDependencyManifestScanner.scan("let package = Package(name: \"A\", targets: [.target(name: \"A\", dependencies: [])])", path: "/p/Package.swift")

        #expect(file.isUnderstood)
        #expect(file.requirements.isEmpty)
    }
}
