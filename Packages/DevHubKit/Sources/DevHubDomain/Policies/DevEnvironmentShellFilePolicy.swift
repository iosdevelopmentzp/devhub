import Foundation

package enum DevEnvironmentShellFilePolicy {
    package static let pathList = "/etc/paths"
    package static let pathFolder = "/etc/paths.d"

    package static func startFiles(for shell: DevEnvironmentShell, home: String) -> [(path: String, timing: DevEnvironmentShellFileTiming)] {
        switch shell {
        case .zsh:
            [
                ("/etc/zshenv", .everyShell),
                (home + "/.zshenv", .everyShell),
                ("/etc/zprofile", .loginShell),
                (home + "/.zprofile", .loginShell),
                ("/etc/zshrc", .interactiveShell),
                (home + "/.zshrc", .interactiveShell),
                ("/etc/zlogin", .loginShellEnd),
                (home + "/.zlogin", .loginShellEnd),
            ]
        case .bash:
            [
                ("/etc/profile", .loginShell),
                (home + "/.bash_profile", .loginShell),
                (home + "/.bash_login", .loginShell),
                (home + "/.profile", .loginShell),
                (home + "/.bashrc", .notRead),
            ]
        case .other:
            []
        }
    }

    package static func otherShellFiles(for shell: DevEnvironmentShell, home: String) -> [String] {
        switch shell {
        case .zsh:
            [home + "/.bash_profile", home + "/.bash_login", home + "/.profile", home + "/.bashrc"]
        case .bash:
            [home + "/.zshenv", home + "/.zprofile", home + "/.zshrc", home + "/.zlogin"]
        case .other:
            []
        }
    }

    package static func resolved(_ files: [DevEnvironmentShellFile], shell: DevEnvironmentShell) -> [DevEnvironmentShellFile] {
        var files = shell == .bash ? firstLoginFileOnly(files) : files
        var changed = true
        while changed {
            changed = false
            for index in files.indices where files[index].exists && files[index].timing == .notRead {
                guard let loader = loader(of: files[index].path, in: files) else { continue }
                files[index].timing = .loadedByAnotherFile(loader)
                changed = true
            }
        }
        return files
    }

    private static func firstLoginFileOnly(_ files: [DevEnvironmentShellFile]) -> [DevEnvironmentShellFile] {
        let choices = files.filter { $0.timing == .loginShell && $0.path.hasPrefix("/etc/") == false }
        guard let first = choices.first(where: \.exists) else { return files }
        return files.map { file in
            guard choices.contains(file), file.exists, file != first else { return file }
            var skipped = file
            skipped.timing = .notRead
            return skipped
        }
    }

    private static func loader(of path: String, in files: [DevEnvironmentShellFile]) -> String? {
        files.first { file in
            file.isRead && file.lines.contains { $0.kind == .source(file: path) }
        }?.path
    }
}
