import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AISessionRetentionPolicyTests {
    private let now = Date(timeIntervalSince1970: 100 * 86_400)

    private func folder(_ name: String, daysAgo: Double, megabytes: Int64 = 1) -> AISessionFolder {
        AISessionFolder(path: "/s/" + name, createdAt: now.addingTimeInterval(-daysAgo * 86_400), bytes: megabytes * 1024 * 1024)
    }

    @Test func foldersOlderThanTheDaysGo() {
        let folders = [folder("old", daysAgo: 15), folder("new", daysAgo: 13)]

        #expect(AISessionRetentionPolicy.foldersToRemove(folders, now: now, keepDays: 14, byteLimit: AISessionRetentionPolicy.byteLimit, keeping: []) == ["/s/old"])
    }

    @Test func aKeptFolderStaysWhenItIsOld() {
        let folders = [folder("favourite", daysAgo: 40)]

        #expect(AISessionRetentionPolicy.foldersToRemove(folders, now: now, keepDays: 14, byteLimit: AISessionRetentionPolicy.byteLimit, keeping: ["/s/favourite"]).isEmpty)
    }

    @Test func overTheSizeTheOldestGoFirst() {
        let folders = [folder("c", daysAgo: 1, megabytes: 300), folder("a", daysAgo: 3, megabytes: 300), folder("b", daysAgo: 2, megabytes: 300)]

        #expect(AISessionRetentionPolicy.foldersToRemove(folders, now: now, keepDays: 14, byteLimit: AISessionRetentionPolicy.byteLimit, keeping: []) == ["/s/a", "/s/b"])
    }

    @Test func theDefaultLimitIsFiveHundredMegabytes() {
        #expect(AISessionRetentionPolicy.byteLimit == 500 * 1024 * 1024)
    }
}
