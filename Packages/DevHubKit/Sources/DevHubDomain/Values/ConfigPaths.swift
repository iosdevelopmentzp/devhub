import Foundation

package enum ConfigPaths {
    package static let folderName = ".devhub"
    package static let subfolders = ["actions", "scripts", "tabs", aiFolder]
    package static let aiFolder = "ai"
    package static let aiFile = "ai.json"

    package static func promptFile(key: String) -> String {
        aiFolder + "/" + key + ".md"
    }

    package static func layers(projectPath: String, home: String) -> [ConfigLayerInfo] {
        let name = URL(fileURLWithPath: projectPath).lastPathComponent
        return [
            ConfigLayerInfo(layer: .global, directory: home + "/" + folderName, exists: false),
            ConfigLayerInfo(layer: .project, directory: projectPath + "/" + folderName, exists: false),
            ConfigLayerInfo(layer: .user, directory: home + "/" + folderName + "/projects/" + name, exists: false)
        ]
    }
}
