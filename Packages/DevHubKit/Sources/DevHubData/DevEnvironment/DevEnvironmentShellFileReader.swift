import Foundation
import DevHubDomain

struct DevEnvironmentShellFileReader {
    let files: DevEnvironmentFileReader

    func read(for shell: DevEnvironmentShell) -> [DevEnvironmentShellFile] {
        let home = files.home
        let start = DevEnvironmentShellFilePolicy.startFiles(for: shell, home: home).map { shellFile($0.path, timing: $0.timing) }
        let pathLists = ([DevEnvironmentShellFilePolicy.pathList] + files.files(in: DevEnvironmentShellFilePolicy.pathFolder)).map(pathListFile)
        let others = DevEnvironmentShellFilePolicy.otherShellFiles(for: shell, home: home)
            .filter(files.exists)
            .map { shellFile($0, timing: .notRead) }
        return DevEnvironmentShellFilePolicy.resolved(start + pathLists + others, shell: shell)
    }

    private func shellFile(_ path: String, timing: DevEnvironmentShellFileTiming) -> DevEnvironmentShellFile {
        guard let text = files.text(at: path) else {
            return DevEnvironmentShellFile(path: path, exists: files.exists(path), timing: timing, lines: [])
        }
        return DevEnvironmentShellFile(path: path, exists: true, timing: timing, lines: DevEnvironmentShellLineParser.shellLines(text, home: files.home))
    }

    private func pathListFile(_ path: String) -> DevEnvironmentShellFile {
        guard let text = files.text(at: path) else {
            return DevEnvironmentShellFile(path: path, exists: files.exists(path), timing: .pathList, lines: [])
        }
        return DevEnvironmentShellFile(path: path, exists: true, timing: .pathList, lines: DevEnvironmentShellLineParser.pathListLines(text))
    }
}
