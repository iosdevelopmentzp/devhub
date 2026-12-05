import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct HomeNoticeMapperTests {
    @Test func aCrashCanBeCopiedAndHidden() {
        let model = HomeNoticeMapper.crash("DevHub crashed 10 min. ago")

        #expect(model.text == "DevHub crashed 10 min. ago")
        #expect(model.tint == .red)
        #expect(model.actionTitle == "Copy for a Bug Report")
        #expect(model.dismissHint == "Hide this crash until the next one")
    }

    @Test func configProblemsCanBeReloadedButNotHidden() {
        let model = HomeNoticeMapper.configIssues(count: 2)

        #expect(model.text == "2 config problems")
        #expect(model.actionTitle == "Reload")
        #expect(model.dismissHint == nil)
    }

    @Test func thePreviewIsACrash() {
        #expect(HomeNoticeModel.preview.dismissHint != nil)
    }
}
