import Foundation
import DevHubDomain

struct ReviewThreadContext {
    var summary: PullRequestSummary
    var username: String?
    var words: CodeHostWords
}
