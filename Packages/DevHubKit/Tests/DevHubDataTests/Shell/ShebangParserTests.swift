import Testing
@testable import DevHubData

@Suite struct ShebangParserTests {
    @Test func readsTheInterpreterOfTheFirstLine() {
        #expect(ShebangParser.interpreter(in: "#!/bin/bash\nset -e\n") == ["/bin/bash"])
    }

    @Test func keepsTheArgumentsOfTheInterpreter() {
        #expect(ShebangParser.interpreter(in: "#!/usr/bin/env bash\n") == ["/usr/bin/env", "bash"])
        #expect(ShebangParser.interpreter(in: "#! /bin/bash  -eu\t-o pipefail\n") == ["/bin/bash", "-eu", "-o", "pipefail"])
    }

    @Test func readsALineThatEndsWithCarriageReturn() {
        #expect(ShebangParser.interpreter(in: "#!/bin/bash\r\necho hi\r\n") == ["/bin/bash"])
    }

    @Test func aFileWithoutAShebangHasNoInterpreter() {
        #expect(ShebangParser.interpreter(in: "echo hi\n") == nil)
        #expect(ShebangParser.interpreter(in: "") == nil)
        #expect(ShebangParser.interpreter(in: "\n#!/bin/bash\n") == nil)
    }

    @Test func anEmptyOrRelativeInterpreterIsIgnored() {
        #expect(ShebangParser.interpreter(in: "#!\n") == nil)
        #expect(ShebangParser.interpreter(in: "#!bash\n") == nil)
    }
}
