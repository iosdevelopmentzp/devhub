import Foundation
import DevHubDomain

extension MockData {
    package static let devEnvironmentPaths = DevEnvironmentPaths(
        shell: .zsh,
        home: "/Users/alex",
        terminal: "/opt/homebrew/bin:/opt/homebrew/sbin:/Users/alex/.local/bin:/usr/local/go/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin",
        app: "/usr/bin:/bin:/usr/sbin:/sbin"
    )

    package static let devEnvironmentFolders: [String: DevEnvironmentFolder] = Dictionary(uniqueKeysWithValues: [
        ("/opt/homebrew/bin", 214), ("/opt/homebrew/sbin", 3), ("/Users/alex/.local/bin", 2), ("/usr/local/bin", 6),
        ("/usr/bin", 1_012), ("/bin", 37), ("/usr/sbin", 248), ("/sbin", 63),
    ].map { ($0.0, DevEnvironmentFolder(path: $0.0, state: .folder, commandCount: $0.1)) })

    package static let devEnvironmentDeveloperDirectory = DevEnvironmentDeveloperDirectory.xcode("/Applications/Xcode.app/Contents/Developer")

    package static let devEnvironmentTools: [DevEnvironmentTool] = DevEnvironmentToolPolicy.tools.map { spec in
        let sample = devEnvironmentToolSamples[spec.name]
        return DevEnvironmentTool(
            spec: spec,
            terminalCopies: sample?.copies ?? [],
            resolvedPath: sample?.resolved ?? sample?.copies.first,
            appPath: sample?.app,
            version: sample?.version,
            appVersion: nil,
            isSkipped: false
        )
    }

    package static let devEnvironmentShellFiles: [DevEnvironmentShellFile] = [
        DevEnvironmentShellFile(path: "/etc/zshenv", exists: false, timing: .everyShell, lines: []),
        DevEnvironmentShellFile(path: "/Users/alex/.zshenv", exists: false, timing: .everyShell, lines: []),
        DevEnvironmentShellFile(path: "/etc/zprofile", exists: true, timing: .loginShell, lines: [
            DevEnvironmentShellLine(number: 4, text: "eval `/usr/libexec/path_helper -s`", kind: .path(folders: [])),
        ]),
        DevEnvironmentShellFile(path: "/Users/alex/.zprofile", exists: true, timing: .loginShell, lines: [
            DevEnvironmentShellLine(number: 3, text: "eval \"$(/opt/homebrew/bin/brew shellenv)\"", kind: .path(folders: ["/opt/homebrew/bin", "/opt/homebrew/sbin"])),
        ]),
        DevEnvironmentShellFile(path: "/etc/zshrc", exists: true, timing: .interactiveShell, lines: []),
        DevEnvironmentShellFile(path: "/Users/alex/.zshrc", exists: true, timing: .interactiveShell, lines: [
            DevEnvironmentShellLine(number: 12, text: "export PATH=\"$HOME/.local/bin:/usr/local/go/bin:$PATH\"", kind: .path(folders: ["/Users/alex/.local/bin", "/usr/local/go/bin"])),
            DevEnvironmentShellLine(number: 20, text: "source ~/.aliases", kind: .source(file: "/Users/alex/.aliases")),
        ]),
        DevEnvironmentShellFile(path: "/etc/zlogin", exists: false, timing: .loginShellEnd, lines: []),
        DevEnvironmentShellFile(path: "/Users/alex/.zlogin", exists: false, timing: .loginShellEnd, lines: []),
        DevEnvironmentShellFile(path: "/etc/paths", exists: true, timing: .pathList, lines: ["/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"].enumerated().map {
            DevEnvironmentShellLine(number: $0.offset + 1, text: $0.element, kind: .path(folders: [$0.element]))
        }),
    ]

    package static let devEnvironmentHomebrew = DevEnvironmentHomebrew(
        prefix: "/opt/homebrew",
        version: "4.6.3",
        onRequest: [
            DevEnvironmentPackage(name: "gh", version: "2.80.0", summary: "GitHub command-line tool"),
            DevEnvironmentPackage(name: "glab", version: "1.70.0", summary: "Open-source GitLab command-line tool"),
            DevEnvironmentPackage(name: "node", version: "24.8.0", summary: "Open-source, cross-platform JavaScript runtime environment"),
            DevEnvironmentPackage(name: "python@3.13", version: "3.13.7", summary: "Interpreted, interactive, object-oriented programming language"),
            DevEnvironmentPackage(name: "ffmpeg", version: "8.0", summary: "Play, record, convert, and stream audio and video"),
        ],
        dependencies: [
            DevEnvironmentPackage(name: "openssl@3", version: "3.5.2", summary: "Cryptography and SSL/TLS Toolkit"),
            DevEnvironmentPackage(name: "sqlite", version: "3.50.4", summary: "Command-line interface for SQLite"),
            DevEnvironmentPackage(name: "xz", version: "5.8.1", summary: "General-purpose data compression with high compression ratio"),
        ],
        casks: [
            DevEnvironmentPackage(name: "font-jetbrains-mono", version: "2.304", summary: "Typeface for developers"),
        ]
    )

    package static let devEnvironmentOutdated = [
        DevEnvironmentOutdatedPackage(name: "gh", installed: "2.80.0", latest: "2.81.0", isCask: false),
        DevEnvironmentOutdatedPackage(name: "node", installed: "24.8.0", latest: "24.9.0", isCask: false),
    ]

    private static let devEnvironmentToolSamples: [String: (copies: [String], resolved: String?, app: String?, version: String)] = [
        "xcodebuild": (["/usr/bin/xcodebuild"], nil, "/usr/bin/xcodebuild", "26.4"),
        "swift": (["/usr/bin/swift"], nil, "/usr/bin/swift", "6.3"),
        "git": (["/usr/bin/git"], nil, "/usr/bin/git", "2.50.1"),
        "ruby": (["/usr/bin/ruby"], nil, "/usr/bin/ruby", "2.6.10"),
        "node": (["/opt/homebrew/bin/node"], "/opt/homebrew/Cellar/node/24.8.0/bin/node", "/opt/homebrew/bin/node", "24.8.0"),
        "python3": (["/opt/homebrew/bin/python3", "/usr/bin/python3"], "/opt/homebrew/Cellar/python@3.13/3.13.7/bin/python3", "/opt/homebrew/bin/python3", "3.13.7"),
        "gh": (["/opt/homebrew/bin/gh"], nil, "/opt/homebrew/bin/gh", "2.80.0"),
        "glab": (["/opt/homebrew/bin/glab"], nil, "/opt/homebrew/bin/glab", "1.70.0"),
        "claude": (["/Users/alex/.local/bin/claude"], "/Users/alex/.local/share/claude/versions/2.1.0", "/Users/alex/.local/bin/claude", "2.1.0"),
        "brew": (["/opt/homebrew/bin/brew"], nil, "/opt/homebrew/bin/brew", "4.6.3"),
        "ffmpeg": (["/opt/homebrew/bin/ffmpeg"], nil, "/opt/homebrew/bin/ffmpeg", "8.0"),
    ]
}
