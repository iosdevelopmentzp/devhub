import Foundation

package enum TerminalCommandPolicy {
    package static let defaultApp = "Terminal"
    package static let apps = [defaultApp, "iTerm2", "Ghostty", "Warp", "cmux"]

    package static func openFolder(_ folder: String, app: String) -> [String] {
        switch app {
        case "Ghostty":
            ["-na", "Ghostty", "--args", "--working-directory=\(folder)"]
        default:
            ["-a", app, folder]
        }
    }

    package static func runScript(_ script: String, in folder: String, app: String) -> [String] {
        switch app {
        case "Ghostty":
            openFolder(folder, app: app) + ["-e", script]
        default:
            ["-a", app, script]
        }
    }
}
