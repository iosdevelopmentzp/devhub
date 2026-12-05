import Testing
@testable import DevHubDomain

@Suite struct HomebrewCommandPolicyTests {
    @Test func theListIsPinned() {
        #expect(HomebrewCommandPolicy.commands == [
            ["--prefix"],
            ["--version"],
            ["list", "--formula", "--versions"],
            ["list", "--cask", "--versions"],
            ["leaves", "--installed-on-request"],
            ["info", "--json=v2", "--installed"],
            ["outdated", "--json=v2"],
        ])
    }

    @Test func everyCallTurnsOffAnalyticsTheAutoUpdateAndTheHints() {
        #expect(HomebrewCommandPolicy.environment == [
            "HOMEBREW_NO_ANALYTICS": "1",
            "HOMEBREW_NO_AUTO_UPDATE": "1",
            "HOMEBREW_NO_ENV_HINTS": "1",
        ])
    }

    @Test func noCommandChangesTheMac() {
        let words = Set(HomebrewCommandPolicy.commands.flatMap { $0 })

        #expect(words.isDisjoint(with: HomebrewCommandPolicy.forbiddenWords))
        #expect(HomebrewCommandPolicy.forbiddenWords.isSuperset(of: ["install", "upgrade", "update", "uninstall", "cleanup", "tap", "services"]))
    }

    @Test(arguments: [
        (["outdated", "--json=v2"], true),
        (["upgrade", "gh"], false),
        (["update"], false),
        (["install", "ffmpeg"], false),
        (["list"], false),
    ])
    func onlyTheListedArgumentsAreAllowed(arguments: [String], isAllowed: Bool) {
        #expect(HomebrewCommandPolicy.isAllowed(arguments) == isAllowed)
    }

    @Test func theUpgradeCommandNamesACaskAsACask() {
        #expect(HomebrewCommandPolicy.upgradeCommand(for: DevEnvironmentOutdatedPackage(name: "gh", installed: "2.80.0", latest: "2.81.0", isCask: false)) == "brew upgrade gh")
        #expect(HomebrewCommandPolicy.upgradeCommand(for: DevEnvironmentOutdatedPackage(name: "font-jetbrains-mono", installed: "2.3", latest: "2.4", isCask: true)) == "brew upgrade --cask font-jetbrains-mono")
    }
}
