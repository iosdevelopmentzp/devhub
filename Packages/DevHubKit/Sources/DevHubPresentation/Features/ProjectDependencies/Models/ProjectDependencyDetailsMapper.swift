import Foundation
import DevHubDomain
import DevHubUI

enum ProjectDependencyDetailsMapper {
    static let pathLimit = 5

    static func model(for dependencyID: String, report: ProjectDependencyReport) -> ProjectDependencyDetailsModel? {
        guard let dependency = report.graph.dependency(dependencyID) else { return nil }
        let checkout = report.snapshot.checkout
        let paths = report.paths[dependencyID] ?? []
        return ProjectDependencyDetailsModel(
            dependencyID: dependencyID,
            facts: facts(dependency, report: report),
            files: dependency.files.map { ProjectDependencyText.displayPath($0, checkout: checkout) },
            paths: paths.prefix(pathLimit).map { ProjectDependencyRowMapper.pathText($0, report: report) },
            pathsNote: pathsNote(dependency, count: paths.count)
        )
    }

    private static func facts(_ dependency: ProjectDependency, report: ProjectDependencyReport) -> [ProjectDependencyFact] {
        var facts = [
            ProjectDependencyFact(label: "Rule", value: ProjectDependencyText.rule(dependency.rule), isMono: false),
            ProjectDependencyFact(label: "Resolved", value: dependency.version ?? "no version", isMono: true),
        ]
        if let branch = dependency.branch {
            facts.append(ProjectDependencyFact(label: "Branch", value: branch, isMono: true))
        }
        if let revision = dependency.revision {
            facts.append(ProjectDependencyFact(label: "Revision", value: revision, isMono: true))
        }
        facts.append(ProjectDependencyFact(label: "Source", value: ProjectDependencyText.sourceHint(of: dependency), isMono: dependency.source.map(isPath) ?? false))
        if dependency.manager == .cocoaPods, let targets = targets(of: dependency, report: report) {
            facts.append(ProjectDependencyFact(label: "Targets", value: targets, isMono: false))
        }
        return facts
    }

    private static func isPath(_ source: ProjectDependencySource) -> Bool {
        switch source {
        case .git, .localPath: true
        case .registry, .specRepository: false
        }
    }

    private static func targets(of dependency: ProjectDependency, report: ProjectDependencyReport) -> String? {
        let root = ProjectDependencyPodRequirement(name: dependency.name, constraint: nil).rootName.lowercased()
        let names = report.snapshot.podfileTargets
            .filter { target in target.pods.contains { ProjectDependencyPodRequirement(name: $0, constraint: nil).rootName.lowercased() == root } }
            .map { $0.name.isEmpty ? "every target" : $0.name }
        return names.isEmpty ? nil : names.joined(separator: ", ")
    }

    private static func pathsNote(_ dependency: ProjectDependency, count: Int) -> String? {
        if dependency.relation == .unknown {
            return "Not known: the manifest builds its list in code."
        }
        if count == 0 {
            return "Not known: the packages that need it are not on disk. Build the project once to fetch them."
        }
        if count > pathLimit {
            return "and \(count - pathLimit) more"
        }
        return nil
    }
}
