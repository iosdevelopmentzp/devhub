import Testing
@testable import DevHubDomain

@Suite struct DevEnvironmentShellTests {
    @Test(arguments: [
        ("/bin/zsh", DevEnvironmentShell.zsh),
        ("/opt/homebrew/bin/bash", .bash),
        ("/opt/homebrew/bin/fish", .other("fish")),
    ])
    func theShellComesFromTheLastPartOfThePath(path: String, shell: DevEnvironmentShell) {
        #expect(DevEnvironmentShell(path: path) == shell)
    }
}
