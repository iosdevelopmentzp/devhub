import Foundation
import DevHubDomain

enum RemoteBranchParser {
    static func parse(_ refs: String, remote: String) -> [RemoteBranch] {
        refs.split(separator: "\n").compactMap { line -> RemoteBranch? in
            let fields = line.split(separator: "\t", maxSplits: 5, omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 6, fields[0] != "\(remote)/HEAD", fields[0] != remote else { return nil }
            return RemoteBranch(
                name: fields[0],
                author: fields[2],
                subject: fields[5],
                commitDate: TimeInterval(fields[1]).map { Date(timeIntervalSince1970: $0) },
                tipHash: fields[3].isEmpty ? nil : fields[3],
                authorEmail: BranchOwnershipPolicy.normalized(fields[4])
            )
        }
    }
}
