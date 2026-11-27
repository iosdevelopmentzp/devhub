import Foundation

package struct CIConfig: Codable, Hashable, Sendable {
    package var kind: String? = nil
    package var project: String? = nil
    package var diagnosticRetry: Bool? = nil

    package init(kind: String? = nil, project: String? = nil, diagnosticRetry: Bool? = nil) {
        self.kind = kind
        self.project = project
        self.diagnosticRetry = diagnosticRetry
    }
}
