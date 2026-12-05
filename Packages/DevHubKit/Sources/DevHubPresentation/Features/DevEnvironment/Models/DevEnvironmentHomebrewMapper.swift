import Foundation
import DevHubDomain
import DevHubUI

enum DevEnvironmentHomebrewMapper {

    static func model(_ homebrew: DevEnvironmentHomebrew, outdated: [DevEnvironmentOutdatedPackage]?) -> DevEnvironmentHomebrewModel {
        let summary = ["Homebrew", homebrew.version].compactMap(\.self).joined(separator: " ") + " in " + homebrew.prefix
        let total = homebrew.onRequest.count + homebrew.dependencies.count + homebrew.casks.count
        return DevEnvironmentHomebrewModel(
            summary: summary,
            outdated: outdated.map { $0.map(outdatedRow) },
            outdatedText: outdated.map(outdatedText),
            onRequest: homebrew.onRequest.map(row),
            dependencies: homebrew.dependencies.map(row),
            casks: homebrew.casks.map(row),
            count: "\(total)"
        )
    }

    static func row(_ package: DevEnvironmentPackage) -> DevEnvironmentPackageRowModel {
        DevEnvironmentPackageRowModel(
            id: package.name,
            name: package.name,
            version: package.version,
            summary: package.summary,
            upgradeCommand: nil,
            searchText: [package.name, package.summary].compactMap(\.self).joined(separator: " ")
        )
    }

    static func outdatedRow(_ package: DevEnvironmentOutdatedPackage) -> DevEnvironmentPackageRowModel {
        DevEnvironmentPackageRowModel(
            id: "outdated:" + package.name,
            name: package.name,
            version: "\(package.installed) → \(package.latest)",
            summary: package.isCask ? "App (cask)" : nil,
            upgradeCommand: HomebrewCommandPolicy.upgradeCommand(for: package),
            searchText: package.name
        )
    }

    private static func outdatedText(_ packages: [DevEnvironmentOutdatedPackage]) -> String {
        switch packages.count {
        case 0: "Every package is up to date."
        case 1: "1 package has a newer version. Copy the command and run it in the terminal to update it."
        default: "\(packages.count) packages have a newer version. Copy a command and run it in the terminal to update."
        }
    }
}
