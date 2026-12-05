import Foundation

package struct ProjectDependencyReport: Hashable, Sendable {
    package var snapshot: ProjectDependencySnapshot
    package var graph: ProjectDependencyGraph
    package var findings: [ProjectDependencyFinding]
    package var parents: [String: [String]]
    package var paths: [String: [[String]]]

    package init(snapshot: ProjectDependencySnapshot, graph: ProjectDependencyGraph, findings: [ProjectDependencyFinding], parents: [String: [String]], paths: [String: [[String]]]) {
        self.snapshot = snapshot
        self.graph = graph
        self.findings = findings
        self.parents = parents
        self.paths = paths
    }
}
