import Foundation
import DevHubDomain

enum KeepAwakeReasonText {
    static func chipTitle(_ reason: KeepAwakeReason) -> String {
        switch reason {
        case .manual: "Awake"
        case .build: "Awake: build"
        case .tests: "Awake: tests"
        case .aiSession: "Awake: AI session"
        }
    }

    static func assertionName(_ reason: KeepAwakeReason, keepsDisplayOn: Bool) -> String {
        let display = keepsDisplayOn ? " with the display on" : ""
        switch reason {
        case .manual: return "DevHub: Keep Mac awake\(display)"
        case .build: return "DevHub: Keep Mac awake during a build\(display)"
        case .tests: return "DevHub: Keep Mac awake during a test run\(display)"
        case .aiSession: return "DevHub: Keep Mac awake while an AI session works\(display)"
        }
    }

    static func whileText(_ reason: KeepAwakeReason) -> String {
        switch reason {
        case .manual: "until you turn it off or quit DevHub"
        case .build: "while a build runs"
        case .tests: "while tests run"
        case .aiSession: "while an AI session works"
        }
    }
}
