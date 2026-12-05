import Foundation

package enum DevEnvironmentToolPolicy {
    package static let versionTimeout: Duration = .seconds(5)
    package static let loginShellTimeout: Duration = .seconds(10)
    package static let parallelRuns = 4

    package static let developerToolStarters: Set<String> = ["/usr/bin/git", "/usr/bin/swift", "/usr/bin/python3", "/usr/bin/xcodebuild", "/usr/bin/xcrun"]

    package static let tools: [DevEnvironmentToolSpec] = [
        doctor("xcodebuild", .apple),
        DevEnvironmentToolSpec(group: .apple, tool: DoctorTool(name: "swift", versionArguments: ["--version"], purpose: "Swift compiler", installCommand: "Install Xcode from the App Store")),
        doctor("git", .apple),
        DevEnvironmentToolSpec(group: .languages, tool: DoctorTool(name: "ruby", versionArguments: ["--version"], purpose: "Ruby, for CocoaPods and fastlane", installCommand: "brew install ruby")),
        DevEnvironmentToolSpec(group: .languages, tool: DoctorTool(name: "node", versionArguments: ["--version"], purpose: "Node.js, for npm tools", installCommand: "brew install node")),
        doctor("python3", .languages),
        DevEnvironmentToolSpec(group: .packageTools, tool: DoctorTool(name: "pod", versionArguments: ["--version"], purpose: "CocoaPods", installCommand: "brew install cocoapods")),
        DevEnvironmentToolSpec(group: .packageTools, tool: DoctorTool(name: "bundle", versionArguments: ["--version"], purpose: "Bundler, for Ruby gems of a project", installCommand: "gem install bundler")),
        doctor("gh", .codeHostsAndAI),
        doctor("glab", .codeHostsAndAI),
        doctor("claude", .codeHostsAndAI),
        doctor("copilot", .codeHostsAndAI),
        DevEnvironmentToolSpec(group: .other, tool: DoctorTool(name: "brew", versionArguments: ["--version"], purpose: "Homebrew", installCommand: "See brew.sh")),
        doctor("ffmpeg", .other),
        doctor("jira", .other),
        doctor("circleci", .other),
    ]

    package static func mayRun(_ path: String, developerDirectory: DevEnvironmentDeveloperDirectory) -> Bool {
        guard developerDirectory == .missing else { return true }
        return developerToolStarters.contains(path) == false
    }

    private static func doctor(_ name: String, _ group: DevEnvironmentToolGroup) -> DevEnvironmentToolSpec {
        guard let tool = DoctorPolicy.tools.first(where: { $0.name == name }) else {
            preconditionFailure("No Doctor tool named \(name)")
        }
        return DevEnvironmentToolSpec(group: group, tool: tool)
    }
}
