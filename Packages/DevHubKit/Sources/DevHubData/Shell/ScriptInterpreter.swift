import Foundation
import DevHubDomain

enum ScriptInterpreter {
    static let fallback = "/bin/zsh"

    static func invocation(file: String, arguments: [String]) -> (executable: String, arguments: [String]) {
        guard FileManager.default.isExecutableFile(atPath: file) == false else { return (file, arguments) }
        guard let interpreter = ShebangParser.interpreter(in: head(of: file)), let executable = interpreter.first else {
            return (fallback, [file] + arguments)
        }
        return (executable, Array(interpreter.dropFirst()) + [file] + arguments)
    }

    private static func head(of file: String) -> String {
        guard let handle = FileHandle(forReadingAtPath: file) else { return "" }
        defer { try? handle.close() }
        let data = (try? handle.read(upToCount: 512)) ?? Data()
        return String(decoding: data, as: UTF8.self)
    }
}
