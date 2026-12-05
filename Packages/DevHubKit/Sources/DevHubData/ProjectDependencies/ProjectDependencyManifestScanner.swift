import Foundation
import DevHubDomain

enum ProjectDependencyManifestScanner {
    static func scan(_ text: String, path: String) -> ProjectDependencyRequirementFile {
        let code = ProjectDependencySwiftText.withoutComments(text)
        let calls = packageCalls(in: code)
        let requirements = calls.compactMap(requirement)
        let isUnderstood = requirements.count == calls.count && buildsListInCode(code) == false
        return ProjectDependencyRequirementFile(path: path, origin: .packageManifest, requirements: requirements, isUnderstood: isUnderstood)
    }

    private static func packageCalls(in code: String) -> [String] {
        var calls: [String] = []
        var rest = code[...]
        while let start = rest.range(of: ".package(") {
            guard let body = ProjectDependencySwiftText.balancedBody(rest[start.upperBound...]) else { break }
            calls.append(String(body))
            rest = rest[body.endIndex...]
        }
        return calls
    }

    private static func requirement(_ call: String) -> ProjectDependencyRequirement? {
        if let url = labeled("url", in: call) {
            return ProjectDependencyRequirement(location: url, kind: .remote, rule: rule(call))
        }
        if let path = labeled("path", in: call) {
            return ProjectDependencyRequirement(location: path, kind: .local, rule: .path(path))
        }
        if let id = labeled("id", in: call) {
            return ProjectDependencyRequirement(location: id, kind: .registry, rule: rule(call))
        }
        return nil
    }

    private static func rule(_ call: String) -> ProjectDependencyRule {
        if let range = call.firstMatch(of: #/"([^"]+)"\s*\.\.[.<]\s*"([^"]+)"/#) {
            return .range(String(range.1), String(range.2))
        }
        let forms: [(String, (String) -> ProjectDependencyRule)] = [
            (#"\.upToNextMajor\(\s*from:\s*"([^"]+)""#, { .upToNextMajor($0) }),
            (#"\.upToNextMinor\(\s*from:\s*"([^"]+)""#, { .upToNextMinor($0) }),
            (#"\.exact\(\s*"([^"]+)""#, { .exact($0) }),
            (#"\.branch\(\s*"([^"]+)""#, { .branch($0) }),
            (#"\.revision\(\s*"([^"]+)""#, { .revision($0) }),
            (#"\bfrom:\s*"([^"]+)""#, { .upToNextMajor($0) }),
            (#"\bexact:\s*"([^"]+)""#, { .exact($0) }),
            (#"\bbranch:\s*"([^"]+)""#, { .branch($0) }),
            (#"\brevision:\s*"([^"]+)""#, { .revision($0) }),
        ]
        for (pattern, make) in forms {
            if let value = firstCapture(pattern, in: call) {
                return make(value)
            }
        }
        return .any
    }

    private static func labeled(_ label: String, in call: String) -> String? {
        firstCapture(#"\b"# + label + #":\s*"([^"]+)""#, in: call)
    }

    private static func firstCapture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? Regex(pattern), let match = text.firstMatch(of: regex), match.count > 1 else { return nil }
        return match[1].substring.map(String.init)
    }

    private static func buildsListInCode(_ code: String) -> Bool {
        code.contains(#/dependencies\s*(\+=|\.append)/#) || code.contains(#/\.dependencies\s*=/#)
            || code.contains(#/\bdependencies:\s*[A-Za-z_]/#)
    }
}
