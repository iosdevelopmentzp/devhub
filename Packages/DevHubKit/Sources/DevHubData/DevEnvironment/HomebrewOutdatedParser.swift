import Foundation
import DevHubDomain

enum HomebrewOutdatedParser {
    private struct Outdated: Decodable {
        let formulae: [Item]?
        let casks: [Item]?
    }

    private struct Item: Decodable {
        let name: String
        let installedVersions: [String]?
        let currentVersion: String?

        enum CodingKeys: String, CodingKey {
            case name
            case installedVersions = "installed_versions"
            case currentVersion = "current_version"
        }
    }

    static func packages(_ json: String) throws -> [DevEnvironmentOutdatedPackage] {
        let outdated: Outdated
        do {
            outdated = try JSONDecoder().decode(Outdated.self, from: Data(json.utf8))
        } catch {
            throw DevEnvironmentError.command("Cannot read the list of newer versions from brew.")
        }
        return (outdated.formulae ?? []).map { package($0, isCask: false) } + (outdated.casks ?? []).map { package($0, isCask: true) }
    }

    private static func package(_ item: Item, isCask: Bool) -> DevEnvironmentOutdatedPackage {
        DevEnvironmentOutdatedPackage(
            name: item.name,
            installed: item.installedVersions?.last ?? "",
            latest: item.currentVersion ?? "",
            isCask: isCask
        )
    }
}
