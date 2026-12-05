import Testing
@testable import DevHubDomain

@Suite struct DevEnvironmentDeveloperDirectoryTests {
    @Test(arguments: [
        ("/Applications/Xcode.app/Contents/Developer\n", DevEnvironmentDeveloperDirectory.xcode("/Applications/Xcode.app/Contents/Developer")),
        ("/Library/Developer/CommandLineTools", .commandLineTools("/Library/Developer/CommandLineTools")),
        ("", .missing),
    ])
    func thePathOfXcodeSelectNamesTheKind(path: String, directory: DevEnvironmentDeveloperDirectory) {
        #expect(DevEnvironmentDeveloperDirectory(path: path) == directory)
    }

    @Test func noPathMeansMissing() {
        #expect(DevEnvironmentDeveloperDirectory(path: nil) == .missing)
        #expect(DevEnvironmentDeveloperDirectory.missing.path == nil)
    }
}
