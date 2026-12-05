import Foundation

enum ProjectDependencySwiftText {
    static func withoutComments(_ text: String) -> String {
        var result = ""
        var index = text.startIndex
        var inString = false
        while index < text.endIndex {
            let character = text[index]
            let next = text.index(after: index)
            if inString {
                result.append(character)
                if character == "\\", next < text.endIndex {
                    result.append(text[next])
                    index = text.index(after: next)
                    continue
                }
                if character == "\"" {
                    inString = false
                }
                index = next
                continue
            }
            if character == "\"" {
                inString = true
                result.append(character)
                index = next
                continue
            }
            if character == "/", next < text.endIndex, text[next] == "/" {
                index = text[index...].firstIndex(of: "\n") ?? text.endIndex
                continue
            }
            if character == "/", next < text.endIndex, text[next] == "*" {
                let rest = text[text.index(after: next)...]
                index = rest.range(of: "*/")?.upperBound ?? text.endIndex
                result.append(" ")
                continue
            }
            result.append(character)
            index = next
        }
        return result
    }

    static func balancedBody(_ text: Substring) -> Substring? {
        var depth = 1
        var inString = false
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            if inString {
                if character == "\\" {
                    index = text.index(after: index)
                } else if character == "\"" {
                    inString = false
                }
            } else if character == "\"" {
                inString = true
            } else if character == "(" {
                depth += 1
            } else if character == ")" {
                depth -= 1
                if depth == 0 {
                    return text[text.startIndex..<index]
                }
            }
            guard index < text.endIndex else { break }
            index = text.index(after: index)
        }
        return nil
    }
}
