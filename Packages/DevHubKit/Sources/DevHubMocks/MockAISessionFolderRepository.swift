import Foundation
import DevHubDomain

struct MockAISessionFolderRepository: AISessionFolderRepository {
    func create(projectFolder: String, name: String) async throws -> String {
        "~/.devhub/sessions/\(projectFolder)/\(name)"
    }

    func write(_ text: String, named name: String, in folder: String) async throws -> Int64 {
        Int64(text.utf8.count)
    }

    func write(lines: [String], named name: String, in folder: String) async throws -> Int64 {
        Int64(lines.reduce(0) { $0 + $1.utf8.count + 1 })
    }

    func copy(_ source: String, named name: String, in folder: String, redacting: Bool, byteLimit: Int64) async throws -> Int64? {
        48_000
    }

    func remove(_ folders: [String]) async {}

    func folders() async -> [AISessionFolder] {
        MockData.aiSessionFolders
    }
}
