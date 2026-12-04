import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct ScriptInterpreterTests {
    private let directory: TemporaryDirectory

    init() throws {
        directory = try TemporaryDirectory()
    }

    @Test func aScriptWithAShebangRunsThroughItsInterpreter() throws {
        let path = try directory.write("#!/usr/bin/env bash\necho hi\n", to: "init.sh").path

        let invocation = ScriptInterpreter.invocation(file: path, arguments: ["--fast"])

        #expect(invocation.executable == "/usr/bin/env")
        #expect(invocation.arguments == ["bash", path, "--fast"])
    }

    @Test func aScriptWithoutAShebangRunsThroughZsh() throws {
        let path = try directory.write("echo hi\n", to: "init.sh").path

        let invocation = ScriptInterpreter.invocation(file: path, arguments: ["--fast"])

        #expect(invocation.executable == "/bin/zsh")
        #expect(invocation.arguments == [path, "--fast"])
    }

    @Test func anExecutableScriptRunsItself() throws {
        let path = try directory.write("#!/bin/bash\necho hi\n", to: "init.sh").path
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path)

        let invocation = ScriptInterpreter.invocation(file: path, arguments: ["--fast"])

        #expect(invocation.executable == path)
        #expect(invocation.arguments == ["--fast"])
    }

    @Test func aMissingScriptRunsThroughZshSoZshReportsIt() {
        let path = directory.path("missing.sh")

        let invocation = ScriptInterpreter.invocation(file: path, arguments: [])

        #expect(invocation.executable == "/bin/zsh")
        #expect(invocation.arguments == [path])
    }
}
