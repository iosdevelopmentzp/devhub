import Foundation
import DevHubDomain

enum DevEnvironmentToolLookup {

    static func folders(_ path: [String]) -> [String] {
        var seen: Set<String> = []
        return path.map(PathAuditPolicy.normalized).filter { $0.isEmpty == false && seen.insert($0).inserted }
    }

    static func copies(of name: String, in folders: [String], files: DevEnvironmentFileReader) -> [String] {
        var seen: Set<String> = []
        return folders
            .map { $0 + "/" + name }
            .filter(files.isExecutableFile)
            .filter { seen.insert(files.resolved($0)).inserted }
    }
}
