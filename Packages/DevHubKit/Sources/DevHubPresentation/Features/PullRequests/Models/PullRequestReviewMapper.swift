import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestReviewMapper {

    static func lines(for request: PullRequestSummary, username: String?, words: CodeHostWords) -> [PullRequestReviewLineModel] {
        let answered = Set(request.approvedBy + request.changesRequestedBy)
        let waiting = request.reviewers.filter { answered.contains($0) == false }
        var lines: [PullRequestReviewLineModel] = []
        if request.approvedBy.isEmpty == false {
            lines.append(PullRequestReviewLineModel(
                id: "approved",
                title: "Approved by",
                people: request.approvedBy.map { person($0, username: username, systemImage: "checkmark.seal.fill", tint: .green, hint: "\(name($0, username: username, capitalized: true)) approved this \(words.request)") }
            ))
        }
        if request.changesRequestedBy.isEmpty == false {
            lines.append(PullRequestReviewLineModel(
                id: "changes",
                title: "Changes requested",
                people: request.changesRequestedBy.map { person($0, username: username, systemImage: "xmark.circle.fill", tint: .red, hint: "\(name($0, username: username, capitalized: true)) asked for changes before this \(words.request) can merge") }
            ))
        }
        if request.state == .opened {
            if waiting.isEmpty == false || request.requestedTeams.isEmpty == false {
                lines.append(PullRequestReviewLineModel(
                    id: "waiting",
                    title: "Waiting for",
                    people: waiting.map { person($0, username: username, systemImage: "hourglass", tint: .orange, hint: "Review requested from \(name($0, username: username)), no answer yet") }
                        + request.requestedTeams.map { PullRequestReviewLineModel.Person(id: $0, name: $0, avatarName: $0, systemImage: "person.3", tint: .orange, hint: "Review requested from the team \($0). It leaves the list once a member reviews", isTeam: true) }
                ))
            } else if request.reviewers.isEmpty, request.approvedBy.isEmpty {
                lines.append(PullRequestReviewLineModel(
                    id: "waiting",
                    title: "Reviewers",
                    people: [],
                    emptyText: "none requested"
                ))
            }
        }
        if request.assignees.isEmpty == false {
            lines.append(PullRequestReviewLineModel(
                id: "assignees",
                title: "Assigned to",
                people: request.assignees.map { person($0, username: username, systemImage: "person.fill", tint: .secondary, hint: "\(name($0, username: username, capitalized: true)) is assigned to this \(words.request)") }
            ))
        }
        return lines
    }

    private static func person(_ login: String, username: String?, systemImage: String, tint: Tint, hint: String) -> PullRequestReviewLineModel.Person {
        PullRequestReviewLineModel.Person(id: login, name: name(login, username: username), avatarName: login, systemImage: systemImage, tint: tint, hint: hint)
    }

    private static func name(_ login: String, username: String?, capitalized: Bool = false) -> String {
        guard login == username else { return login }
        return capitalized ? "You" : "you"
    }
}
