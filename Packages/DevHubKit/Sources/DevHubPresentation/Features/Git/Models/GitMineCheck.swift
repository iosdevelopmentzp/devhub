import Foundation

struct GitMineCheck: Equatable {
    let tips: [GitBranchTip]
    let base: String
    let emails: Set<String>
}
