import Foundation

package enum DevEnvironmentFinding: Hashable, Sendable {
    case folderMissing(path: String, number: Int)
    case folderTwice(path: String, number: Int, firstNumber: Int)
    case folderNotFolder(path: String, number: Int)
    case emptyEntry(number: Int)
    case toolShadowed(name: String, used: String, hidden: [String])
    case toolMissingInApp(name: String, terminalPath: String)
    case developerDirectoryIsCommandLineTools(path: String)
    case developerDirectoryMissing
    case homebrewMissing
    case homebrewNotInPath(folder: String)
    case shellFileNotRead(file: String, shell: DevEnvironmentShell)
}
