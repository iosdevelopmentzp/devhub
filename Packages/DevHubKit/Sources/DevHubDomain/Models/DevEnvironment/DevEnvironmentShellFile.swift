import Foundation

package struct DevEnvironmentShellFile: Identifiable, Hashable, Sendable {
    package var path: String
    package var exists: Bool
    package var timing: DevEnvironmentShellFileTiming
    package var lines: [DevEnvironmentShellLine]

    package init(path: String, exists: Bool, timing: DevEnvironmentShellFileTiming, lines: [DevEnvironmentShellLine]) {
        self.path = path
        self.exists = exists
        self.timing = timing
        self.lines = lines
    }

    package var id: String {
        path
    }

    package var isRead: Bool {
        exists && timing != .notRead
    }

    package var changesPath: Bool {
        lines.contains { line in
            guard case .path = line.kind else { return false }
            return true
        }
    }
}
