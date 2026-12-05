import Foundation

package protocol AISessionFolderRepository: Sendable {
    func create(projectFolder: String, name: String) async throws -> String
    func write(_ text: String, named name: String, in folder: String) async throws -> Int64
    func write(lines: [String], named name: String, in folder: String) async throws -> Int64
    func copy(_ source: String, named name: String, in folder: String, redacting: Bool, byteLimit: Int64) async throws -> Int64?
    func remove(_ folders: [String]) async
    func folders() async -> [AISessionFolder]
}
