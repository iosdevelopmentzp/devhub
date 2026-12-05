import Foundation
import DevHubDomain

enum ProjectDependencyPodLockParser {
    static func parse(_ text: String, path: String) -> ProjectDependencyPodLock? {
        var section = ""
        var hasPods = false
        var pods: [ProjectDependencyPod] = []
        var dependencies: [ProjectDependencyPodRequirement] = []
        var specRepositories: [String: String] = [:]
        var externalSources: [String: [String: String]] = [:]
        var checkoutOptions: [String: [String: String]] = [:]
        var cocoaPodsVersion: String?
        var group = ""
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = String(raw)
            guard line.trimmingCharacters(in: .whitespaces).isEmpty == false else { continue }
            let indent = line.prefix { $0 == " " }.count
            let content = line.trimmingCharacters(in: .whitespaces)
            if indent == 0 {
                let parts = content.split(separator: ":", maxSplits: 1)
                section = String(parts.first ?? "")
                hasPods = hasPods || section == "PODS"
                if section == "COCOAPODS", parts.count > 1 {
                    cocoaPodsVersion = unquote(parts[1].trimmingCharacters(in: .whitespaces))
                }
                continue
            }
            switch section {
            case "PODS":
                guard content.hasPrefix("- ") else { continue }
                let item = requirement(content)
                if indent <= 2 {
                    pods.append(ProjectDependencyPod(name: item.name, version: item.constraint ?? "", needs: []))
                } else if pods.isEmpty == false {
                    pods[pods.count - 1].needs.append(item)
                }
            case "DEPENDENCIES":
                guard content.hasPrefix("- ") else { continue }
                dependencies.append(requirement(content))
            case "SPEC REPOS":
                if content.hasPrefix("- ") {
                    specRepositories[unquote(String(content.dropFirst(2)))] = group
                } else {
                    group = unquote(String(content.dropLast(content.hasSuffix(":") ? 1 : 0)))
                }
            case "EXTERNAL SOURCES", "CHECKOUT OPTIONS":
                if content.hasPrefix(":") {
                    let body = content.dropFirst()
                    guard let colon = body.firstIndex(of: ":") else { continue }
                    let key = ":" + body[..<colon]
                    let value = unquote(body[body.index(after: colon)...].trimmingCharacters(in: .whitespaces))
                    if section == "EXTERNAL SOURCES" {
                        externalSources[group, default: [:]][key] = value
                    } else {
                        checkoutOptions[group, default: [:]][key] = value
                    }
                } else {
                    group = unquote(String(content.dropLast(content.hasSuffix(":") ? 1 : 0)))
                }
            default:
                continue
            }
        }
        guard hasPods else { return nil }
        return ProjectDependencyPodLock(
            path: path,
            pods: pods,
            dependencies: dependencies,
            specRepositories: specRepositories,
            externalSources: externalSources,
            checkoutOptions: checkoutOptions,
            cocoaPodsVersion: cocoaPodsVersion
        )
    }

    private static func requirement(_ content: String) -> ProjectDependencyPodRequirement {
        var item = String(content.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        if item.hasSuffix(":") {
            item.removeLast()
        }
        item = unquote(item)
        guard item.hasSuffix(")"), let open = item.range(of: " (", options: .backwards) else {
            return ProjectDependencyPodRequirement(name: item, constraint: nil)
        }
        let name = String(item[..<open.lowerBound])
        let constraint = String(item[open.upperBound..<item.index(before: item.endIndex)])
        return ProjectDependencyPodRequirement(name: name, constraint: constraint)
    }

    private static func unquote(_ value: String) -> String {
        guard value.count >= 2, let first = value.first, first == value.last, first == "\"" || first == "'" else { return value }
        return String(value.dropFirst().dropLast())
    }
}
