import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct KeepAwakeCardMapperTests {
    @Test func inactive() {
        let model = KeepAwakeCardMapper.model(isActive: false, keepsDisplayOn: false)

        #expect(model.isActive == false)
        #expect(model.systemImage == "moon.zzz.fill")
        #expect(model.tint == .gray)
        #expect(model.keepsDisplayOn == false)
    }

    @Test func active() {
        let model = KeepAwakeCardMapper.model(isActive: true, keepsDisplayOn: false)

        #expect(model.isActive)
        #expect(model.systemImage == "cup.and.saucer.fill")
        #expect(model.tint == .orange)
        #expect(model.subtitle == "On until you turn it off or quit DevHub")
    }

    @Test func activeWithTheDisplayShowsADisplay() {
        let model = KeepAwakeCardMapper.model(isActive: true, keepsDisplayOn: true)

        #expect(model.systemImage == "display")
        #expect(model.tint == .orange)
        #expect(model.subtitle == "On with the display until you turn it off or quit DevHub")
        #expect(model.keepsDisplayOn)
    }

    @Test func inactiveWithTheDisplayStillSleeps() {
        let model = KeepAwakeCardMapper.model(isActive: false, keepsDisplayOn: true)

        #expect(model.systemImage == "moon.zzz.fill")
        #expect(model.subtitle == "Off. The Mac sleeps as usual")
    }

    @Test func displayNoteSaysTheLidStillSleeps() {
        #expect(KeepAwakeCardMapper.model(isActive: false, keepsDisplayOn: false).displayNote.hasSuffix("Closing the lid still puts the Mac to sleep"))
        #expect(KeepAwakeCardMapper.model(isActive: true, keepsDisplayOn: true).displayNote.hasSuffix("Closing the lid still puts the Mac to sleep"))
    }
    @Test func theChipSaysWhatAClickDoes() {
        let off = KeepAwakeCardMapper.model(isActive: false, keepsDisplayOn: false)
        let on = KeepAwakeCardMapper.model(isActive: true, keepsDisplayOn: true)

        #expect(off.chipTitle == "Keep awake")
        #expect(off.chipHint == "Off. The Mac sleeps as usual. Click to keep the Mac awake. The arrow has Keep Display On.")
        #expect(on.chipTitle == "Awake")
        #expect(on.chipHint == "On with the display until you turn it off or quit DevHub. Click to let the Mac sleep. The arrow has Keep Display On.")
    }
}
