import Foundation

package enum KeepAwakePolicy {
    package enum Decision: Hashable, Sendable {
        case hold(KeepAwakeReason)
        case release
    }

    package static let releaseDelay = Duration.seconds(30)

    package static func allowedReasons(_ settings: AppSettings) -> Set<KeepAwakeReason> {
        var allowed: Set<KeepAwakeReason> = [.manual]
        if settings.keepsAwakeDuringBuilds {
            allowed.insert(.build)
        }
        if settings.keepsAwakeDuringTests {
            allowed.insert(.tests)
        }
        if settings.keepsAwakeWhileAIWorks {
            allowed.insert(.aiSession)
        }
        return allowed
    }

    package static func activeReasons(isManualOn: Bool, isBuilding: Bool, isTesting: Bool, aiStates: [AIActivityState]) -> Set<KeepAwakeReason> {
        var active: Set<KeepAwakeReason> = []
        if isManualOn {
            active.insert(.manual)
        }
        if isBuilding {
            active.insert(.build)
        }
        if isTesting {
            active.insert(.tests)
        }
        if aiStates.contains(.working) {
            active.insert(.aiSession)
        }
        return active
    }

    package static func decision(active: Set<KeepAwakeReason>, allowed: Set<KeepAwakeReason>) -> Decision {
        guard let reason = KeepAwakeReason.allCases.first(where: { active.contains($0) && allowed.contains($0) }) else { return .release }
        return .hold(reason)
    }
}
