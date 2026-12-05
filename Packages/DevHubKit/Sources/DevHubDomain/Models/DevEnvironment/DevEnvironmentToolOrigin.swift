import Foundation

package enum DevEnvironmentToolOrigin: Hashable, Sendable {
    case xcode
    case commandLineTools
    case macOS
    case homebrew
    case npmGlobal
    case versionManager(String)
    case homeFolder
    case other
}
