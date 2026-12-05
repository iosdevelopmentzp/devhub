import Foundation

enum AIActivityLineFixture {
    static let claudePrompt = #"{"parentUuid":null,"isSidechain":false,"promptId":"p1","type":"user","message":{"role":"user","content":"run the tests"},"uuid":"u1","timestamp":"2026-12-05T08:00:00.000Z","cwd":"/Users/alex/Projects/example-app","sessionId":"s1"}"#
    static let claudePromptBlocks = #"{"parentUuid":"u0","isSidechain":false,"type":"user","message":{"role":"user","content":[{"type":"text","text":"fix ABC-123"}]},"uuid":"u1","timestamp":"2026-12-05T08:00:00.000Z"}"#
    static let claudeToolCall = #"{"parentUuid":"u1","isSidechain":false,"message":{"model":"m","id":"msg1","type":"message","role":"assistant","content":[{"type":"tool_use","id":"toolu_1","name":"Bash","input":{"command":"ls"}}],"stop_reason":"tool_use"},"type":"assistant","uuid":"a1","timestamp":"2026-12-05T08:00:05.000Z"}"#
    static let claudeQuestion = #"{"parentUuid":"u1","isSidechain":false,"message":{"model":"m","id":"msg2","type":"message","role":"assistant","content":[{"type":"tool_use","id":"toolu_2","name":"AskUserQuestion","input":{}}],"stop_reason":"tool_use"},"type":"assistant","uuid":"a2","timestamp":"2026-12-05T08:00:06.000Z"}"#
    static let claudeThinking = #"{"parentUuid":"u1","isSidechain":false,"message":{"model":"m","id":"msg1","type":"message","role":"assistant","content":[{"type":"thinking","thinking":"…"}],"stop_reason":"tool_use"},"type":"assistant","uuid":"a0","timestamp":"2026-12-05T08:00:04.000Z"}"#
    static let claudeToolResult = #"{"parentUuid":"a1","isSidechain":false,"promptId":"p1","type":"user","message":{"role":"user","content":[{"tool_use_id":"toolu_1","type":"tool_result","content":"ok"}]},"uuid":"u2","timestamp":"2026-12-05T08:00:09.000Z"}"#
    static let claudeReply = #"{"parentUuid":"u2","isSidechain":false,"message":{"model":"m","id":"msg3","type":"message","role":"assistant","content":[{"type":"text","text":"Done."}],"stop_reason":"end_turn"},"type":"assistant","uuid":"a3","timestamp":"2026-12-05T08:01:14.000Z"}"#
    static let claudeTurnDuration = #"{"parentUuid":"a3","isSidechain":false,"type":"system","subtype":"turn_duration","durationMs":75000,"messageCount":4,"timestamp":"2026-12-05T08:01:15.000Z","uuid":"s1","isMeta":false}"#
    static let claudeStopHook = #"{"parentUuid":"a3","isSidechain":false,"type":"system","subtype":"stop_hook_summary","hookCount":1,"timestamp":"2026-12-05T08:01:14.500Z","uuid":"s0"}"#
    static let claudeInterrupt = #"{"parentUuid":"a1","isSidechain":false,"type":"user","message":{"role":"user","content":[{"type":"text","text":"[Request interrupted by user for tool use]"}]},"uuid":"u3","timestamp":"2026-12-05T08:00:20.000Z"}"#
    static let claudeMeta = #"{"parentUuid":"u1","isSidechain":false,"type":"user","message":{"role":"user","content":"Caveat: local command"},"isMeta":true,"uuid":"u4","timestamp":"2026-12-05T08:00:01.000Z"}"#
    static let claudeLocalCommand = #"{"parentUuid":"u4","isSidechain":false,"type":"user","message":{"role":"user","content":"<local-command-stdout>ok</local-command-stdout>"},"uuid":"u5","timestamp":"2026-12-05T08:00:02.000Z"}"#
    static let claudeSidechain = #"{"parentUuid":"x","isSidechain":true,"type":"user","message":{"role":"user","content":"sub task"},"uuid":"u6","timestamp":"2026-12-05T08:00:03.000Z"}"#
    static let claudeAttachment = #"{"parentUuid":"a1","isSidechain":false,"attachment":{"type":"hook_success","hookName":"PreToolUse"},"type":"attachment","uuid":"t1","timestamp":"2026-12-05T08:00:05.100Z"}"#
    static let claudeTitle = #"{"type":"ai-title","aiTitle":"Run the tests","sessionId":"s1"}"#
    static let claudeNewRecord = #"{"parentUuid":"a1","type":"hologram","timestamp":"2026-12-05T08:00:05.000Z"}"#
    static let claudeWithoutTime = #"{"parentUuid":null,"isSidechain":false,"type":"user","message":{"role":"user","content":"hi"},"uuid":"u7"}"#

