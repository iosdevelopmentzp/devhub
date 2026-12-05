import Foundation
import DevHubDomain
import DevHubUI

enum DevEnvironmentText {
    static let pathHelp = "PATH is the list of folders that the terminal searches for a command, from top to bottom. The first match wins."
    static let appPathHelp = "Apps started from Finder do not read your shell files, so DevHub gets this short PATH from macOS. To find tools, DevHub also looks in /opt/homebrew/bin, /usr/local/bin and ~/.local/bin."
    static let terminalUnknown = "DevHub could not read the terminal setup in 10 seconds. The lists show what DevHub itself finds."
    static let homebrewHelp = "DevHub only reads this list. It never installs, updates or removes a package here."
    static let outdatedHelp = "Asks Homebrew which packages have a newer version. Homebrew may download its package list for this."

    static func terminalNotRead(shell: DevEnvironmentShell) -> String {
        "DevHub reads the terminal setup for zsh only. Your shell is \(shell.name), so the lists show what DevHub itself finds."
    }

    static func tilde(_ path: String, home: String) -> String {
        guard home.isEmpty == false else { return path }
        if path == home {
            return "~"
        }
        let prefix = home.hasSuffix("/") ? home : home + "/"
        return path.hasPrefix(prefix) ? "~/" + path.dropFirst(prefix.count) : path
    }

    static func readAge(_ date: Date?, isReading: Bool) -> String {
        if isReading {
            return "Reading…"
        }
        guard let date else { return "Not read yet" }
        return "Read " + date.relativeDescription
    }

    static func groupTitle(_ group: DevEnvironmentToolGroup) -> String {
        switch group {
        case .apple: "Apple"
        case .languages: "Languages"
        case .packageTools: "Package tools"
        case .codeHostsAndAI: "Code hosts and AI"
        case .other: "Other"
        }
    }

    static func origin(_ origin: DevEnvironmentToolOrigin) -> TagModel {
        switch origin {
        case .xcode: TagModel("Xcode", tint: .blue, hint: "Comes with Xcode")
        case .commandLineTools: TagModel("Command Line Tools", tint: .teal, hint: "Comes with the Command Line Tools of Apple")
        case .macOS: TagModel("macOS", tint: .gray, hint: "Comes with macOS")
        case .homebrew: TagModel("Homebrew", tint: .orange, hint: "Installed with Homebrew")
        case .npmGlobal: TagModel("npm", tint: .pink, hint: "Installed with npm install -g")
        case .versionManager(let name): TagModel(name, tint: .purple, hint: "Installed by the version manager \(name)")
        case .homeFolder: TagModel("Home folder", tint: .green, hint: "A file in your home folder")
        case .other: TagModel("Other", tint: .secondary, hint: "DevHub does not know where this copy comes from")
        }
    }

    static func timing(_ timing: DevEnvironmentShellFileTiming, shell: DevEnvironmentShell, home: String) -> String {
        switch timing {
        case .everyShell: "Read by every \(shell.name), also by scripts"
        case .loginShell: "Read when a new terminal window opens"
        case .interactiveShell: "Read by every terminal window and tab"
        case .loginShellEnd: "Read at the end of the start of a new terminal window"
        case .pathList: "A list of PATH folders. macOS adds them at the start of a terminal window (path_helper)"
        case .loadedByAnotherFile(let file): "Loaded by \(tilde(file, home: home))"
        case .notRead: "Not read by \(shell.name) in a new terminal window"
        }
    }

    static func pathStatus(_ status: DevEnvironmentPathEntry.Status) -> TagModel {
        switch status {
        case .ok: TagModel("OK", tint: .green)
        case .missing: TagModel("Missing", tint: .orange, hint: "This folder does not exist")
        case .twice(let first): TagModel("Twice", tint: .orange, hint: "The same folder is already at place \(first)")
        case .notFolder: TagModel("Not a folder", tint: .orange, hint: "This is a file. The terminal can only search folders")
        case .empty: TagModel("Empty", tint: .orange, hint: "An empty entry means the current folder")
        }
    }

    static func source(_ source: DevEnvironmentPathSource?, home: String) -> String? {
        guard let source else { return nil }
        let file = tilde(source.file, home: home)
        guard let line = source.line else { return "added by \(file)" }
        return "added by \(file), line \(line)"
    }
}
