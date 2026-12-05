import Foundation

package struct DevEnvironmentFindingInput: Hashable, Sendable {
    package var shell: DevEnvironmentShell
    package var isTerminalRead: Bool
    package var path: [DevEnvironmentPathEntry]
    package var tools: [DevEnvironmentTool]
    package var developerDirectory: DevEnvironmentDeveloperDirectory?
    package var shellFiles: [DevEnvironmentShellFile]

    package init(shell: DevEnvironmentShell, isTerminalRead: Bool, path: [DevEnvironmentPathEntry], tools: [DevEnvironmentTool], developerDirectory: DevEnvironmentDeveloperDirectory?, shellFiles: [DevEnvironmentShellFile]) {
        self.shell = shell
        self.isTerminalRead = isTerminalRead
        self.path = path
        self.tools = tools
        self.developerDirectory = developerDirectory
        self.shellFiles = shellFiles
    }
}
