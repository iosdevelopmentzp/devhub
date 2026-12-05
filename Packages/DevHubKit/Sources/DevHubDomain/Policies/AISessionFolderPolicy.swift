import Foundation

package enum AISessionFolderPolicy {
    package static func name(date: Date, timeZone: TimeZone, touchpoint: AILaunchTouchpoint, id: String) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let stamp = String(format: "%04d-%02d-%02d-%02d%02d%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0, parts.hour ?? 0, parts.minute ?? 0, parts.second ?? 0)
        let short = String(id.lowercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
        return "\(stamp)-\(touchpoint.rawValue)-\(short)"
    }

    package static func projectFolderName(_ projectPath: String) -> String {
        let name = URL(fileURLWithPath: ProjectPath(projectPath).expanded).lastPathComponent
        return name.isEmpty ? "project" : name
    }
}
