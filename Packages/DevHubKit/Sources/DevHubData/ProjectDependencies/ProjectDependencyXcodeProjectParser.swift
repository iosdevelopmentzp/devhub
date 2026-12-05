import Foundation
import DevHubDomain

enum ProjectDependencyXcodeProjectParser {
    static func parse(_ data: Data, path: String) -> ProjectDependencyRequirementFile? {
        guard let plist = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any],
              let objects = plist["objects"] as? [String: Any] else { return nil }
        let requirements = objects.values.compactMap { value -> ProjectDependencyRequirement? in
            guard let object = value as? [String: Any] else { return nil }
            switch object["isa"] as? String {
            case "XCRemoteSwiftPackageReference":
                guard let url = object["repositoryURL"] as? String else { return nil }
                return ProjectDependencyRequirement(location: url, kind: .remote, rule: rule(object["requirement"] as? [String: Any] ?? [:]))
            case "XCLocalSwiftPackageReference":
                guard let relativePath = object["relativePath"] as? String else { return nil }
                return ProjectDependencyRequirement(location: relativePath, kind: .local, rule: .path(relativePath))
            default:
                return nil
            }
        }
        let sorted = requirements.sorted { $0.location.localizedStandardCompare($1.location) == .orderedAscending }
        return ProjectDependencyRequirementFile(path: path, origin: .xcodeProject, requirements: sorted, isUnderstood: true)
    }

    private static func rule(_ requirement: [String: Any]) -> ProjectDependencyRule {
        let value = { (key: String) in requirement[key] as? String }
        switch value("kind") {
        case "upToNextMajorVersion": return value("minimumVersion").map { .upToNextMajor($0) } ?? .any
        case "upToNextMinorVersion": return value("minimumVersion").map { .upToNextMinor($0) } ?? .any
        case "exactVersion": return value("version").map { .exact($0) } ?? .any
        case "versionRange":
            guard let lower = value("minimumVersion"), let upper = value("maximumVersion") else { return .any }
            return .range(lower, upper)
        case "branch": return value("branch").map { .branch($0) } ?? .any
        case "revision": return value("revision").map { .revision($0) } ?? .any
        default: return .any
        }
    }
}
