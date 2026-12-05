import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct FileAISessionFolderRepositoryTests {
    private let directory: TemporaryDirectory
    private let repository: FileAISessionFolderRepository

    init() throws {
        directory = try TemporaryDirectory()
        repository = FileAISessionFolderRepository(root: directory.url.appendingPathComponent("sessions", isDirectory: true))
    }

    @Test func aFolderLivesUnderTheProjectName() async throws {
        let folder = try await repository.create(projectFolder: "example-app", name: "2026-12-05-101500-buildErrors-a1b2c3")

        #expect(folder == directory.path("sessions/example-app/2026-12-05-101500-buildErrors-a1b2c3"))
        #expect(FileManager.default.fileExists(atPath: folder))
    }

    @Test func aSecretInALogIsMaskedInTheWrittenFile() async throws {
        let folder = try await repository.create(projectFolder: "example-app", name: "one")

        let bytes = try await repository.write(lines: ["GET /me", "Authorization: Bearer abc.def.ghi", "password=hunter2"], named: "build.log", in: folder)

        let text = try String(contentsOfFile: folder + "/build.log", encoding: .utf8)
        #expect(text.contains("abc.def.ghi") == false)
        #expect(text.contains("hunter2") == false)
        #expect(text.contains("GET /me"))
        #expect(bytes == Int64(text.utf8.count))
    }

    @Test func thePromptIsMaskedToo() async throws {
        let folder = try await repository.create(projectFolder: "example-app", name: "one")

        _ = try await repository.write("Use token=abc123 to log in.", named: "prompt.md", in: folder)

        #expect(try String(contentsOfFile: folder + "/prompt.md", encoding: .utf8).contains("abc123") == false)
    }

    @Test func aCopyIsMaskedWhenAskedAndSkippedOverTheLimit() async throws {
        let folder = try await repository.create(projectFolder: "example-app", name: "one")
        let report = try directory.write("token=secret-value\nframe 0", to: "reports/a.ips")
        let picture = try directory.write(String(repeating: "x", count: 100), to: "pictures/a.png")

        let copied = try await repository.copy(report.path, named: "crash.ips", in: folder, redacting: true, byteLimit: 2_000)
        let tooLarge = try await repository.copy(picture.path, named: "attachments/a.png", in: folder, redacting: false, byteLimit: 10)
        let fits = try await repository.copy(picture.path, named: "attachments/b.png", in: folder, redacting: false, byteLimit: 1_000)

        #expect(copied != nil)
        #expect(try String(contentsOfFile: folder + "/crash.ips", encoding: .utf8).contains("secret-value") == false)
        #expect(tooLarge == nil)
        #expect(FileManager.default.fileExists(atPath: folder + "/attachments/a.png") == false)
        #expect(fits == 100)
    }

    @Test func aNameCannotLeaveTheFolder() async throws {
        let folder = try await repository.create(projectFolder: "example-app", name: "one")

        await #expect(throws: CocoaError.self) {
            try await repository.write("x", named: "../../escape.txt", in: folder)
        }
    }

    @Test func foldersListTheirSizeAndRemoveTouchesOnlyTheRoot() async throws {
        let folder = try await repository.create(projectFolder: "example-app", name: "one")
        _ = try await repository.write("12345", named: "prompt.md", in: folder)
        let outside = try directory.write("keep", to: "outside/file.txt")

        let folders = await repository.folders()
        await repository.remove([folder, outside.deletingLastPathComponent().path])

        #expect(folders.map(\.path) == [folder])
        #expect(folders.first?.bytes == 5)
        #expect(FileManager.default.fileExists(atPath: folder) == false)
        #expect(FileManager.default.fileExists(atPath: outside.path))
    }
}
