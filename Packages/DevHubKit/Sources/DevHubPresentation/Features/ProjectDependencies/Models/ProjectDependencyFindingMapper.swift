import Foundation
import DevHubDomain
import DevHubUI

enum ProjectDependencyFindingMapper {
    private static let syncError = "The build fails with \"The sandbox is not in sync with the Podfile.lock\"."

    static func models(_ findings: [ProjectDependencyFinding], checkout: String) -> [ProjectDependencyFindingModel] {
        findings.enumerated().map { index, finding in
            model(finding, id: "\(index)", checkout: checkout)
        }
    }

    static func model(_ finding: ProjectDependencyFinding, id: String, checkout: String) -> ProjectDependencyFindingModel {
        let path = { (value: String) in ProjectDependencyText.displayPath(value, checkout: checkout) }
        switch finding {
        case .podsOutOfSync:
            return warning(id, "The installed pods do not match Podfile.lock", reason: "Pods/Manifest.lock differs from Podfile.lock. " + syncError, action: "Run in the folder of the Podfile:", command: "pod install", dependencyID: nil)
        case .podsNotInstalled:
            return warning(id, "The pods are not installed", reason: "Podfile.lock exists, but Pods/Manifest.lock does not. " + syncError, action: "Run in the folder of the Podfile:", command: "pod install", dependencyID: nil)
        case .noResolvedFile(let file):
            return warning(id, "Package.resolved is missing", reason: "\(path(file)) asks for Swift packages, but the checkout has no Package.resolved, so each resolve can pick other versions.", action: "Resolve the packages once and commit Package.resolved:", command: "xcodebuild -resolvePackageDependencies", dependencyID: nil)
        case .missingLocalPath(let dependency, let name, let folder):
            return warning(id, "The local package \(name) is missing", reason: "The folder \(folder) does not exist, so the project cannot build.", action: "Check out that folder, or change the path in the project.", command: nil, dependencyID: dependency)
        case .podVersionMismatch(let dependency, let name, let version, let neededBy, let rule):
            return warning(id, "\(name) \(version) does not fit \(neededBy)", reason: "\(neededBy) needs \(name) \(rule), but Podfile.lock has \(version).", action: "Update the pod, or check the rules in the Podfile:", command: "pod update \(name)", dependencyID: dependency)
        case .twoVersions(let dependency, let name, let versions, let files):
            return warning(id, "\(name) is resolved in \(versions.count) versions", reason: "\(versions.joined(separator: ", ")) in \(files.map(path).joined(separator: " and ")).", action: "Xcode uses the Package.resolved of the project or workspace you open. Resolve the packages again, or remove the file that is not used.", command: nil, dependencyID: dependency)
        case .twoAddresses(let dependency, let name, let addresses):
            return warning(id, "\(name) comes from \(addresses.count) addresses", reason: addresses.joined(separator: ", "), action: "Use the same address everywhere, so Swift Package Manager does not see two packages.", command: nil, dependencyID: dependency)
        case .inBothManagers(let name, let packageID, _):
            return warning(id, "\(name) comes through Swift packages and CocoaPods", reason: "Two copies of one library can give duplicate symbols or two versions at run time.", action: "Keep one of them.", command: nil, dependencyID: packageID)
        case .followsBranch(let dependency, let name, let branch):
            return info(id, "\(name) follows the branch \(branch)", reason: "The code can change with each resolve.", action: "Use a version rule when the package has releases.", dependencyID: dependency)
        case .bareRevision(let dependency, let name, let revision):
            return info(id, "\(name) is fixed to a revision", reason: "Revision \(ProjectDependencyText.shortRevision(revision)) gets no version updates.", action: "Use a version rule when the package has releases.", dependencyID: dependency)
        }
    }

    static func tag(for finding: ProjectDependencyFinding, dependencyID: String) -> TagModel? {
        let hint = model(finding, id: "", checkout: "").title
        switch finding {
        case .podsOutOfSync, .podsNotInstalled, .noResolvedFile: return nil
        case .missingLocalPath: return attention("missing", hint: hint)
        case .podVersionMismatch: return attention("version conflict", hint: hint)
        case .twoVersions(_, _, let versions, _): return attention("\(versions.count) versions", hint: hint)
        case .twoAddresses(_, _, let addresses): return attention("\(addresses.count) addresses", hint: hint)
        case .inBothManagers(_, _, let podID): return attention(dependencyID == podID ? "also a package" : "also a pod", hint: hint)
        case .followsBranch: return TagModel("branch", tint: .blue, systemImage: "arrow.triangle.branch", hint: hint)
        case .bareRevision: return TagModel("revision", tint: .blue, systemImage: "number", hint: hint)
        }
    }

    private static func attention(_ text: String, hint: String) -> TagModel {
        TagModel(text, tint: .orange, systemImage: "exclamationmark.triangle.fill", hint: hint)
    }

    private static func warning(_ id: String, _ title: String, reason: String, action: String, command: String?, dependencyID: String?) -> ProjectDependencyFindingModel {
        ProjectDependencyFindingModel(id: id, title: title, reason: reason, action: action, command: command, systemImage: "exclamationmark.triangle.fill", tint: .orange, dependencyID: dependencyID)
    }

    private static func info(_ id: String, _ title: String, reason: String, action: String, dependencyID: String) -> ProjectDependencyFindingModel {
        ProjectDependencyFindingModel(id: id, title: title, reason: reason, action: action, command: nil, systemImage: "info.circle.fill", tint: .blue, dependencyID: dependencyID)
    }
}
