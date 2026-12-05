import Foundation
import DevHubDomain

struct LsofListeningPortRepository: ListeningPortRepository {
    private static let lsof = "/usr/sbin/lsof"

    let shell: ShellRunner
    let ownProcessID: Int32
    let timeZone: TimeZone

    init(shell: ShellRunner, ownProcessID: Int32, timeZone: TimeZone) {
        self.shell = shell
        self.ownProcessID = ownProcessID
        self.timeZone = timeZone
    }

    func list() async throws -> [ListeningPort] {
        let result = try await shell.run(Self.lsof, ["-nP", "+c0", "-iTCP", "-sTCP:LISTEN", "-FpctPn"], cwd: nil)
        if result.exitCode != 0, result.stdout.trimmed.isEmpty, result.stderr.trimmed.isEmpty == false {
            throw ListeningPortError.command(result.failureMessage)
        }
        let ports = ListeningPortLsofParser.parse(result.stdout)
        let pids = Set(ports.map(\.pid)).sorted().map(String.init).joined(separator: ",")
        guard pids.isEmpty == false else { return [] }
        async let processes = processes(pids)
        async let folders = folders(pids)
        let (details, cwd) = await (processes, folders)
        return ports.map { port in
            var port = port
            port.command = details[port.pid]?.command
            port.startTime = details[port.pid]?.startTime
            port.folder = cwd[port.pid]
            return port
        }
    }

    func send(_ signal: ListeningProcessSignal, to pid: Int32) async throws {
        guard pid > 1, pid != ownProcessID else {
            throw ListeningPortError.protected("pid \(pid)")
        }
        let number = switch signal {
        case .terminate: SIGTERM
        case .kill: SIGKILL
        }
        guard kill(pid, number) != 0 else { return }
        let code = errno
        guard code != ESRCH else { return }
        throw ListeningPortError.signal(String(cString: strerror(code)))
    }

    private func processes(_ pids: String) async -> [Int32: ListeningPortProcessParser.Entry] {
        guard let result = try? await shell.run("ps", ["-o", "pid=,lstart=,command=", "-p", pids], cwd: nil, environment: ["LC_ALL": "C"]) else { return [:] }
        return ListeningPortProcessParser.parse(result.stdout, timeZone: timeZone)
    }

    private func folders(_ pids: String) async -> [Int32: String] {
        guard let result = try? await shell.run(Self.lsof, ["-a", "-p", pids, "-d", "cwd", "-Fn"], cwd: nil) else { return [:] }
        return ListeningPortFolderParser.parse(result.stdout)
    }
}
