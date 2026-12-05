---
name: data-layer
description: "The Data layer of DevHub: the Data folders, repositories behind Domain ports, ShellRunner (run and stream, the deadlock trap, never Process elsewhere), the command log and CommandKind classification behind the Output panel, GitCommandRunner and SimctlRunner, parsers with private DTOs, mocks in DevHubMocks, KeyValueStore persistence, Ports.live and Ports.mock wiring, injected file roots, parser and integration tests, streams for long work, threading and error rules. Load when a task runs git, xcrun, xcodebuild or any process, reads files or defaults, or adds or changes a repository."
---

# Data Layer

DevHubData implements the ports in `DevHubDomain/Repositories/`. Stores and views never see a Data type; they see
the port. DevHubMocks holds the mocks. Full rules: `docs/ARCHITECTURE.md` section 5 and `.claude/rules/data.md`.
Paths below are relative to `Packages/DevHubKit/Sources/`.

## Structure

```
DevHubData/
    Shell/          ShellRunner (package actor), ShellResult, ProcessStop (terminate, interrupt, terminateGroup), LineBatcher, LineCollector, CommandFormatter, ISO8601, LoginShellVariables,
                    ScriptInterpreter, ShebangParser (a script without the executable bit runs through its `#!` line, else `/bin/zsh`)
    Persistence/    UserDefaultsKeyValueStore(defaults:)
    CommandLine/    ShellCommandLineRunner(shell:chunkInterval:) (`zsh -c "<command>"` of the command line, output through
                    LogRedactor, lines in chunks through OutputChunker, Stop ends the process group; ADR 024)
    Git/            ShellGitRepository, ShellWorktreeRepository, ShellGitChangesRepository, GitCommandRunner,
                    GitCommandEncoder, GitLogQuery, GitStatusParser (`parse` for porcelain v1 -z, `checkout` for
                    porcelain v2 --branch), GitOperationReader (rebase, merge or cherry-pick from the marker files of
                    the git folder, `.git` file of a worktree followed), WorktreePorcelainParser, TrackingInfoParser,
                    MergedBranchesQuery; GitLab: GlabPullRequestRepository, GlabClient, Glab*Parser,
                    GlabGraphQLQueries, CodeHostErrorMapper
    Git/Parsers/    GitBranchHeaderParser, GitLogParser, GitCommitFilesParser, GitDiffOutputParser,
                    GitRefDecorationParser, GitReflogParser, GitStashParser, LocalBranchParser, RemoteBranchParser,
                    ReflogVisitParser
    GitHub/         GhPullRequestRepository, GhClient, GhPullRequestParser, GhCheckParser, GhDiffParser,
                    GhCreatedPullRequestParser, GhGraphQLQueries, GhUserListParser, GhTeamListParser
    CodeHost/       RoutingCodeHostRepository (picks gh or glab per remote; see `code-host`), JSONPages (the pages of
                    `gh api --paginate --slurp` and `glab api --paginate`), JobLogTail
    CircleCI/       CircleCIRepository(client:downloadsFolder:), CircleCIClient (runs with CIRCLE_NO_INTERACTIVE,
                    CIRCLE_NO_UPDATE_CHECK, CIRCLE_SPINNER_DISABLED and NO_COLOR), CircleCIJSON, CircleCIWorkflowParser,
                    CircleCIWorkflowDetailsParser (API v2 through `circleci api`), CircleCIJobStepsParser, CircleCIArtifactParser,
                    CircleCIWorkflowListParser, CircleCIRunParser, CircleCIJobOutputParser, CircleCITestResultParser,
                    CircleCIFlakyTestParser, CircleCIToolStateParser (the circleci CLI, ADR 006 and 015; see the pull-requests page)
    Redaction/      FileRedactionWordsRepository (the words of ~/.devhub/anonymity-denylist.txt for the CI diagnostics)
    Simulators/     SimctlSimulatorRepository, SimulatorAppLocation (Simulator.app or Xcode 27 Device Hub),
                    SimctlAppLaunchRepository, SimctlMessagingRepository, SimctlRunner,
                    SimctlListParser, ContainerLocator, ProfileDefaultsPlan, AppURLSchemeParser,
                    Dictionary+ChildEnvironment
    Devices/        DevicectlDeviceRepository(shell:scratch:), DevicectlRunner (--json-output through a temporary file),
                    DevicectlListParser, DevicectlLaunchParser, DevicectlAppListParser (paired iPhones and iPads; see
                    `xcode-toolchain`, "Physical devices")
    Build/          XcodeBuildRepository, BuildOutputParser, BuildStepThrottle, ProductLocator, XcodeContainer,
                    XcodeTestRepository, TestOutputParser, XcresultParser, XcresultAttachmentParser
    Logs/           SimctlAppLogRepository, AppLogParser, LogRedactor, LogCounter
    Claude/         AnthropicUsageRepository, ClaudeUsageParser, ClaudeCredentialsReader, ClaudeCredentialsParser,
                    ClaudeTranscriptSessionRepository(root:), ClaudeTranscriptParser, FileReviewPromptRepository(root:)
    Copilot/        CopilotSessionRepository(root:), CopilotSessionParser, CopilotEventScanner, WorkspaceYAMLParser,
                    GitHubCopilotUsageRepository, CopilotUsageParser, CopilotTokenReader, CopilotTokenParser
    AI/             CompositeAISessionRepository (Claude and Copilot sessions in one list),
                    ShellAITextRepository(shell:folder:home:) (one-shot `claude -p` or `copilot -p`, prompt in a temporary file),
                    FileAISessionFolderRepository(root:) (the session folders of an AI launch under `~/.devhub/sessions`;
                    every text write and every redacted copy passes `LogRedactor`; a copy over its byte limit returns nil;
                    a name cannot leave its folder and `remove` touches only folders under the root; ADR 025)
    AIActivity/     FileAIActivityRepository (actor; the live state of Claude Code and Copilot CLI sessions, ADR 028),
                    AIActivityTailReader, AIActivityFileStamp, AIActivityLineCompactor, AIActivityClaudeLineParser,
                    AIActivityCopilotLineParser, AIActivitySessionFileParser, AIActivitySessionFile,
                    AIActivityTranscriptLocator, AIActivityProcessProbing, SystemAIActivityProcessProbe (no process)
    Config/         FileConfigRepository(home:pollInterval:) (also `writePrompt` and `removePrompt` for `ai/<key>.md`),
                    ConfigFolderReader (also `ai.json` of the global layer and `ai/*.md` of each layer), ConfigWatcher,
                    ExampleConfigWriter, ShellScriptRunner
    Network/        NetworkRequestRedactor
    Network/MockServer/  NWMockServerRepository(session:) (actor, one LocalMockServer per udid), LocalMockServer
                    (NWListener on 127.0.0.1), HTTPRequestParser, MockHTTPRequest, MockHTTPResponse,
                    HTTPResponseSerializer, HTTPForwarder (URLSession, no redirects), MockExchangeHandler,
                    URLSession+MockForwarding, WebSocket/ (WebSocketTunnel, WebSocketHandshake,
                    WebSocketFrameReader, WebSocketTranscript)   (Network.framework allowed here only)
    Network/Source/      ScriptNetworkSourceRepository(scripts:), NetworkSourceLineParser
    Network/MockSets/    FileMockSetRepository(root:), MockSetFileCoder, MockRouteName
    Workspace/      ShellWorkspaceOpener, AccessibilityXcodeAttacher, XcodeDerivedDataRepository, XcodeProjectDetector,
                    PathToolLocator, SystemUserNotificationRepository, GlobalHotKey, GlobalShortcut+Carbon,
                    Notification+GlobalHotKey, PlistReader, LaunchOutput, FileManager+ModificationDate,
                    SystemScreenStateRepository, ScreenStateObserver, ScreenStateFlags (AppKit allowed here only)
    Jira/           JiraIssueRepository(shell:tools:configFile:), JiraClient, JiraIssueParser, JiraDateParser (the jira tool
                    of jira-cli with the user's own login; the token stays in the keychain or ~/.netrc, ADR 016)
    Disk/           XcodeDiskCleanupRepository(shell:home:derivedDataRoot:) (`status()` reads the volume of the home folder
                    and `pgrep -x Xcode`; `du -sck`, `rm -rf --` behind `DiskCleanupPolicy.isRemovable`, `simctl` for
                    every simulator delete and erase; ADR 020), DiskFolderScanner (the folder tables `cacheFolders` and
                    `simulatorSets`), SimctlRuntimeListParser, SimctlUnavailableDeviceParser, SimctlDeviceDataParser
    DevEnvironment/ ShellDevEnvironmentRepository (Utils → Environment, ADR 033: the terminal PATH through its own
                    LoginShellVariables, `xcode-select -p`, version runs through ScriptRunning, the `brew` calls of
                    HomebrewCommandPolicy only), DevEnvironmentFileReader (file checks under an injected root and home),
                    DevEnvironmentToolLookup, DevEnvironmentShellFileReader, DevEnvironmentShellLineParser (keeps only the
                    PATH and source lines, through LogRedactor), HomebrewListParser, HomebrewInfoParser, HomebrewOutdatedParser
    ListeningPorts/ LsofListeningPortRepository(shell:ownProcessID:timeZone:) (`lsof -nP +c0 -iTCP -sTCP:LISTEN -F`, then
                    `ps -o pid=,lstart=,command=` with `LC_ALL=C` and `lsof -a -p <pids> -d cwd -Fn` in parallel; Stop and
                    Force Stop through `kill(2)`, no process; ADR 031), ListeningPortLsofParser, ListeningPortProcessParser,
                    ListeningPortFolderParser
    ProjectDependencies/ FileProjectDependencyRepository(derivedDataFolder:) (Utils → Dependencies, ADR 034: reads files
                    only, `@concurrent`; ProjectDependencyFileFinder looks at the checkout, the folder of `xcode.container`
                    and one level down), ProjectDependencyResolvedParser (Package.resolved 1, 2, 3),
                    ProjectDependencyXcodeProjectParser (PropertyListSerialization), ProjectDependencyManifestScanner and
                    ProjectDependencySwiftText (a text scan of `.package(…)`), ProjectDependencyPodLockParser (a line reader,
                    no YAML library), ProjectDependencyPodfileScanner
    Media/          AVMediaRepository(chromes:) (GIF through AVAssetImageGenerator and CGImageDestination, MP4 through
                    AVAssetExportSession, device frames through DeviceChromeLocator, DeviceChromeParser,
                    DeviceFrameLayout and DeviceFrameRenderer, framed GIF frames through DeviceFrameOverlay, framed
                    MP4 through FramedVideoComposition; GIF frames come from the sample times of AVAssetReader;
                    no process) (AVFoundation and ImageIO allowed here only)
    Video/          FFmpegVideoCompressionRepository(shell:tools:) (ffprobe JSON through FFprobeInfoParser, ffmpeg
                    with libx264 through FFmpegArguments, progress and errors through FFmpegOutputParser, the version
                    through FFmpegVersionParser, `brew install ffmpeg` steps through HomebrewOutputParser; writes a
                    hidden partial file and renames it at the end; ADR 009)
    Updates/        FileUpdateRepository(shell:supportFolder:) (installed.json, status.json, update.log and the pid lock
                    under `<support>/update/`; `git fetch`, `merge-base --is-ancestor` and `log` in the build clone;
                    starts `Scripts/update.sh` detached through `zsh -c '… &!'`), UpdateCommitParser; ADR 014
    Assembly/       Ports+Live.swift
DevHubMocks/        Mock<Thing>Repository one per file, MockData and MockData+<Domain>.swift,
                    Persistence/InMemoryKeyValueStore, Ports+Mock.swift
```

`Ports.live(shell:)` (`DevHubData/Assembly/Ports+Live.swift`) builds every repository once and passes the real file
roots (`~/.claude/projects`, `~/.copilot/session-state`, `~/.devhub/mocks`, `~/.devhub/prompts`). `Ports.mock()` (`DevHubMocks/Ports+Mock.swift`)
builds every mock. `UseCases(ports:)` builds the use cases. `AppContainer.init()` (DevHubComposition) builds the
`ShellRunner` and the `CommandLog`.

Module rules: every Data and Mocks file imports `DevHubDomain`. Nonisolated is the module default, so no type says
`nonisolated`. Repositories, runners and parsers stay internal; `package` only on `Ports.live`,
`ShellRunner.init(recorder:)`, `UserDefaultsKeyValueStore.init(defaults:)` and `GlobalHotKey`. In Mocks, `MockData`
statics, `InMemoryKeyValueStore` and `Ports.mock` are `package`; the mock types stay internal.

## Add a repository

1. Port in `DevHubDomain/Repositories/<Thing>Repository.swift`:

```swift
package protocol DeviceRepository: Sendable {
    func list() async throws -> [Device]
    func reconnect(id: String) async throws
}
```

2. Live type in `DevHubData/<Domain>/<Technology><Thing>Repository.swift` (internal):

```swift
struct SimctlDeviceRepository: DeviceRepository {
    let simctl: SimctlRunner

    init(shell: ShellRunner) {
        simctl = SimctlRunner(shell: shell)
    }

    func list() async throws -> [Device] {
        let result = try await simctl.run(["list", "devices", "-j"], failure: DeviceError.command)
        return try DeviceListParser.parse(result.stdout)
    }
}
```

3. Parser in its own file (`DeviceListParser.swift`), pure, with a private DTO.
4. Mock in `DevHubMocks/Mock<Thing>Repository.swift` returning `MockData` and sleeping a little on actions.
5. Spy in `DevHubTestSupport/Spy<Thing>Repository.swift` (see `/testing`).
6. One field in `Ports` and its `package init`, one line each in `Ports.live(shell:)`, `Ports.mock()`, `PortSpies`
   and `Ports.spies()`. The store receives `ports.<field>` in `PresentationAssembly`.
7. Tests: a parser suite with a fixture in `Tests/DevHubDataTests/`; an integration suite when the repository runs
   git or `sh` (see below).

A repository takes what it needs in `init` (`ShellRunner`, another port, a `KeyValueStore`). No repository builds
another repository; `Ports.live` passes it in. A file root is an `init` parameter, so a test can pass a
`TemporaryDirectory`. No `.shared`.

## ShellRunner

Every process in the app goes through `ShellRunner` (`DevHubData/Shell/ShellRunner.swift`). Never `Process` in another
file (`Scripts/check-layers.sh` fails on it), never a process on the main actor. `AppContainer.init()` builds one
runner with `ShellRunner(recorder: CommandLogRecorder(log: commandLog))` and passes it to `Ports.live(shell:)`.

```swift
package actor ShellRunner {
    package init(recorder: any CommandRecording)
    nonisolated func run(_ executable: String, _ arguments: [String], cwd: String?) async throws -> ShellResult
    nonisolated func run(_ executable: String, _ arguments: [String], cwd: String?, environment: [String: String]) async throws -> ShellResult
    func stream(_ executable: String, _ arguments: [String], cwd: String?, onLine: @escaping @Sendable (String) -> Void) async throws -> Int32
    func stream(_ executable: String, _ arguments: [String], cwd: String?, environment: [String: String], onLine: @escaping @Sendable (String) -> Void) async throws -> Int32
    func stream(_ executable: String, _ arguments: [String], cwd: String?, environment: [String: String], stop: ProcessStop, onLine: …) async throws -> Int32
    func stream(_ executable: String, _ arguments: [String], cwd: String?, environment: [String: String], stop: ProcessStop, redactsOutput: Bool, onLine: …) async throws -> Int32
}
```

- Launches through `/usr/bin/env <executable>`, puts `/opt/homebrew/bin:/usr/local/bin` in front of `PATH`, merges
  the extra environment, expands `~` in `cwd`. Every process reads stdin from `/dev/null` (`FileHandle.nullDevice`), so a
  command that asks for input gets end of file instead of waiting.
- `run` throws only when the process cannot start. A non-zero exit comes back in `ShellResult.exitCode`; the caller
  decides. `ShellResult.failureMessage` is stderr, else stdout, else "Exited with code N.".
- **The deadlock trap.** Never read process output with a blocking call (`readDataToEndOfFile()`,
  `waitUntilExit()`) on the Swift concurrency pool or on a GCD queue. A concurrent GCD queue has at most 64 threads;
  when every thread waits for a stderr reader that is queued behind it, all later commands hang until a restart.
  `run` uses `ProcessOutput` (`Shell/ProcessOutput.swift`): `readabilityHandler` on both pipes and a
  `terminationHandler`, so no thread waits. `manyParallelRunsAllFinish` in `ShellRunnerIntegrationTests` guards it.
- **Streaming.** One pipe for stdout and stderr; `ProcessLines.lines(of:)` (`Shell/ProcessLines.swift`) turns the pipe into an
  `AsyncStream<String>` through `readabilityHandler`, so no cooperative thread waits on the pipe (`FileHandle.bytes.lines` did, and
  starved the store tests on a 3-core CI runner); `withTaskCancellationHandler` whose `onCancel` terminates the process (SIGTERM). With `stop: .interrupt` it sends SIGINT
  instead, for a tool that writes its result on SIGINT (`simctl io recordVideo`); such a stop is not logged as "Cancelled", and the
  caller treats it as the normal end. With `stop: .terminateGroup` it sends SIGTERM to the process group of the child (a
  `Process` child leads its own group), so a shell stops with every process it started. `redactsOutput: true` passes
  every line through `LogRedactor` before the command log and `onLine` see it. After a stream the caller runs `try Task.checkCancellation()`: a cancelled stream ends without
  throwing.
- No token in arguments. A token goes into a request header in memory and is dropped after the request.

## Command log and the Output panel

Every `run` and `stream` reports `started`, `output` (batched every 0.25 s by `LineBatcher` for streams) and
`finished` as a `CommandEvent` to the `CommandRecording` port (`DevHubDomain/Repositories/`).
`CommandLogRecorder` (DevHubPresentation `Shared/`) hops to the main queue and feeds `CommandLog`, which the Output
panel shows. `CommandLog` keeps 300 entries and 4 000 lines per entry. `CommandFormatter.displayCommand` quotes
arguments with spaces or shell characters.

`CommandKind.classify(_:_:)` (Domain) decides how an entry shows:

| Kind | Examples | Output panel |
|---|---|---|
| `read` | git `status log for-each-ref rev-parse symbolic-ref check-ref-format check-ignore reflog rev-list show-ref config diff merge-base ls-remote remote show`, `worktree list`, `stash list`, `branch` without `-d -D -m -M -u`; simctl `list get_app_container listapps bootstatus`, `spawn … read`; devicectl `list`, `device info …`, `device copy from …`; `du ps grep plutil pgrep lsof` (also by the full path `/usr/sbin/lsof`); `brew` with exactly the arguments of `HomebrewCommandPolicy.reads` (`brew outdated` is an action); `xcodebuild -showBuildSettings`; `gh` and `glab` reads (below); `osascript` without `click` | hidden unless "Show reads" (`OutputPanelState.showsReads`) |
| `action` | everything else | shown |
| `secret` | `security`, `gh auth token`, `zsh -lc` (the login shell read of `LoginShellVariables`) | "Output hidden: it contains credentials." Nothing recorded |
| `appLog` | `simctl spawn … log stream` | "App log lines are shown in the Logs tab only." Nothing recorded |

`gh` and `glab` share one rule (`codeHostKind`): a GraphQL query is a `read`, a GraphQL mutation an `action`; an
`api` call with `-X GET` is a `read`, with another method an `action`; an `api` call without a method is a `read`
unless it sends fields (`-f -F --field --raw-field --input`); the subcommands `view list checks diff status` are
reads. `gh auth token` is `secret`.

A new command that only reads belongs in the `read` list, with a line in `CommandKindTests`.

When an action fails, the store logs it to `ActivityLog` and may post `AppEvent.commandFailed`; `OutputPanelState`
opens the Output panel only when "Open When a Command Fails" is on. A failed read (for example `git status` in a
folder without a repository) is expected and stays hidden.

`ShellRunner` puts `OperationScope.current` (a Domain `@TaskLocal` UUID) into the `started` event of every command.
`ActionRunner` and `ConfigActionsStore` set it with `OperationScope.$current.withValue(id)`, so the commands of one
action form the steps of its operation card (`OperationLog`, `OperationCardMapper`). A command started from a
`Task.detached` loses the ID; a plain `Task {}` and an `AsyncThrowingStream` build closure keep it.

## Shared runners

| Helper | Use |
|---|---|
| `GitCommandRunner(shell:)` | `run(arguments, in:, environment:) -> String` throws `WorktreeError.command(failureMessage)` on a non-zero exit; `result(...)` for the raw `ShellResult` |
| `GitCommandEncoder` | the one `switch` from `GitCommand` (Domain) to arguments and environment. A new git action is a new `GitCommand` case plus one `case` here |
| `SimctlRunner(shell:)` | `run(arguments, allowingExit: [149], failure: SimulatorError.command)`; `xcrun simctl` is prepended; tolerated exit codes are explicit |
| `GhClient(shell:)`, `GlabClient(shell:)` | `gh api` and `glab api` calls (REST and GraphQL) for the code host repositories; see `code-host` |
| `PlistReader.dictionary(at:)` | plist file to `[String: Any]?` |
| `ISO8601.date(from:)` | fractional seconds first, then plain |
| `TrackingInfoParser`, `MergedBranchesQuery` | upstream, ahead and behind from `for-each-ref`, and the distance to the base branch from a fourth field `%(ahead-behind:<base>)` (git 2.41 or newer; `ShellWorktreeRepository` runs the call again without it when it fails); the set of branches merged into the base; both git repositories use them with `MergedBranchPolicy` `ShellWorktreeRepository.listing(projectPath:settings:)` also returns the keys of this map as `WorktreeListing.localBranches`, the branch names of the palette, with no extra command; `list` returns only the worktrees |
| `GitStatusParser.checkout`, `GitOperationReader` | the branch, head, upstream, ahead and behind, gone upstream (an upstream line without `branch.ab`) and the changed file count of `git status --porcelain=v2 --branch`; the operation in progress without a command. `WorktreeRepository.status(of:settings:)` uses both, plus `git rev-list --left-right --count HEAD...<base>`; the worktree list uses them in place of `git status --porcelain`, so the number of commands does not grow |

## Parsers and DTOs

A parser is a pure type in its own file: text in, values out (`SimctlListParser`, `WorktreePorcelainParser`,
`GitStatusParser`, `Git/Parsers/GitLogParser`, `BuildOutputParser`, `AppLogParser`, `GlabPullRequestParser`,
`ClaudeTranscriptParser`, `HTTPRequestParser`). A parser never reads the clock: it takes `now` or `date` as a parameter
(`ClaudeUsageParser.parse(_:plan:now:)`). A repository reads the file or runs the command and calls the parser. A `Decodable` DTO for JSON or plist
output is `private` to its parser or repository. A Domain model is never `Decodable` for an external format: map
DTO → model in the parser. A parser is checked once against the real output shown in the Output panel, then pinned with a fixture test
(`Tests/DevHubDataTests/Fixtures/<Thing>Fixture.swift`).

## Long work

A port method that runs for a long time returns a stream or takes an `onEvent` closure:

```swift
func build(_ request: BuildRequest, onEvent: @escaping @Sendable (BuildEvent) -> Void) async throws -> [String]
```

The use case (`BuildAndRunUseCase`) wraps the sequence in an `AsyncThrowingStream` with a `Task` inside and
`continuation.onTermination = { _ in task.cancel() }`, so cancelling the consuming task terminates the process.
The store consumes with `for try await event in useCase.run(request)`, then `try Task.checkCancellation()`.

## Mock server

`NWMockServerRepository: MockServerRepository` (an actor) keeps one `LocalMockServer` per simulator UDID. Each
server is an `NWListener` bound to `127.0.0.1` (`acceptLocalOnly`). It first tries a stable port for the simulator:
`MockServerPortPolicy.port(for: udid)` (Domain) hashes the UDID to a port from 49152 to 59151, so the app keeps the
same base URL after a restart of DevHub. When that port is busy, the server starts again on any free port. A second `start` for the
same UDID keeps the port and swaps the upstream, the rules and the callback; `update(udid:rules:)` swaps only the
rules; `stop` cancels the listener and every open connection. Network.framework is allowed only in
`DevHubData/Network/MockServer/` (`check-layers.sh`).

- One request per connection. `HTTPRequestParser.parse(_:)` is pure: request line, headers, body by
  `Content-Length`; `.incomplete` until the last byte; chunked bodies get 501 unless the body is the empty
  `0\r\n\r\n`. Every answer goes through `HTTPResponseSerializer` with a correct `Content-Length` and
  `Connection: close`, then the connection closes.
- `LocalMockServer` hands a WebSocket upgrade to `WebSocketTunnel` (`MockServer/WebSocket/`): an `NWConnection` to
  the upstream of the route (TLS for `https`), the handshake from `WebSocketHandshake.requestHead` (upstream `Host`
  and `Origin`, no `Sec-WebSocket-Extensions`), the raw answer passed back, then bytes both ways until one side
  closes. `WebSocketFrameReader` (pure, masks, fragments, a frame over 1 MB is counted and skipped) and
  `WebSocketTranscript` (last 500 messages) fill the response body of one exchange; the tunnel calls `onExchange`
  again with the same id (at most every 0.3 s, and at the close), so `MockServerStore.receive` upserts by id.
  An unreachable upstream answers 502. All tunnel state lives on the server queue.
- `MockExchangeHandler` handles every other request: `MockUpstream.url(forPath:)` picks the upstream (the longest
  route of the profile, else the base URL), then `MockRuleMatcher` (Domain) picks the first enabled rule. A respond rule never touches the network.
  A patch rule forwards, waits the delay, then runs `JSONPatcher` (Domain) when the body is JSON. No rule: forward.
  An upstream failure becomes 502 with a JSON error body.
- `HTTPForwarder` builds `upstream + target`, copies method, body and the app's headers (with `Authorization`,
  which the real API needs), drops `Host`, `Connection`, `Accept-Encoding`, `Content-Length` and hop-by-hop
  headers, sends `Accept-Encoding: identity`, and never follows redirects (a task delegate returns `nil`). From the
  answer it drops `Content-Encoding`, `Transfer-Encoding`, `Content-Length` and hop-by-hop headers. The session is
  injected: `URLSession.mockForwarding()` (ephemeral, no cookies, no cache) in `Ports.live`, a `URLProtocol` stub in
  tests (`StubURLProtocol` in `DevHubDataTests/Support/`).
- Every exchange becomes a `NetworkRequest` with `mockRuleID` and request headers, and goes through
  `NetworkRequestRedactor` before `onExchange` is called. The Network tab lists exchanges only.
- The launch side lives in Domain: `MockLaunchEnvironment.variables(port:variable:)` puts the server URL into
  `network.baseURLVariable`, `MockUpstreamPolicy` builds the `MockUpstream` (base URL and `routes`) from the launch
  profile. Every launch goes
  through `SimulatorRepository.launch` with the environment and arguments of a `LaunchPlan`; Data prefixes every
  key with `SIMCTL_CHILD_` (`Dictionary+ChildEnvironment`). `SimctlAppLaunchRepository` reads the installed app
  (version, identity hook in the binary, stored profile) and does the clean install.
- `FileMockSetRepository(root:)` stores `<root>/<project folder>/<set name>.json` with `JSONSerialization` (rules
  with inline JSON patch values). Respond bodies over 1 KB go to `<set>/bodies/GET_v1_settings_list.json`
  (`MockRouteName`, the UI-test fixture naming). `MockSetFileCoder` masks bodies and patch values with
  `LogRedactor` and drops credential headers before writing. A broken file throws `MockSetError.unreadable` with
  its name. Default root `~/.devhub/mocks` from `Ports.live`.
- Tests: `HTTPRequestParserTests`, `HTTPResponseSerializerTests`, `HTTPForwarderTests`, `MockExchangeHandlerTests`
  (stub session), `WebSocketFrameReaderTests`, `WebSocketHandshakeTests`, `WebSocketTranscriptTests`,
  `FileMockSetRepositoryTests` (round trip, body files, "no token on disk"), and `MockServerIntegrationTests` over
  real sockets (`RawHTTPClient` for raw requests, `WebSocketEchoServer` in `Support/` for a real WebSocket through a
  route).

## Network source script

`ScriptNetworkSourceRepository: NetworkSourceRepository` (`Network/Source/`) runs `network.sourceScript` through
`ShellScriptRunner` with no time limit and maps each line with `NetworkSourceLineParser.parse(_:id:)`: a
`@devhub {"request": …}` line becomes a redacted `NetworkRequest` with `origin: .sourceScript` (the DTO is private in
the parser; dates through `ISO8601`), `@devhub {"error": …}` and a broken request become `.error`, other lines
`.output` after `LogRedactor`. The `id` key of a line maps to a stable id from `1 << 40`, so a later line replaces
the row. `FollowNetworkSourceUseCase` (Domain) finds the script and turns a non-zero exit into
`NetworkSourceError.exited` with the last plain line.

## Tail reader

`FileAIActivityRepository` (ADR 028) follows logs that only grow, without a process and without reading a file twice:

- `AIActivityTailReader` keeps the byte offset and the `AIActivityFileStamp` (size, change time, inode) of one file.
  `read(_:)` returns `nil` when the stamp did not move, else the new full lines. A line without its end waits for the
  next read. The first read starts at the last 512 KB and drops the cut first line; a file whose inode changed, that
  got shorter, or that grew by more than the window is read again as a new file (`Chunk.restarted`), and the caller
  starts its state again.
- A line is checked on the byte level before the JSON parse: the needed `"type":"…"` keys (Claude Code) or the event
  name at the start of the line (Copilot CLI). `AIActivityLineCompactor.prepared` empties every string over 1 KB in a
  line over 64 KB, so a line with megabytes of tool output costs one byte scan.
- The repository runs its own loop in `activities()`: ticks from `AIActivityPollPolicy`, a `pause` closure with a
  tolerance (`FileAIActivityRepository.sleep` in the app, a closure without a wait in tests), no tick while
  `ScreenStateRepository` says the display sleeps or the Mac is locked, and a list only when it differs, at most once
  per second. Tests call `snapshot(full:now:)` directly over a `TemporaryDirectory` and fake the process check with
  an `AIActivityProcessProbing`.

## Persistence

`KeyValueStore` (Domain) is the only way to `UserDefaults`. `UserDefaultsKeyValueStore(defaults: .standard)` in the
app (tests pass `UserDefaults(suiteName:)`), `InMemoryKeyValueStore` (DevHubMocks) in previews and tests. Typed getters and setters plus `decode(_:forKey:)` / `encode(_:forKey:)`
(JSON). Keys are string constants next to their owner (`private enum Keys` in the store, `PreferenceKeys` for the
app-wide ones). Never change a key name: saved data would be lost.

## Rules

- Never run a command on the main actor. Data is nonisolated by module default; a type that needs state is an `actor`.
- Never `Process` outside `ShellRunner`.
- Every failure becomes a domain error with a user-facing message; raw stderr goes into the `.command(String)`
  case, trimmed. No silent `catch`: a swallowed error is a `nil` or an empty list only when the port says so.
- Secrets: a token is read for one request and dropped; `security` output is never recorded; app log lines pass
  through `LogRedactor` before they leave the repository; nothing of that is written to disk. The one place that
  writes logs to disk on purpose is the session folder of an AI launch, and it writes them only through
  `FileAISessionFolderRepository`, which masks every text file first.
- Work off the main actor: with `NonisolatedNonsendingByDefault` a nonisolated `async` function runs on the caller's
  actor. A repository that reads or writes files wraps the work in `Task.detached` (as `FileConfigRepository` and
  `FileAISessionFolderRepository` do), and a use case called from a store that must not block marks its entry point
  `@concurrent` (`StartAISessionUseCase`).
- A variable that a tool reads from the user's shell (`JIRA_API_TOKEN` in `~/.zshrc`) does not reach a menu bar app.
  `LoginShellVariables` (`Shell/`) reads named variables from `zsh -lc` that sources `~/.zshrc` with its output in
  `/dev/null`, behind a marker (`LoginShellVariablesParser`), with a timeout; after one timeout it stops trying for
  the app run. Never `zsh -i`: an interactive shell ignores SIGTERM, so the timeout could not stop it. Pass the values
  to the one process as `environment:` and drop them. `JiraClient` asks only after a login failure and remembers
  that the variables are needed (`JiraShellEnvironment`).
- Keep the mocks working: previews and `PresentationAssembly.preview()` depend on them.
- Destructive git or simctl commands run only after the inline confirmation in the row.

## Tests

- Unit tests in `Packages/DevHubKit/Tests/DevHubDataTests/<Folder>/`, mirroring `Sources/DevHubData/`.
- Parsers and encoders: fixture text in, exact values out. `GitCommandEncoder` tests pin the argument list per case.
- File-bound code (`FileMockSetRepository`, `ClaudeTranscriptSessionRepository`, `PlistReader`,
  `XcodeContainer`): build the files in a `TemporaryDirectory` and pass its URL.
- Integration suites in `DevHubDataTests/Integration/` run real processes. Name `<Type>IntegrationTests`, attribute
  `@Suite(.tags(.integration))`. `TemporaryGitRepository` (`DevHubDataTests/Support/`) builds a repository with
  `git init`, commits, branches (`feature`, `merged-branch`) and a linked worktree, and records commands with
  `SpyCommandRecorder`.

```swift
@Suite(.tags(.integration)) struct ShellWorktreeRepositoryIntegrationTests {
    @Test func listsTheMainCheckoutAndTheLinkedWorktree() async throws {
        let repo = try await TemporaryGitRepository()
        let worktrees = try await ShellWorktreeRepository(shell: repo.shell).list(projectPath: repo.path)

        #expect(worktrees.map(\.path).contains(repo.linkedPath))
    }
}
```

Run `Scripts/test.sh --filter DevHubDataTests`, or `Scripts/test.sh --skip integration` to leave out the process
suites.

## Adding an executable or a host

A new executable that DevHub starts, or a new host it connects to itself, needs the owner's consent after a risk
analysis (`.claude/rules/dependencies.md`), a line in `Scripts/allowed-tools.txt` or `Scripts/allowed-hosts.txt`, and
a row in `docs/DEPENDENCIES.md`. `Scripts/check-dependencies.sh` fails the build otherwise. `ShellRunner` sets
`TelemetryOptOutPolicy.environment` for every child process; add the opt-out variable of a new tool there.
It also removes the variables of a parent Claude Code session (`AIToolEnvironmentPolicy`: `CLAUDECODE`, `CLAUDE_PID`,
`CLAUDE_CODE_*` except login and telemetry) from every child process (ADR 027).