    static func claudeHugeToolResult(bytes: Int) -> String {
        #"{"parentUuid":"a1","isSidechain":false,"type":"user","message":{"role":"user","content":[{"tool_use_id":"toolu_1","type":"tool_result","content":"\#(String(repeating: "x", count: bytes))"}]},"toolUseResult":{"stdout":"\#(String(repeating: "y", count: bytes))"},"uuid":"u8","timestamp":"2026-12-05T08:00:09.000Z"}"#
    }

    static let copilotPrompt = #"{"type":"user.message","data":{"content":"run the tests","attachments":[]},"id":"e1","timestamp":"2026-12-05T08:00:00.000Z","parentId":null}"#
    static let copilotTurnStart = #"{"type":"assistant.turn_start","data":{"turnId":"0","interactionId":"i1"},"id":"e2","timestamp":"2026-12-05T08:00:01.000Z","parentId":"e1"}"#
    static let copilotToolMessage = #"{"type":"assistant.message","data":{"messageId":"m1","content":"","toolRequests":[{"toolCallId":"c1","name":"bash"}]},"id":"e3","timestamp":"2026-12-05T08:00:02.000Z","parentId":"e2"}"#
    static let copilotToolStart = #"{"type":"tool.execution_start","data":{"toolCallId":"c1","toolName":"bash","arguments":{"command":"ls"}},"id":"e4","timestamp":"2026-12-05T08:00:02.100Z","parentId":"e3"}"#
    static let copilotPermission = #"{"type":"permission.requested","data":{"requestId":"r1","permissionRequest":{"kind":"shell"},"promptRequest":{}},"id":"e5","timestamp":"2026-12-05T08:00:02.200Z","parentId":"e4"}"#
    static let copilotPermissionDone = #"{"type":"permission.completed","data":{"requestId":"r1","toolCallId":"c1","result":{"kind":"approved"}},"id":"e6","timestamp":"2026-12-05T08:00:05.000Z","parentId":"e5"}"#
    static let copilotToolDone = #"{"type":"tool.execution_complete","data":{"toolCallId":"c1","success":true,"result":{"content":"ok"}},"id":"e7","timestamp":"2026-12-05T08:00:06.000Z","parentId":"e6"}"#
    static let copilotStepEnd = #"{"type":"assistant.turn_end","data":{"turnId":"0"},"id":"e8","timestamp":"2026-12-05T08:00:06.100Z","parentId":"e7"}"#
    static let copilotReply = #"{"type":"assistant.message","data":{"messageId":"m2","content":"Done.","toolRequests":[]},"id":"e9","timestamp":"2026-12-05T08:01:10.000Z","parentId":"e8"}"#
    static let copilotLastStepEnd = #"{"type":"assistant.turn_end","data":{"turnId":"1"},"id":"e10","timestamp":"2026-12-05T08:01:10.100Z","parentId":"e9"}"#
    static let copilotAbort = #"{"type":"abort","data":{"reason":"user"},"id":"e11","timestamp":"2026-12-05T08:00:30.000Z","parentId":"e4"}"#
    static let copilotShutdown = #"{"type":"session.shutdown","data":{"shutdownType":"routine"},"id":"e12","timestamp":"2026-12-05T08:02:00.000Z","parentId":"e10"}"#
    static let copilotResume = #"{"type":"session.resume","data":{"eventCount":12},"id":"e13","timestamp":"2026-12-05T09:00:00.000Z","parentId":null}"#
    static let copilotModelCall = #"{"type":"model.turn_started","data":{"kind":"x"},"id":"e14","timestamp":"2026-12-05T08:00:01.000Z","parentId":"e2"}"#

    static func copilotHugeToolDone(bytes: Int) -> String {
        #"{"type":"tool.execution_complete","data":{"result":{"content":"\#(String(repeating: "x", count: bytes))"},"success":true,"toolCallId":"c1"},"id":"e15","timestamp":"2026-12-05T08:00:06.000Z","parentId":"e6"}"#
    }

    static let sessionFile = #"{"pid":4242,"sessionId":"3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21","cwd":"/Users/alex/Projects/example-app","startedAt":1796457587558,"procStart":"Sat Dec  5 07:59:46 2026","version":"2.1.337","kind":"interactive","entrypoint":"cli","name":"ABC-123 short title","nameSource":"user","updatedAt":1796461275685,"status":"waiting","waitingFor":"permission prompt","statusUpdatedAt":1796461275000}"#
    static let sessionFileWithoutStatus = #"{"pid":4242,"sessionId":"3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21","cwd":"/Users/alex/Projects/example-app","procStart":"Sat Dec  5 07:59:46 2026"}"#
    static let sessionFileOneShot = #"{"pid":4243,"sessionId":"9a8b7c6d-1111-4222-8333-444455556666","cwd":"/Users/alex/Projects/example-app","kind":"interactive","entrypoint":"sdk-cli","status":"busy"}"#
    static let sessionFileWithoutPid = #"{"sessionId":"3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21","cwd":"/Users/alex/Projects/example-app"}"#
}
