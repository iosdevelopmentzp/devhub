import DevHubDomain
import Testing
@testable import DevHubData

@Suite struct ShellCommandLineRunnerTests {
    @Test func runsTheCommandAsOneZshArgument() {
        let request = CommandLineRequest(command: "git log --oneline | head -3", folder: "/repo", environment: [:])

        #expect(ShellCommandLineRunner.arguments(request) == ["-c", "git log --oneline | head -3"])
    }
}
