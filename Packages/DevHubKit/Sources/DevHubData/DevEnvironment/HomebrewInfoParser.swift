import Foundation
import DevHubDomain

enum HomebrewInfoParser {
    private struct Info: Decodable {
        let formulae: [Formula]?
        let casks: [Cask]?
    }

    private struct Formula: Decodable {
        let name: String
        let desc: String?
    }

    private struct Cask: Decodable {
        let token: String
        let desc: String?
    }

    static func summaries(_ json: String) -> [String: String] {
        guard let info = try? JSONDecoder().decode(Info.self, from: Data(json.utf8)) else { return [:] }
        let formulae = (info.formulae ?? []).compactMap { item in item.desc.map { (item.name, $0) } }
        let casks = (info.casks ?? []).compactMap { item in item.desc.map { (item.token, $0) } }
        return Dictionary(formulae + casks) { first, _ in first }
    }
}
