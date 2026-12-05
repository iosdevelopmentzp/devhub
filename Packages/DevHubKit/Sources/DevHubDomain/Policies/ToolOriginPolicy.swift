import Foundation

package enum ToolOriginPolicy {
    private static let versionManagers: [(marker: String, name: String)] = [
        ("/.nvm/", "nvm"),
        ("/.nodenv/", "nodenv"),
        ("/.volta/", "Volta"),
        ("/fnm_multishells/", "fnm"),
        ("/.fnm/", "fnm"),
        ("/.rbenv/", "rbenv"),
        ("/.rvm/", "RVM"),
        ("/.pyenv/", "pyenv"),
        ("/.asdf/", "asdf"),
        ("/mise/", "mise"),
        ("/.sdkman/", "SDKMAN"),
    ]

    private static let npmMarkers = ["/lib/node_modules/", "/.npm-global/", "/.npm-packages/"]
    private static let homebrewPrefixes = ["/opt/homebrew/", "/usr/local/Cellar/", "/usr/local/opt/", "/usr/local/Caskroom/", "/usr/local/Homebrew/"]
    private static let systemPrefixes = ["/usr/bin/", "/bin/", "/usr/sbin/", "/sbin/", "/usr/libexec/", "/System/"]

    package static func origin(of path: String, home: String) -> DevEnvironmentToolOrigin {
        if path.contains(".app/Contents/Developer/") {
            return .xcode
        }
        if path.hasPrefix("/Library/Developer/CommandLineTools/") {
            return .commandLineTools
        }
        if let manager = versionManagers.first(where: { path.contains($0.marker) }) {
            return .versionManager(manager.name)
        }
        if npmMarkers.contains(where: path.contains) {
            return .npmGlobal
        }
        if homebrewPrefixes.contains(where: path.hasPrefix) {
            return .homebrew
        }
        if systemPrefixes.contains(where: path.hasPrefix) {
            return .macOS
        }
        if home.isEmpty == false, path.hasPrefix(home.hasSuffix("/") ? home : home + "/") {
            return .homeFolder
        }
        return .other
    }
}
