import Foundation

package enum HomebrewCommandPolicy {
    package static let prefix = ["--prefix"]
    package static let version = ["--version"]
    package static let formulae = ["list", "--formula", "--versions"]
    package static let casks = ["list", "--cask", "--versions"]
    package static let leaves = ["leaves", "--installed-on-request"]
    package static let info = ["info", "--json=v2", "--installed"]
    package static let outdated = ["outdated", "--json=v2"]

    package static let reads = [prefix, version, formulae, casks, leaves, info]
    package static let commands = reads + [outdated]

    package static let environment: [String: String] = [
        "HOMEBREW_NO_ANALYTICS": "1",
        "HOMEBREW_NO_AUTO_UPDATE": "1",
        "HOMEBREW_NO_ENV_HINTS": "1",
    ]

    package static let forbiddenWords: Set<String> = ["install", "reinstall", "upgrade", "update", "uninstall", "remove", "rm", "cleanup", "autoremove", "tap", "untap", "services", "doctor", "link", "unlink", "pin", "unpin"]

    package static func isAllowed(_ arguments: [String]) -> Bool {
        commands.contains(arguments)
    }

    package static func upgradeCommand(for package: DevEnvironmentOutdatedPackage) -> String {
        package.isCask ? "brew upgrade --cask \(package.name)" : "brew upgrade \(package.name)"
    }
}
