import Testing
@testable import DevHubUI

@Suite struct FlowStepLookTests {
    private func step(_ state: FlowStepState, detail: String = "↑1") -> FlowStep {
        FlowStep(id: "push", title: "Push", detail: detail, systemImage: "arrow.up", tint: .blue, state: state)
    }

    @Test func doneAndCurrentKeepTheTintOfTheStep() {
        let done = FlowStepLook.look(for: step(.done))
        let current = FlowStepLook.look(for: step(.current))

        #expect(done == FlowStepLook(tint: .blue, fill: .solid, systemImage: "arrow.up", detail: "↑1", detailTint: .secondary, isMuted: false, isReached: true))
        #expect(current == FlowStepLook(tint: .blue, fill: .ring, systemImage: "arrow.up", detail: "↑1", detailTint: .blue, isMuted: false, isReached: true))
    }

    @Test func attentionIsOrangeAndFailedIsRed() {
        let attention = FlowStepLook.look(for: step(.attention))
        let failed = FlowStepLook.look(for: step(.failed))

        #expect([attention.tint, attention.detailTint] == [.orange, .orange])
        #expect([failed.tint, failed.detailTint] == [.red, .red])
        #expect(attention.fill == .solid)
        #expect(failed.fill == .solid)
    }

    @Test func idleIsGreyAndDashed() {
        let look = FlowStepLook.look(for: step(.idle, detail: "not yet"))

        #expect(look == FlowStepLook(tint: .secondary, fill: .dashed, systemImage: "arrow.up", detail: "not yet", detailTint: .secondary, isMuted: true, isReached: false))
    }

    @Test func aStepNotReadYetShowsAnEllipsisInsteadOfItsValue() {
        let look = FlowStepLook.look(for: step(.unknown, detail: "none"))

        #expect(look.systemImage == "ellipsis")
        #expect(look.detail == "…")
        #expect(look.fill == .dashed)
        #expect(look.isReached == false)
    }

    @Test func theHintNamesTheStepAndItsValue() {
        #expect(FlowStepLook.hint(for: step(.done)) == "Push: ↑1")
        #expect(FlowStepLook.hint(for: step(.done, detail: "")) == "Push")
        #expect(FlowStepLook.hint(for: step(.unknown, detail: "")) == "Push: …")
    }
}
