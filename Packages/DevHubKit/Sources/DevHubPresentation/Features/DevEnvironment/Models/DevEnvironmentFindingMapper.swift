import Foundation
import DevHubDomain
import DevHubUI

enum DevEnvironmentFindingMapper {

    static func models(_ findings: [DevEnvironmentFinding], entries: [DevEnvironmentPathEntry], home: String) -> [DevEnvironmentFindingModel] {
        findings.enumerated().map { index, finding in
            model(finding, id: "\(index)", entries: entries, home: home)
        }
    }

    static func model(_ finding: DevEnvironmentFinding, id: String, entries: [DevEnvironmentPathEntry], home: String) -> DevEnvironmentFindingModel {
        let path = { (value: String) in DevEnvironmentText.tilde(value, home: home) }
        switch finding {
        case .folderMissing(let folder, let number):
            return warning(id, "The PATH folder \(path(folder)) does not exist", reason: "The terminal looks for commands there, but the folder is gone. It does no harm, but it is often left over from a tool that was removed.", action: removeAction(number, entries: entries, home: home))
        case .folderTwice(let folder, let number, let first):
            return warning(id, "\(path(folder)) is in PATH twice", reason: "It is at place \(first) and again at place \(number). The second one changes nothing, because the terminal stops at the first match.", action: "Usually a shell file adds the folder again. " + removeAction(number, entries: entries, home: home))
        case .folderNotFolder(let folder, let number):
            return warning(id, "The PATH entry \(path(folder)) is a file, not a folder", reason: "The terminal can only search folders, so this entry is ignored.", action: "Put the folder that holds the command into PATH. " + removeAction(number, entries: entries, home: home))
        case .emptyEntry(let number):
            return warning(id, "PATH has an empty entry at place \(number)", reason: "An empty entry means \"the current folder\". The terminal may then run a file of the folder you are in, which can be unsafe.", action: "Look for \"::\", or for \":\" at the start or the end of a PATH line in your shell files.")
        case .toolShadowed(let name, let used, let hidden):
            return DevEnvironmentFindingModel(
                id: id,
                title: "\(name) is installed \(hidden.count + 1) times",
                reason: "The terminal uses \(path(used)). Hidden behind it: \(hidden.map(path).joined(separator: ", ")).",
                action: "This is fine when \(path(used)) is the copy you want. If not, change the order of the folders in PATH, or remove the copy you do not use.",
                command: nil,
                systemImage: "info.circle.fill",
                tint: .blue
            )
        case .toolMissingInApp(let name, let terminalPath):
            return warning(id, "DevHub does not find \(name)", reason: "The terminal finds it at \(path(terminalPath)). Apps started from Finder do not read your shell files, so DevHub does not look in that folder.", action: "Make a link in ~/.local/bin, where DevHub looks:", command: "mkdir -p ~/.local/bin && ln -sf \"\(terminalPath)\" ~/.local/bin/\(name)")
        case .developerDirectoryIsCommandLineTools(let folder):
            return warning(id, "Xcode is not selected for builds", reason: "xcode-select points at the Command Line Tools (\(folder)). xcodebuild needs a full Xcode, so builds fail in the terminal and in DevHub.", action: "Select Xcode:", command: "sudo xcode-select -s /Applications/Xcode.app")
        case .developerDirectoryMissing:
            return warning(id, "The developer tools are not set up", reason: "xcode-select finds no developer folder. git, swift and python3 in /usr/bin only open the install dialog of macOS.", action: "Install the Command Line Tools, or install Xcode and select it:", command: "xcode-select --install")
        case .homebrewMissing:
            return warning(id, "Homebrew is not installed", reason: "Many developer tools, such as gh, glab and ffmpeg, are installed with Homebrew.", action: "Install Homebrew with the command on its website, brew.sh.")
        case .homebrewNotInPath(let folder):
            return warning(id, "Homebrew is not in the terminal PATH", reason: "Homebrew is installed in \(folder), but a new terminal window does not search there. So brew and the tools it installed are not found.", action: "Add this line to ~/.zprofile, then open a new terminal window:", command: "eval \"$(\(folder)/brew shellenv)\"")
        case .shellFileNotRead(let file, let shell):
            return warning(id, "\(path(file)) changes PATH, but \(shell.name) does not read it", reason: "A new terminal window with \(shell.name) never reads this file, so its PATH lines have no effect.", action: "Move the PATH lines into \(shell == .bash ? "~/.bash_profile" : "~/.zprofile").")
        }
    }

    private static func warning(_ id: String, _ title: String, reason: String, action: String, command: String? = nil) -> DevEnvironmentFindingModel {
        DevEnvironmentFindingModel(id: id, title: title, reason: reason, action: action, command: command, systemImage: "exclamationmark.triangle.fill", tint: .orange)
    }

    private static func removeAction(_ number: Int, entries: [DevEnvironmentPathEntry], home: String) -> String {
        let source = entries.first { $0.number == number }?.source
        guard let source else { return "Remove it from the shell file that adds it." }
        let file = DevEnvironmentText.tilde(source.file, home: home)
        guard let line = source.line else { return "Remove it from \(file)." }
        return "Remove it from \(file), line \(line)."
    }
}
