import Foundation

package enum BranchOwnershipPolicy {
    package static func emails(_ values: [String?]) -> Set<String> {
        Set(values.compactMap(normalized))
    }

    package static func mayBeMine(tipEmail: String?, emails: Set<String>) -> Bool {
        guard let email = normalized(tipEmail) else { return false }
        return emails.contains(email)
    }

    package static func isMine(_ commits: [BranchAuthorCommit], emails: Set<String>) -> Bool {
        let own = commits.filter { $0.isMerge == false }
        guard own.isEmpty == false else { return false }
        return own.allSatisfy { normalized($0.email).map(emails.contains) ?? false }
    }

    package static func normalized(_ email: String?) -> String? {
        guard let email else { return nil }
        let trimmed = email.trimmingCharacters(in: CharacterSet(charactersIn: "<> \t\n")).lowercased()
        return trimmed.contains("@") ? trimmed : nil
    }
}
