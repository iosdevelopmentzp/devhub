import Foundation

package enum ProjectDependencyAddressPolicy {
    package static func identity(of location: String, kind: ProjectDependencyPinKind) -> String {
        switch kind {
        case .registry:
            return location.lowercased()
        case .local, .remote:
            var last = location.trimmingCharacters(in: CharacterSet(charactersIn: "/ ")).split(whereSeparator: { $0 == "/" || $0 == ":" }).last.map(String.init) ?? location
            if last.lowercased().hasSuffix(".git") {
                last.removeLast(4)
            }
            return last.lowercased()
        }
    }

    package static func normalized(_ address: String) -> String {
        displayed(address).lowercased()
    }

    package static func webURL(of address: String) -> URL? {
        let normalized = normalized(address)
        guard normalized.contains("/"), normalized.hasPrefix("/") == false, normalized.hasPrefix(".") == false else { return nil }
        guard let host = normalized.split(separator: "/").first, host.contains(".") else { return nil }
        return URL(string: "https://" + displayed(address))
    }

    package static func displayed(_ address: String) -> String {
        var value = address.trimmingCharacters(in: .whitespaces)
        for scheme in ["https://", "http://", "ssh://", "git://", "git+ssh://"] where value.lowercased().hasPrefix(scheme) {
            value.removeFirst(scheme.count)
        }
        if let at = value.firstIndex(of: "@"), value[..<at].contains("/") == false {
            value = String(value[value.index(after: at)...])
        }
        if let colon = value.firstIndex(of: ":") {
            let rest = value[value.index(after: colon)...]
            let port = rest.prefix { $0.isNumber }
            value = String(value[..<colon]) + "/" + rest.dropFirst(port.count).drop { $0 == "/" }
        }
        while value.hasSuffix("/") {
            value.removeLast()
        }
        if value.lowercased().hasSuffix(".git") {
            value.removeLast(4)
        }
        return value
    }
}
