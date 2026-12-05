import Foundation
import DevHubDomain
import DevHubUI

enum ProjectDependencyText {
    static let lookedFor = "DevHub looks for Package.resolved, project.pbxproj, Package.swift, Podfile.lock and Podfile in the checkout, in its Xcode project and one folder down."
    static let projectName = "Project"

    static func counts(total: Int, direct: Int) -> String {
        guard total > 0 else { return "No packages" }
        guard direct > 0 else { return CountText.count(total, "package") }
        return CountText.count(total, "package") + " · \(direct) direct"
    }

    static func managerTitle(_ manager: ProjectDependencyManager) -> String {
        switch manager {
        case .swiftPackages: "Swift packages"
        case .cocoaPods: "CocoaPods"
        }
    }

    static func filterTitle(_ filter: ProjectDependencyManagerFilter) -> String {
        switch filter {
        case .all: "All"
        case .swiftPackages: "Swift Packages"
        case .cocoaPods: "CocoaPods"
        }
    }

    static func relationTag(_ relation: ProjectDependencyRelation) -> TagModel {
        switch relation {
        case .direct: TagModel("direct", tint: .blue, hint: "The project asks for this package itself")
        case .transitive: TagModel("transitive", tint: .secondary, hint: "Another package needs it")
        case .unknown: TagModel("not known", tint: .gray, hint: "The manifest builds its list in code, so DevHub cannot tell whether the project asks for this package itself")
        }
    }

    static func version(of dependency: ProjectDependency) -> String {
        if let version = dependency.version {
            return version
        }
        if let branch = dependency.branch {
            return branch
        }
        if let revision = dependency.revision {
            return shortRevision(revision)
        }
        if case .localPath = dependency.source {
            return "local"
        }
        return "no version"
    }

    static func source(of dependency: ProjectDependency) -> String {
        guard let source = dependency.source else { return "source not known" }
        var parts: [String]
        switch source {
        case .git(let address): parts = [ProjectDependencyAddressPolicy.displayed(address)]
        case .registry(let id): parts = ["registry \(id)"]
        case .specRepository(let repository): parts = [repository == "trunk" ? "CocoaPods trunk" : "specs \(ProjectDependencyAddressPolicy.displayed(repository))"]
        case .localPath(let path): parts = ["local \(path)"]
        }
        if let branch = dependency.branch {
            parts.append("branch \(branch)")
        } else if case .tag(let tag) = dependency.rule {
            parts.append("tag \(tag)")
        } else if dependency.version == nil, let revision = dependency.revision {
            parts.append("revision \(shortRevision(revision))")
        }
        return parts.joined(separator: " · ")
    }

    static func sourceHint(of dependency: ProjectDependency) -> String {
        switch dependency.source {
        case .git(let address): address
        case .registry(let id): "Swift package registry: \(id)"
        case .specRepository(let repository): repository == "trunk" ? "The central CocoaPods spec repository" : "Spec repository: \(repository)"
        case .localPath(let path): "A local folder: \(path)"
        case nil: "No file names the source of this package"
        }
    }

    static func rule(_ rule: ProjectDependencyRule?) -> String {
        switch rule {
        case .upToNextMajor(let version): "from \(version), up to the next major version"
        case .upToNextMinor(let version): "from \(version), up to the next minor version"
        case .exact(let version): "exactly \(version)"
        case .range(let lower, let upper): "from \(lower), below \(upper)"
        case .branch(let branch): "branch \(branch)"
        case .revision(let revision): "revision \(shortRevision(revision))"
        case .tag(let tag): "tag \(tag)"
        case .path(let path): "local folder \(path)"
        case .constraint(let constraint): constraint
        case .any: "any version"
        case nil: "set by another package"
        }
    }

    static func shortRevision(_ revision: String) -> String {
        String(revision.prefix(7))
    }

    static func displayPath(_ path: String, checkout: String) -> String {
        let prefix = checkout.hasSuffix("/") ? checkout : checkout + "/"
        if path.hasPrefix(prefix) {
            return String(path.dropFirst(prefix.count))
        }
        let home = NSHomeDirectory() + "/"
        return path.hasPrefix(home) ? "~/" + path.dropFirst(home.count) : path
    }
}
