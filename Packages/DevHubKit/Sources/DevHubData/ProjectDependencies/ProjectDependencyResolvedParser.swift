import Foundation
import DevHubDomain

enum ProjectDependencyResolvedParser {
    static func parse(_ data: Data, path: String) -> ProjectDependencyResolvedFile? {
        guard let file = try? JSONDecoder().decode(ResolvedDTO.self, from: data) else { return nil }
        guard let pins = file.pins ?? file.object?.pins else { return nil }
        return ProjectDependencyResolvedFile(path: path, format: file.version, pins: pins.compactMap(pin))
    }

    private static func pin(_ dto: PinDTO) -> ProjectDependencyPin? {
        guard let location = dto.location ?? dto.repositoryURL else { return nil }
        let kind = kind(of: dto.kind)
        return ProjectDependencyPin(
            identity: dto.identity ?? ProjectDependencyAddressPolicy.identity(of: location, kind: kind),
            name: dto.package,
            location: location,
            kind: kind,
            version: dto.state.version.flatMap(nonEmpty),
            branch: dto.state.branch.flatMap(nonEmpty),
            revision: dto.state.revision.flatMap(nonEmpty)
        )
    }

    private static func kind(of text: String?) -> ProjectDependencyPinKind {
        switch text {
        case "localSourceControl", "fileSystem": .local
        case "registry": .registry
        default: .remote
        }
    }

    private static func nonEmpty(_ value: String) -> String? {
        value.isEmpty ? nil : value
    }

    private struct ResolvedDTO: Decodable {
        let version: Int
        let pins: [PinDTO]?
        let object: ObjectDTO?
    }

    private struct ObjectDTO: Decodable {
        let pins: [PinDTO]
    }

    private struct PinDTO: Decodable {
        let identity: String?
        let package: String?
        let kind: String?
        let location: String?
        let repositoryURL: String?
        let state: StateDTO
    }

    private struct StateDTO: Decodable {
        let version: String?
        let branch: String?
        let revision: String?
    }
}
