import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestDetailsChecksMapper {

    static func foldedText(for groups: [PipelineJobGroupModel], durationText: String?) -> String? {
        let jobs = groups.flatMap(\.jobs)
        guard jobs.isEmpty == false, groups.allSatisfy({ $0.status == .success }), jobs.allSatisfy(isGreen) else { return nil }
        let passed = jobs.filter { $0.status == .success }.count
        return (["\(passed) passed"] + [durationText].compactMap { $0 }).joined(separator: " · ")
    }

    static func failedJobCount(in groups: [PipelineJobGroupModel], links: [PullRequestDetailsModel.JobLink]) -> Int {
        guard groups.isEmpty == false else { return links.count }
        return groups.flatMap(\.jobs).filter { $0.status == .failed && $0.allowedToFailText == nil }.count
    }

    private static func isGreen(_ job: PipelineJobRowModel) -> Bool {
        switch job.status {
        case .success, .skipped: true
        case .failed: job.allowedToFailText != nil
        default: false
        }
    }
}
