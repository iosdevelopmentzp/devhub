import Foundation
import DevHubDomain

enum AIActivitySessionFileParser {
    private struct DTO: Decodable {
        let pid: Int32?
        let sessionId: String?
        let cwd: String?
        let name: String?
        let procStart: String?
        let kind: String?
        let entrypoint: String?
        let status: String?
        let waitingFor: String?
        let statusUpdatedAt: Double?
        let updatedAt: Double?
    }

    private static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    static func parse(_ data: Data, timeZone: TimeZone) -> AIActivitySessionFile? {
        guard let dto = try? JSONDecoder().decode(DTO.self, from: data),
              let pid = dto.pid, pid > 0,
              let sessionID = dto.sessionId, sessionID.isEmpty == false,
              let folder = dto.cwd, folder.isEmpty == false else { return nil }
        let isOneShot = dto.entrypoint?.hasPrefix("sdk") == true || (dto.kind.map { $0 != "interactive" } ?? false)
        return AIActivitySessionFile(
            processID: pid,
            sessionID: sessionID,
            folder: folder,
            name: dto.name.flatMap { $0.trimmed.isEmpty ? nil : $0.trimmed },
            processStart: dto.procStart.flatMap { processStart($0, timeZone: timeZone) },
            isOneShot: isOneShot,
            report: dto.status.map { report(status: $0, waitingFor: dto.waitingFor, changedAt: dto.statusUpdatedAt) },
            updatedAt: dto.updatedAt.map(date(milliseconds:))
        )
    }

    static func processStart(_ text: String, timeZone: TimeZone) -> Date? {
        let parts = text.split(separator: " ", omittingEmptySubsequences: true)
        guard parts.count == 5,
              let month = months.firstIndex(of: String(parts[1])),
              let day = Int(parts[2]),
              let year = Int(parts[4]) else { return nil }
        let clock = parts[3].split(separator: ":").compactMap { Int($0) }
        guard clock.count == 3 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: year, month: month + 1, day: day, hour: clock[0], minute: clock[1], second: clock[2]))
    }

    private static func report(status: String, waitingFor: String?, changedAt: Double?) -> AIActivityReport {
        let mapped: AIActivityReport.Status = switch status {
        case "busy": .busy
        case "idle": .idle
        case "shell": .background
        case "waiting": .waiting
        default: .unrecognized(status)
        }
        return AIActivityReport(status: mapped, waitingFor: waitingFor, changedAt: changedAt.map(date(milliseconds:)))
    }

    private static func date(milliseconds: Double) -> Date {
        Date(timeIntervalSince1970: milliseconds / 1000)
    }
}
