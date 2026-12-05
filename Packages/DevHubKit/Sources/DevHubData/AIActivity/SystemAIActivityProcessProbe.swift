import Foundation
import DevHubDomain

struct SystemAIActivityProcessProbe: AIActivityProcessProbing {
    static let startTolerance: TimeInterval = 2

    func isRunning(_ processID: Int32, startedAt expected: Date?) -> Bool {
        guard processID > 0, kill(processID, 0) == 0 || errno == EPERM else { return false }
        guard let expected else { return true }
        guard let started = Self.startTime(of: processID) else { return false }
        return abs(started.timeIntervalSince(expected)) <= Self.startTolerance
    }

    static func startTime(of processID: Int32) -> Date? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, processID]
        guard sysctl(&name, u_int(name.count), &info, &size, nil, 0) == 0, size > 0 else { return nil }
        let start = info.kp_proc.p_un.__p_starttime
        return Date(timeIntervalSince1970: TimeInterval(start.tv_sec) + TimeInterval(start.tv_usec) / 1_000_000)
    }
}
