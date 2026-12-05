import Foundation

package enum DevEnvironmentShellFileTiming: Hashable, Sendable {
    case everyShell
    case loginShell
    case interactiveShell
    case loginShellEnd
    case pathList
    case loadedByAnotherFile(String)
    case notRead
}
