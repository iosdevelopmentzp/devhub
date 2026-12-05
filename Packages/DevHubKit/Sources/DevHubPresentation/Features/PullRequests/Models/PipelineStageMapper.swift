import Foundation
import DevHubDomain
import DevHubUI

enum PipelineStageMapper {

    static func steps(for groups: [PipelineJobGroupModel]) -> [FlowStep] {
        guard groups.count > 1, groups.allSatisfy({ $0.title != nil }) else { return [] }
        return groups.map { group in
            FlowStep(
                id: group.id,
                title: group.title ?? "",
                detail: group.statusText,
                systemImage: group.icon,
                tint: group.tint,
                state: state(of: group.status)
            )
        }
    }

    static func failedFirst(_ groups: [PipelineJobGroupModel]) -> [PipelineJobGroupModel] {
        groups.filter { $0.status == .failed } + groups.filter { $0.status != .failed }
    }

    static func state(of status: CheckStatus) -> FlowStepState {
        switch status {
        case .success: .done
        case .failed: .failed
        case .running: .current
        case .canceled, .manual: .attention
        case .pending, .created, .preparing, .waitingForResource, .scheduled, .skipped: .idle
        case .other: .unknown
        }
    }
}
