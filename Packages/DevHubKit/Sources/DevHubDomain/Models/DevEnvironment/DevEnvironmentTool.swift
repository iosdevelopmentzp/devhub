import Foundation

package struct DevEnvironmentTool: Identifiable, Hashable, Sendable {
    package var spec: DevEnvironmentToolSpec
    package var terminalCopies: [String]
    package var resolvedPath: String?
    package var appPath: String?
    package var version: String?
    package var appVersion: String?
    package var isSkipped: Bool

    package init(spec: DevEnvironmentToolSpec, terminalCopies: [String], resolvedPath: String?, appPath: String?, version: String?, appVersion: String?, isSkipped: Bool) {
        self.spec = spec
        self.terminalCopies = terminalCopies
        self.resolvedPath = resolvedPath
        self.appPath = appPath
        self.version = version
        self.appVersion = appVersion
        self.isSkipped = isSkipped
    }

    package var id: String {
        spec.name
    }

    package var terminalPath: String? {
        terminalCopies.first
    }

    package var hiddenCopies: [String] {
        Array(terminalCopies.dropFirst())
    }
}
