import Foundation

package struct AILaunchLayerConfig: Hashable, Sendable {
    package var layer: ConfigLayer
    package var ai: AIConfig?
    package var promptFiles: [String: String]

    package init(layer: ConfigLayer, ai: AIConfig?, promptFiles: [String: String]) {
        self.layer = layer
        self.ai = ai
        self.promptFiles = promptFiles
    }
}
