import Foundation

package struct DevEnvironmentPaths: Hashable, Sendable {
    package var shell: DevEnvironmentShell
    package var home: String
    package var terminal: String?
    package var app: String

    package init(shell: DevEnvironmentShell, home: String, terminal: String?, app: String) {
        self.shell = shell
        self.home = home
        self.terminal = terminal
        self.app = app
    }
}
