import Foundation
import DevHubUI

struct HomeNoticeModel: Equatable {
    var text: String
    var systemImage: String
    var tint: Tint
    var actionTitle: String
    var actionHint: String
    var dismissHint: String?

    static let preview = HomeNoticeMapper.crash("DevHub crashed 10 min. ago: EXC_BAD_ACCESS (SIGSEGV) · HomeView.body at HomeView.swift:42")
}
