import Testing
@testable import DevHubDomain

@Suite struct DevEnvironmentToolPolicyTests {
    @Test func theToolsComeInTheirGroups() {
        #expect(DevEnvironmentToolPolicy.tools.map(\.name) == ["xcodebuild", "swift", "git", "ruby", "node", "python3", "pod", "bundle", "gh", "glab", "claude", "copilot", "brew", "ffmpeg", "jira", "circleci"])
        #expect(DevEnvironmentToolPolicy.tools.filter { $0.group == .packageTools }.map(\.name) == ["pod", "bundle"])
    }

    @Test func aToolOfDoctorIsReadTheSameWay() {
        for doctor in DoctorPolicy.tools {
            guard let spec = DevEnvironmentToolPolicy.tools.first(where: { $0.name == doctor.name }) else { continue }
            #expect(spec.tool == doctor)
        }
    }

    @Test func theNewToolsRunOnlyWithAVersionArgument() {
        let new = DevEnvironmentToolPolicy.tools.filter { ["swift", "ruby", "node", "pod", "bundle", "brew"].contains($0.name) }

        #expect(new.count == 6)
        #expect(new.allSatisfy { $0.tool.versionArguments == ["--version"] })
    }

    @Test(arguments: [
        ("/usr/bin/git", DevEnvironmentDeveloperDirectory.missing, false),
        ("/usr/bin/swift", .missing, false),
        ("/usr/bin/python3", .missing, false),
        ("/opt/homebrew/bin/git", .missing, true),
        ("/usr/bin/ruby", .missing, true),
        ("/usr/bin/git", .commandLineTools("/Library/Developer/CommandLineTools"), true),
        ("/usr/bin/git", .xcode("/Applications/Xcode.app/Contents/Developer"), true),
    ])
    func aStarterOfTheDeveloperToolsRunsOnlyWhenTheyAreThere(path: String, directory: DevEnvironmentDeveloperDirectory, mayRun: Bool) {
        #expect(DevEnvironmentToolPolicy.mayRun(path, developerDirectory: directory) == mayRun)
    }
}
