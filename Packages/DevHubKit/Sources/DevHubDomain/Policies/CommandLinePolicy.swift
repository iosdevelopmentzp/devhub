import Foundation

package enum CommandLinePolicy {
    package static let historyLimit = 50
    package static let lineLimit = 5_000

    package static let terminalEnvironment = [
        "GIT_PAGER": "cat",
        "PAGER": "cat",
        "TERM": "dumb",
        "GIT_TERMINAL_PROMPT": "0"
    ]

    private static let secretWords = ["token", "password", "passwd", "secret", "bearer", "authorization", "api_key", "apikey"]
    private static let separators = ["&&", "||", ";", "|", "\n"]
    private static let interactivePrograms: Set<String> = ["vim", "vi", "nvim", "nano", "emacs", "less", "more", "man", "top", "htop", "ssh", "sudo", "tig", "irb"]
    private static let replPrograms: Set<String> = ["python", "python3", "node", "swift", "zsh", "bash", "sh"]
    private static let gitPatchCommands: Set<String> = ["add", "checkout", "reset", "restore", "stash", "commit"]
    private static let commitMessageFlags: Set<String> = ["-m", "--message", "-F", "--file", "--no-edit", "-C", "--reuse-message", "--fixup"]

    package static func request(command: String, folder: String, context: ActionContext) -> CommandLineRequest? {
        let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }
        let environment = context.environment.merging(terminalEnvironment) { _, terminal in terminal }
        return CommandLineRequest(command: trimmed, folder: folder, environment: environment)
    }

    package static func changesRepository(_ command: String) -> Bool {
        segments(of: command).contains { $0.first == "git" }
    }

    package static func looksInteractive(_ command: String) -> Bool {
        segments(of: command).contains(where: isInteractive)
    }

    package static func appending(_ command: String, to history: [String]) -> [String] {
        let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false, mayHoldSecret(trimmed) == false else { return history }
        let updated = history.filter { $0 != trimmed } + [trimmed]
        return Array(updated.suffix(historyLimit))
    }

    package static func mayHoldSecret(_ command: String) -> Bool {
        secretWords.contains { command.range(of: $0, options: .caseInsensitive) != nil }
    }

    package static func keepingLast(_ lines: [String], adding chunk: [String]) -> [String] {
        let combined = lines + chunk
        guard combined.count > lineLimit else { return combined }
        return Array(combined.suffix(lineLimit))
    }

    private static func isInteractive(_ words: [String]) -> Bool {
        guard let program = words.first.map(programName) else { return false }
        if interactivePrograms.contains(program) { return true }
        if replPrograms.contains(program) { return words.count == 1 }
        guard program == "git", words.count > 1 else { return false }
        let subcommand = words[1]
        let options = Set(words.dropFirst(2))
        if subcommand == "rebase", options.contains("-i") || options.contains("--interactive") { return true }
        if gitPatchCommands.contains(subcommand), options.contains("-p") || options.contains("--patch") { return true }
        if subcommand == "add", options.contains("-i") || options.contains("--interactive") { return true }
        if subcommand == "commit" {
            return options.contains(where: givesCommitMessage) == false
        }
        return false
    }

    private static func givesCommitMessage(_ option: String) -> Bool {
        if commitMessageFlags.contains(option) || option.hasPrefix("--message=") || option.hasPrefix("--fixup=") || option.hasPrefix("--file=") { return true }
        guard option.hasPrefix("-"), option.hasPrefix("--") == false else { return false }
        return option.dropFirst().contains("m") || option.dropFirst().contains("F")
    }

    private static func programName(_ word: String) -> String {
        (word as NSString).lastPathComponent
    }

    private static func segments(of command: String) -> [[String]] {
        var parts = [command]
        for separator in separators {
            parts = parts.flatMap { $0.components(separatedBy: separator) }
        }
        return parts.map { part in
            part.split(whereSeparator: \.isWhitespace).map(String.init).drop { $0.contains("=") && $0.hasPrefix("-") == false }.map { $0 }
        }
        .filter { $0.isEmpty == false }
    }
}
