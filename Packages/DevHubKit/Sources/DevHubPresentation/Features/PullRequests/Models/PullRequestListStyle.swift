import Foundation

enum PullRequestListStyle: String, CaseIterable {
    case detailed
    case calm
    case compact

    var title: String {
        switch self {
        case .detailed: "Detailed"
        case .calm: "Calm"
        case .compact: "Compact"
        }
    }

    var hint: String {
        switch self {
        case .detailed: "Two attention tags in colour, the other facts in grey"
        case .calm: "The tags in grey, colour only for conflicts. The state column keeps its colours"
        case .compact: "One line per request with the state column"
        }
    }
}
