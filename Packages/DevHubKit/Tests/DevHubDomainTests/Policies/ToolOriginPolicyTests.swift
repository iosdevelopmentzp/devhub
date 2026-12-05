import Testing
@testable import DevHubDomain

@Suite struct ToolOriginPolicyTests {
    @Test(arguments: [
        ("/Applications/Xcode.app/Contents/Developer/usr/bin/git", DevEnvironmentToolOrigin.xcode),
        ("/Applications/Xcode-26.4.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift", .xcode),
        ("/Library/Developer/CommandLineTools/usr/bin/python3", .commandLineTools),
        ("/usr/bin/ruby", .macOS),
        ("/bin/zsh", .macOS),
        ("/opt/homebrew/Cellar/node/24.8.0/bin/node", .homebrew),
        ("/opt/homebrew/bin/gh", .homebrew),
        ("/usr/local/Cellar/glab/1.70.0/bin/glab", .homebrew),
        ("/opt/homebrew/lib/node_modules/@anthropic-ai/claude-code/cli.js", .npmGlobal),
        ("/Users/alex/.npm-global/bin/copilot", .npmGlobal),
        ("/Users/alex/.nvm/versions/node/v22.0.0/bin/node", .versionManager("nvm")),
        ("/Users/alex/.rbenv/versions/3.3.0/bin/ruby", .versionManager("rbenv")),
        ("/Users/alex/.pyenv/shims/python3", .versionManager("pyenv")),
        ("/Users/alex/.local/share/mise/installs/node/22/bin/node", .versionManager("mise")),
        ("/Users/alex/.local/bin/claude", .homeFolder),
        ("/usr/local/bin/tool", .other),
    ])
    func theOriginComesFromThePath(path: String, origin: DevEnvironmentToolOrigin) {
        #expect(ToolOriginPolicy.origin(of: path, home: "/Users/alex") == origin)
    }

    @Test func aFolderThatOnlyStartsLikeTheHomeIsNotTheHome() {
        #expect(ToolOriginPolicy.origin(of: "/Users/alexander/bin/tool", home: "/Users/alex") == .other)
    }
}
