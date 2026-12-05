import Foundation
import Testing
@testable import DevHubData

@Suite struct ClipboardWriteMarksTests {
    @Test func aMarkIsTakenOnce() {
        let marks = ClipboardWriteMarks()
        marks.insert(7)

        #expect(marks.take(7))
        #expect(marks.take(7) == false)
        #expect(marks.take(8) == false)
    }
}
