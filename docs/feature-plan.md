# Feature plan

New features that are built next to the UI redesign (`docs/ui-redesign-plan.md`). One feature is one feature for `main`: its own branch, tests, an ADR, documents, one squash commit.

Where the features come from: the owner's decisions of 2026-12-05, and the owner's answers of the same day to the questions of the first version of this plan (section 5). Some ideas came from a study of one open-source app for the menu bar. That app has a copyleft licence, so nothing of its code is copied: every feature is written from a description of the behaviour, by the rules and patterns of DevHub. This plan and the ADRs of the features do not name that app.

How to use this file: the orchestrator gives one session section 2 of `docs/ui-redesign-plan.md` ("Rules for every phase"), section 2 of this file, and the brief of one feature from section 4. Together they are the whole task.

All paths are under `Packages/DevHubKit/` when they start with `Sources/` or `Tests/`. `Features/…` means `Sources/DevHubPresentation/Features/…`, `Shared/…` and `Shell/…` mean the folders of `Sources/DevHubPresentation/`.

## 1. Features

| # | Feature | Branch | ADR | After | Wiring | New folders | Size | Session time |
|---|---|---|---|---|---|---|---|---|
| F1 | Clean `claude` run for AI text | `feat/ai-clean-run` | 027 | phase 1; the Settings line after phase 6 | no | none | small | 1.5 to 2 h |
| F2 | AI activity: data, rules, notifications | `feat/ai-activity` | 028, step 1 | phase 1; the late step after phases 3 and 4 | yes | `Models/AIActivity/`, `DevHubData/AIActivity/`, `Features/AIActivity/` | medium | 4 to 6 h |
| F3 | AI limit alerts | `feat/usage-alerts` | 029 | phase 1; the late step after phases 2 and 4 | yes, small | `Features/UsageAlerts/` | small | 1 to 1.5 h |
| F4 | AI activity on screen | `feat/ai-activity-screen` | 028, step 2 | F2 and phases 2, 3, 4, 6, 7; in `main` before phase 16 starts | yes, small | none (files with the prefix `AIActivity` in `Features/AI/`) | small | 2 to 3 h |
| F5 | Keep awake while work runs | `feat/keep-awake-auto` | 030 | F2 and phases 6, 9 | yes, small | none | small | 1.5 to 2 h |
| F6 | Ports tool in Utils | `feat/utils-ports` | 031 | phase 1; the late step after phase 6 | yes | `Models/ListeningPorts/`, `DevHubData/ListeningPorts/`, `Features/ListeningPorts/` | medium | 3 to 4 h |
| F7 | Clipboard history in Utils | `feat/utils-clipboard` | 032, step 1 | F2; the late step after phase 6 | yes | `Models/Clipboard/`, `DevHubData/Clipboard/`, `Features/Clipboard/` | large | 6 to 8 h |
| F8 | Clipboard quick paste | `feat/clipboard-quick-paste` | 032, step 2 | F7 and phases 2, 7 | yes, small | none (files with the prefix `Clipboard`) | small | 2 to 3 h |
| F9 | Environment tool in Utils | `feat/utils-environment` | 033 | phase 1; the late step after phase 6 | yes | `Models/DevEnvironment/`, `DevHubData/DevEnvironment/`, `Features/DevEnvironment/` | medium | 5 to 7 h |
| F10 | Project dependencies in Utils | `feat/utils-dependencies` | 034 | phase 1; the late step after phases 6 and 7 | yes | `Models/ProjectDependencies/`, `DevHubData/ProjectDependencies/`, `Features/ProjectDependencies/` | medium | 5 to 7 h |
| L1 | Claude and Copilot limits through the tools, without a token | — | the next free number | a later version of Claude Code; the Copilot check | — | — | — | later |
| I | The notch island, phases 19 and 19a of the redesign plan | `feat/island`, `feat/island-ai` | 026 | phase 19a after F2 | by the redesign plan | — | — | — |

Size counts the files a feature changes, tests included, as in the redesign plan: small is up to 20, medium is 20 to 50, large is more than 50. Session time is the time of one AI session without the bench and picture runs. The sum of F1 to F10 is 31 to 44 hours of session time.

L1 is not planned. The check of 2026-12-05 on Claude Code 2.1.337 gave no limit numbers (see the L1 part of section 4); the Copilot check is open. The range 027 to 034 is used up by F1 to F10 (F10 was added on 2026-12-05 and took 034), so L1 takes the next free number when its brief is written.

Row I is the feature of ADR 026. Its briefs are phases 19 and 19a of `docs/ui-redesign-plan.md`. What phase 19a needs from this plan is in section 3.

## 2. Rules for every feature

Section 2 of `docs/ui-redesign-plan.md` holds for every feature of this plan: branch and commits, files, tests, the smoothness check, pictures, documents, "Done when" and the report. This section only adds what is different for a feature.

### What is different from a screen phase

- A feature may change `DevHubDomain` and `DevHubData`. Its brief lists the files.
- A feature may add an executable only when its brief has a line under "Consents" with the owner's "yes". Without that line the rule of `.claude/rules/dependencies.md` holds.
- Every feature writes its ADR (`docs/adr/<number>-<name>.md`) in the first commit and keeps it up to date. The ADR never names another app or project.
- A new view is built from the blocks and tokens of phase 1 (`ScreenToolbar`, `SegmentedTabs`, `SectionCard`, `StatusBadge`, `CountBadge`, `FlowSteps`, `EmptyStateView`, `SkeletonRows`, `Space`, `Radius`, `Typo`, `Motion`; the skill `ui-components` lists them). `Sources/DevHubUI/` is not edited.
- New type names start with the name of the area: `AIActivity…`, `UsageAlert…`, `ListeningPort…`, `Clipboard…`, `DevEnvironment…`, `ProjectDependency…`. Three names are taken and must not be used: `Ports` (the Domain type that holds every port), `Environment` (SwiftUI), and `AISession…`, `AILaunch…`, `AIAttachment…` (phase 3a of ADR 025 uses them for new files).

### Two steps: build and late

A new port must be added to the wiring files, and only one branch at a time may edit them (redesign plan, section 1). To let a feature run next to a wiring phase, every feature has two steps.

1. **Build step.** The feature works only in its own new files and in the files that its brief gives to it alone. It may start as soon as the "After" column allows. Models, policies, the repository, the mock, the spy, the store, the mappers, the views with their previews and every test are done here. A store test builds its store by hand from the spies. The feature is not reachable from the UI yet.
2. **Late step.** The lines in shared files: the wiring files, `NotificationKind` and `NotificationKindText`, `UtilityID` and `UtilityContent`, a line of a Settings section, a line of `AppWindows`. The brief lists them. The session reports `ready for the late step` and waits. The orchestrator names the moment. Then the session brings `main` into the branch, adds the lines, moves the store tests to `StoreHarness`, runs the build, the tests, the smoke check, the second bench run and the pictures, and reports `done`. The orchestrator squashes at once.

A late step takes 20 to 40 minutes. Two late steps never run at the same time, and none runs while a wiring phase of the redesign runs.

A line in a file that is not a wiring file (a Settings section, `UsageStore`) needs no wiring window. It needs only that the phase that owns the file is in `main`.

`Scripts/allowed-tools.txt`, `docs/DEPENDENCIES.md` and `CHANGELOG.md` are changed in the build step, because the build check needs them. They are lists of lines; a conflict there is solved when `main` is brought into the branch.

### Late step windows

The wiring order of the redesign is 1, 3, 3a, 7, 8, 14, 15, 16. The windows are the gaps between these phases.

| Window | Opens when | Cost |
|---|---|---|
| W1 | phases 2, 3 and 4 are in `main`: between phases 3 and 3a, or after phase 3a and before phase 7 | every late step here delays phase 3a or phase 7 by 20 to 40 minutes. The owner accepted about one hour for F2 and F3 (2026-12-05) |
| W2 | phase 7 is in `main`, before phase 8 starts | delays phase 8; only for a late step that is ready and short |
| W3 | phase 8 is in `main`, before phase 15 starts | no cost: phase 16 waits for phase 13 in any case. The wide window |
| W4 | between phases 14 and 15 | no cost |
| W5 | phases 14 and 15 are in `main`, before phase 16 starts | delays phase 16 |
| W6 | after phase 16 | no cost |

### Responsiveness

The rule of `AGENTS.md` (UI) and ADR 022 D14 holds. Every brief has a part "Off the main thread" that says what runs where, how often, and when it stops. For every feature:

- A read of a file, a parse, a process and a timer live in a repository (an actor or a `@concurrent` function). The store on the main actor gets ready values, at most once per second, and only when the value changed.
- A timer has a tolerance of about 20 % of its interval.
- A list keeps its row models in the store and builds them again only when the data changes. A `body` builds no model.
- A text that shows passing time ("4 min") uses a SwiftUI time style or a model that changes once per minute. No timer per row.
- The bench is put off until the performance stage (redesign plan, section 2, "Smoothness check"; owner decision of 2026-12-05). Until then the check is the rules above and the check by hand that the brief names. When the stage starts: the bench of section 2 of the redesign plan, and the check by hand that the brief names. The report has one line about it.

The baseline bench of a `main` commit may be shared: when two features start from the same commit, the orchestrator may give the second one the numbers of the first.

## 3. Schedule

State on 2026-12-05: phases 1 and 1a are in `main`, and ADR 025 is accepted. Wave 2 (phases 2 to 6, then 3a) runs. Phase 3 holds the wiring files.

| When | Redesign | Build steps that may run | Late steps |
|---|---|---|---|
| Wave 2, now | 2, 3, 4, 5, 6, then 3a | F1, F2, F3; then F6 | F1: its Settings line as soon as phase 6 is in `main` |
| W1 | — (3a before or after) | — | F2, then F3 |
| Wave 3 | 7 (5 and 6 may still run) | F7 (after F2), F9, F10; F6 when not done | none with wiring |
| W2 | — | — | F6 when it waited and is ready |
| Wave 4 | 8, then 9, 10, 11, 12 | F4, F8; F10 when not done | — |
| W3 | — | — | F4, F6, F7, F9, F10, F8, one after another, in the order they got ready |
| Waves 5 and 6 | 13, 14, 11b, 15 | F5 (after phase 9) | W4 or W5: F5; a feature that missed W3 |
| Wave 7 | 16 | — | none: phase 16 edits `Features/AI/` and `Features/Tests/`, so F4 and F5 are in `main` before it |
| after 16 | 16a, 17, 18 | what is left | W6 |

What may run at the same time:

- **F1** touches no file of a phase except one Settings line. Its build step runs next to every phase.
- **F2** and **F3** work in new folders. Their build steps run next to wave 2, and next to each other.
- **F6**, **F7**, **F9** and **F10** work in new folders too. Their build steps run next to any phase and next to each other. Their late steps edit the same two files (`UtilityID`, `UtilityContent`), so they go one after another. F10 reads the active checkout, so its late step comes after phase 7.
- **F4** edits `Features/AI/` (phase 4, then phase 16), `TabItemMapper` (phases 2 and 7) and `AppWindows` (phase 3). It runs when phases 2, 3, 4, 6 and 7 are in `main`, next to phases 8 to 15, and it is in `main` before phase 16 starts.
- **F5** edits the Keep awake files of `Features/Home/` (phase 9) and two lines of `Features/Tests/TestRunsStore.swift`. It runs when phase 9 is in `main`, next to phases 10 to 15. Phase 16 edits `Features/Tests/` too, so F5 is in `main` before phase 16 starts.
- **F8** edits `Features/Palette/` (phases 2, 7, 14, 16a), `AppActions` and `AppWindows`. It runs when phase 7 is in `main` and not at the same time as phase 14 or 16a.

How many at once: every feature builds the app, runs the tests and runs the bench, and a bench needs a quiet Mac. Two feature sessions next to a redesign wave is a good limit. With two at a time the ten features take about 16 to 22 hours of wall-clock time.

The best order when only one or two sessions are free: F1, F2, F3 (wave 2), F6 and F7 (wave 3), F9, F10 and F4 (wave 4), F8 and F5 (waves 5 and 6).

### What other plans need from this one

- **The notch island (ADR 026)** is accepted, as phases 19 and 19a of the redesign plan. Phase 19a shows the AI sessions and waits for F2. It reads `AIActivityLookup`: for every live session the ID, the name, the tool, the state, the time of the last change and the folder; and it listens for `AppEvent.aiActivityChanged`. It reads no file and starts no reader of its own: the reader of F2 already runs while the panel is closed. Its item "finished its turn" needs the end of a turn of any length, so `AIActivityLookup` gives every finished turn; the 60 seconds of F2 are only the rule of the macOS notification. Its action "Open Session" brings the terminal of a session to the front. F2 and F4 do not build that action (section 6); the brief of phase 19a adds it to `AppActions` when it is not there, on the launch code of ADR 025 D7.
- **The AI launch button (ADR 025)** is accepted, with the phases 1a (in `main`), 3a and 16a. Phase 3a is a wiring phase between phases 3 and 7, and W1 lies before or after it. Three more points depend on it:
  - F1 changes only the one-shot text runs. A session that the launch button opens in a terminal keeps the full setup of the user. F1 does not edit `Models/Config/AIConfig.swift`, which phase 3a changes.
  - F4 hides Resume for a session that is open in a terminal. "Go to the terminal of this session" is not in F4: it needs the launch decisions of ADR 025 D7 (which terminal, which window). It is a later step of ADR 028.
  - Phase 16 gives the AI row a tag and the origin text of ADR 025. F4 adds its fields to the same row model before phase 16 starts, and phase 16 builds on top.

## 4. Briefs

### F1. Clean `claude` run for AI text

**Branch** `feat/ai-clean-run`. **ADR** 027. **After** phase 1. **Wiring** no. **Size** small (about 14 files). **Session time** 1.5 to 2 hours, plus 15 minutes for the Settings line.

**Goal.** "Write with AI", "Explain" and every other run of `ai.textCommands` start `claude` without the global setup of the user: the hooks, plugins and MCP servers of the user's own Claude Code settings. The run is faster, costs fewer tokens, and no global hook adds text to the prompt. Everything that belongs to the project still loads: its `CLAUDE.md` and `AGENTS.md`, `.claude/skills`, `.claude/rules` and the project settings. A setting turns the global setup back on.

**Owner decision (2026-12-05).** "When DevHub runs `claude` in a project, the project's own `CLAUDE.md` / `AGENTS.md`, `.claude/skills`, `.claude/rules` and project settings must still load. Only the user's global hooks, plugins and MCP servers are off." The `ANTHROPIC_*` variables stay for the child `claude`. Two or three real runs of `claude -p` are allowed for the check.

**Skills.** `data-layer`, `add-use-case`.

**Files.** `Sources/DevHubDomain/Policies/AITextCommandPolicy.swift`, a new `Policies/AIToolEnvironmentPolicy.swift`, `Models/AppSettings.swift` (one field); `Sources/DevHubData/Shell/ShellRunner.swift` (the environment function only), `Sources/DevHubData/AI/ShellAITextRepository.swift`; `Features/AIText/AITextStore.swift`. Late: one row in the "AI usage" section of `Features/Settings/`.

**Do.**

1. Before the first change: find the flags that give exactly the owner's rule, and write the result into ADR 027. What `claude --help` of Claude Code 2.1 says (read on 2026-12-05):

   | Flag | Help text, in short | Use |
   |---|---|---|
   | `--setting-sources <sources>` | the setting sources to load: `user`, `project`, `local` | the candidate: `--setting-sources project,local`. The settings of the project (`.claude/settings.json`, `.claude/settings.local.json`) load with their hooks and plugins. The settings of the user (`~/.claude/settings.json`), where the global hooks and the enabled plugins live, do not |
   | `--strict-mcp-config` with `--mcp-config <file>` | only the MCP servers of the given file | with `--mcp-config .mcp.json` when the project has that file: the servers of the project stay, the servers of the user are off. Without the file: `--strict-mcp-config` alone |
   | `--no-session-persistence` | the run saves no session | a text run does not show in the AI tab, and F2 does not take it for a session |
   | `--bare` | skips hooks, plugins, the keychain and the search for `CLAUDE.md` | not used: it does not read the login of a subscription, and the project instructions would not load |
   | `--settings '{"disableAllHooks":true}'` | turns every hook off | not used: the hooks of the project would be off too |
   | `--tools ""`, `--disable-slash-commands` | no tools, no skills | not used: the skills of the project would not work |

   The help text does not answer everything, so make the allowed real runs in a project folder that has a `CLAUDE.md`, a skill in `.claude/skills`, a rule file and a project hook, on the owner's Mac with its global hooks, plugins and MCP servers. One prompt asks the tool to list the instruction files it has, the skills by name and the MCP servers by name. ADR 027 gets one table: for the old and for the new command, what loaded. The rows: the project `CLAUDE.md`, the project skills, the project rules, the project hooks, the servers of the project `.mcp.json`, the global hooks, the global plugins, the global MCP servers, the global `~/.claude/CLAUDE.md`, the global skills and rules. Also write the run time of both commands.

   Three things to settle with these runs:
   - Does `--setting-sources project,local` alone already leave out the MCP servers of the user? They are kept outside the settings files. When it does not, `--strict-mcp-config` is needed.
   - Do the global `CLAUDE.md`, the global skills and the global rules still load without the `user` source? The owner asked to turn off only hooks, plugins and MCP servers. When a flag keeps the rest, use it. When no flag does, say so in the ADR and in the Settings text (open question 3).
   - A hook of the project runs in every text run. This is what the owner asked for; write its cost in time into the ADR.

   When no set of flags gives the owner's rule, report `question` with the table before the default changes.
2. `AITextCommandPolicy`: the clean default command for Claude Code and the old one. `commands(_:usesUserSetup:hasProjectMCPConfig:)` picks one. A command from `ai.textCommands` is never changed. The Copilot CLI command stays: it has no such flags.
3. `AIToolEnvironmentPolicy`: for a child `claude` remove the variables that a parent Claude Code session leaves in the environment (`CLAUDECODE`, `CLAUDE_PID`, every `CLAUDE_CODE_*` except `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` and the login variables of the tool). Keep `ANTHROPIC_*`. Why: DevHub started from an AI session (`Scripts/run.sh`) passes the variables of that session to its child. The policy runs in both modes.
4. `AppSettings.aiTextUsesUserSetup`, default `false`. Old saved settings decode with the default.
5. `AITextStore` passes the setting. The repository in Data checks whether the folder of the run has a `.mcp.json` and tells the policy.
6. Late: the row "Use my global Claude Code setup for Write with AI and Explain" in Settings → AI usage, with one grey line: "Off: DevHub starts `claude` without your global hooks, plugins and MCP servers. The setup of the project still loads. It is faster."
7. A failed run with an old `claude` that refuses a flag shows the reason and the hint to update Claude Code or to turn the setting on.

**Tests.** `AITextCommandPolicyTests` (the clean default with and without a project MCP file; the old default with the setting on; a config command stays as it is; the tool name). `AIToolEnvironmentPolicyTests` (what is removed, what stays, other tools are not changed). The `ShellRunner.environment` test for `claude`. `AITextStoreTests` (the setting reaches the command). The `AppSettings` codec with old data.

**Off the main thread.** Nothing new. The run already goes through `ShellRunner.stream`; the file check for `.mcp.json` is in the repository. The check: the run time in the report, old command against new.

**Pictures.** `settings` with the new row.

**Documents.** ADR 027 with the table of point 1; `docs/features/settings.md`, `pull-requests.md` (Write with AI and Explain); `docs/DEPENDENCIES.md` (the `claude` row: what a text run loads); `docs/extensions.md` (the note at `ai.textCommands`); a decision in `docs/STATUS.md`; `CHANGELOG.md`.

**Consents.** No new executable. The real runs of `claude -p` are allowed (owner, 2026-12-05).

### F2. AI activity: data, rules, notifications

**Branch** `feat/ai-activity`. **ADR** 028, step 1. **After** phase 1; the late step in W1 (phases 3 and 4 in `main`). **Wiring** yes. **Size** medium (about 45 files with the tests). **Session time** 4 to 6 hours, plus 30 to 40 minutes for the late step.

**Goal.** DevHub knows the live state of every Claude Code and Copilot CLI session on this Mac: it works, it needs a permission, it asked a question, it finished. A macOS notification comes at once when a session needs the user, and when a turn that took longer than one minute ends. No other tool is tracked. No screen changes in this feature; F4 shows the state.

**Skills.** `data-layer`, `add-use-case`, `testing`.

**Folders.** New: `Sources/DevHubDomain/Models/AIActivity/`, the policies `AIActivityPolicy`, `AIActivityNoticePolicy`, `AIActivityPollPolicy`, the ports `AIActivityRepository` and `ScreenStateRepository`; `Sources/DevHubData/AIActivity/`; `Sources/DevHubData/Workspace/SystemScreenStateRepository.swift`; the mocks and spies of the two ports; `Features/AIActivity/` (the store); `Shared/AIActivityLookup.swift`. Late: the wiring files, `Models/NotificationKind.swift`, `Features/Notifications/Models/NotificationKindText.swift`, `Shared/NotificationSymbol.swift`, one start line in `Shell/AppWindows.swift`, one hidden field in `AppSettings`.

**Do.**

1. Before the first change: look at the real files of this Mac, read-only, and write the facts into ADR 028. Found on 2026-12-05 (Claude Code 2.1):
   - `~/.claude/sessions/<pid>.json` has `pid`, `procStart`, `sessionId`, `cwd`, `name`, `status` (`busy` and `idle` were seen), `statusUpdatedAt`, `updatedAt`.
   - A transcript `~/.claude/projects/<folder>/<session id>.jsonl` has `user` and `assistant` records (`message.stop_reason` is `tool_use` or `end_turn`), and `system` records with the subtype `turn_duration` at the end of a turn.
   - `~/.copilot/session-state/<id>/events.jsonl` has `user.message`, `assistant.turn_start`, `assistant.turn_end`, `permission.requested`, `permission.completed`, `session.task_complete`, `session.shutdown`.
   - Open: what a Claude Code session file and transcript show while a permission prompt or a question is open. Watch one session in both cases.
   None of these formats is documented. A field that is missing gives the state `unknown`, never a crash and never a wrong notification.
2. Domain: `AIActivity` (session id, name, provider, folder, state, start of the turn, time of the last change) and `AIActivityState`: `working`, `needsPermission`, `needsAnswer`, `finished`, `idle`, `unknown`. `AIActivityPolicy` turns the facts of the files into a state: a session whose process is gone is never `working`; a turn without a new record for 10 minutes and without a live process is closed.
3. The state "needs the user". Copilot CLI: `permission.requested` without `permission.completed`. Claude Code: the explicit value of step 1 when there is one. When the files do not say it, the fallback rule is: the last record is a tool call, no record followed for 15 seconds, and the session is alive. The fallback can be late or wrong for a long tool run, so its notification says "may wait for you". DevHub adds no hook to Claude Code: the owner decided on 2026-12-05 that the guess after 15 seconds of silence is enough.
4. `AIActivityNoticePolicy`: "finished" only for a turn of 60 seconds or longer; "needs you" at once, once per turn; nothing for what was already so at the first read after the start of DevHub; after a pause, at most three notifications and then one summary line.
5. Data: `FileAIActivityRepository` (an actor) with injected roots. It reads the session files and the tail of the logs of hot sessions from a saved byte offset. A file that was replaced or got shorter is read from the start. Before the JSON parse a line is checked on the byte level for the keys the parser needs, because a line with tool output can have many megabytes. No process is started: `ShellRunner` is not needed. A process is checked with `kill(pid, 0)` and its start time. A one-shot run that DevHub starts itself (F1, Explain) is not a session: the session file has the fields `kind` and `entrypoint`; find in step 1 the values of a run without a terminal and leave such runs out.
6. `ScreenStateRepository` with `SystemScreenStateRepository` in `DevHubData/Workspace/` (AppKit): a stream of `active`, `displayAsleep`, `locked` from the notifications of `NSWorkspace` and the lock notifications of macOS. F7 uses it too.
7. `AIActivityStore` in `Features/AIActivity/`: it holds the list, logs to `ActivityLog`, calls `Notifier.notify(.aiSessions, …)` with a click target that opens the AI tab, and posts `AppEvent.aiActivityChanged` when the count of working or waiting sessions changes. Other features read it through `AIActivityLookup`.
8. A notification kind "AI sessions" with its switch in Settings → Notifications (the list is built from `NotificationKind.allCases`, so no view of Settings is edited). It follows the rule of the other kinds: it posts while the panel is closed or DevHub is not the active app. So no "needs you" notification comes while the DevHub window is in front (owner decision of 2026-12-05).
9. The mock has one working session and one that needs a permission, in the sample vocabulary.

**Tests.** Parser tests with fixtures written by hand in the sample vocabulary (the shapes of step 1, a line that is cut, an unknown record, a huge line). `AIActivityPolicyTests` as a table (start, tool call, end of turn, dead process, silence, permission asked and answered). `AIActivityNoticePolicyTests` (59 and 60 seconds; once per turn; nothing at the first read; the summary). `AIActivityPollPolicyTests` (the interval for each case below). The tail reader over a `TemporaryDirectory` (append, replace, cut, delete). An integration suite over temporary roots. `AIActivityStoreTests` over the spies (equal lists give no update; the event; the notification). The spies and the mocks.

**Off the main thread.** The repository actor does every read and parse. Intervals, with 20 % tolerance: 2 seconds while a session is busy or its files changed in the last 30 minutes; 15 seconds otherwise; no read while the display sleeps or the Mac is locked, and one full read on wake. It keeps running while the panel is closed, because the notification is the point. A tick is a `stat` per watched file; a file is read only when its size or change time moved. The store gets a new list at most once per second and only when it differs. The check: with three working sessions, `sample` of DevHub for 10 seconds shows no file read on the main thread, and the CPU use in Activity Monitor stays near zero; the bench does not change.

**Pictures.** None: no screen changes. The notification text is checked with `Scripts/run.sh`.

**Documents.** ADR 028; `docs/features/ai.md` (what is read, the states, the limits), `notifications.md` and `settings.md` (the new kind); `docs/ARCHITECTURE.md` (the lookup, the two ports); the skill `data-layer` (the tail reader); a decision in `docs/STATUS.md`; `CHANGELOG.md`.

**Consents.** No new executable, host or permission. The files are in the home folder.

### F3. AI limit alerts

**Branch** `feat/usage-alerts`. **ADR** 029. **After** phase 1; the late step in W1 (phases 2 and 4 in `main`). **Wiring** yes, small. **Size** small (about 14 files). **Session time** 1 to 1.5 hours, plus 20 minutes for the late step.

**Goal.** A notification when a plan limit is close to its end, and one when that limit has refreshed. It uses the usage read that exists; no new read.

**Skills.** `add-use-case`.

**Folders.** New: `Sources/DevHubDomain/Policies/UsageAlertPolicy.swift`, `Models/UsageAlert.swift`, `Models/UsageAlertState.swift`; `Features/UsageAlerts/` (`UsageAlertStore`). Late: two lines in `Features/Usage/UsageStore.swift` (it hands every new usage value to the alert store), `PresentationAssembly`, `StoreHarness`, `NotificationKind`, `NotificationKindText`, `NotificationSymbol`.

**Do.**

1. `UsageAlertPolicy`: two steps, 80 % and 95 % of a limit. One alert per step and per window of a limit; the window is known by the limit id and its reset time. "Refreshed" comes once, and only when an alert was sent in the window that ended. A limit without a reset time gets alerts but no "refreshed". Claude and Copilot are counted apart.
2. `UsageAlertState` is `Codable` and saved through `KeyValueStore` (`usage.alerts`), so a restart does not repeat an alert.
3. `UsageAlertStore.check(claude:copilot:)` runs the policy, saves the state, logs to `ActivityLog` and calls `Notifier.notify(.usageLimits, …)`: "Claude session limit: 80 % used, resets in 2 h", "Claude session limit refreshed".
4. A notification kind "AI limits" with its switch. With "Show usage for: Off" DevHub reads no usage, so no alert comes.
5. The steps are constants in the policy. A picker in Settings is a later wish.

**Tests.** `UsageAlertPolicyTests` as a table (79 to 80; 80 to 85; 85 to 96; a jump from 50 to 97 gives one alert; a new window gives "refreshed" once; no "refreshed" without an alert; two providers; no reset time; the state after a restart). The state codec. `UsageAlertStoreTests` over the spies.

**Off the main thread.** Nothing new runs. `UsageStore` already reads every 5 minutes from app start, also while the panel is closed. The policy is one pure call per read.

**Pictures.** `settings` with the new switch.

**Documents.** ADR 029; `docs/features/ai.md` (Usage), `notifications.md`, `settings.md`; `CHANGELOG.md`.

**Consents.** None.

### F4. AI activity on screen

**Branch** `feat/ai-activity-screen`. **ADR** 028, step 2. **After** F2 and phases 2, 3, 4, 6 and 7; in `main` before phase 16 starts. **Wiring** yes, small. **Size** small (about 22 files). **Session time** 2 to 3 hours.

**Goal.** The AI tab shows which session works and which one needs the user, without a look into every terminal. The tab and the menu bar icon show that a session waits.

**Skills.** `ui-components`, `panel-window`.

**Files.** In `Features/AI/`: `AISessionsStore.swift`, `AISessionRowModel`, `AISessionRowMapper`, `AISessionSectionsMapper`, `AISessionRow`, `AISessionsToolbar`, and new files with the prefix `AIActivity`. `Shell/TabItemMapper.swift` (one mark). `Shared/StatusItemState.swift`, `Shell/StatusItemImage.swift`, one input line in `Shell/AppWindows.swift`. Two fields in `AppSettings`, two rows in Settings → AI usage. Late: `PresentationAssembly` and `StoreHarness` (the store gets `AIActivityLookup`).

**Do.**

1. A session row gets one `StatusBadge` from the state: "Working" with the live pulse and the time of the turn, "Needs permission" and "Asked a question" in orange, "Finished" for 10 minutes after the end of a turn. An idle session has no badge.
2. A section "Active" over Favorites: the sessions that need the user first, then the working ones.
3. Resume is off for a session whose process is alive, with the hint "This session is open in a terminal". A second copy of a live session must not start.
4. The toolbar count: "2 working · 1 waits".
5. The AI tab mark (ADR 022 D6 names the marks; ADR 028 adds this one): a pulse while a session works, an orange dot while one needs the user.
6. The menu bar icon: a new state with an orange dot while a session needs the user. It has the lowest rank of the dots (after a failed build and the CI dots). The hover hint of the icon is not edited: it belongs to phase 16.
7. Settings → AI usage: "Track Claude Code and Copilot CLI sessions" (on; off stops the reader of F2) and "Show a waiting AI session on the menu bar icon" (on).

**Tests.** `AISessionRowMapperTests` (one badge per state, a table; Resume off for a live session). `AISessionSectionsMapperTests` (the order of "Active"). The toolbar mapper. `TabItemMapperTests` (the mark). `StatusItemStateTests` (the rank). `AISessionsStoreTests` (the lookup; the setting stops the reader).

**Off the main thread.** The store reads values that F2 already holds. The row models are built again when the activity list changes, at most once per second, never in `body`. The time of the turn is a SwiftUI time style, so no timer and no model per second. The pulse stops when the row leaves the screen. By hand: scroll the AI list with 300 sessions while two sessions work, and compare with `main`.

**Pictures.** `ai` on the mock ports (one working, one waiting session), at 640 pt, the tab bar with the mark, `settings` with the two rows. The menu bar icon is checked with `Scripts/run.sh`.

**Documents.** ADR 028 (step log); `docs/features/ai.md`, `settings.md`; the skill `panel-window` (the icon state); `CHANGELOG.md`.

**Depends on ADR 025.** See section 3. F4 does not edit the "New" menu and does not open a terminal.

### F5. Keep awake while work runs

**Branch** `feat/keep-awake-auto`. **ADR** 030. **After** F2 and phases 6 and 9. **Wiring** yes, small. **Size** small (about 14 files). **Session time** 1.5 to 2 hours.

**Goal.** The Mac does not go to sleep while a build, a test run or an AI session works. The switch by hand stays.

**Skills.** `add-use-case`.

**Files.** New: `Sources/DevHubDomain/Policies/KeepAwakePolicy.swift`, `Models/KeepAwakeReason.swift`. Changed: `Features/Home/KeepAwakeStore.swift`, the Keep awake mapper and chip of `Features/Home/` (phase 9 made the chip), two lines in `Features/Tests/TestRunsStore.swift` (it reports the start and the end of a run), three fields in `AppSettings`, three rows in Settings → General. Late: `AppEvent` (the test run event), `PresentationAssembly`, `StoreHarness`.

**Do.**

1. `KeepAwakePolicy`: the reasons `manual`, `build`, `tests`, `aiSession`; the set of reasons that the settings allow; the result is "hold" with the first reason, or "release". An AI session counts only in the state `working`, not while it waits for the user.
2. `KeepAwakeStore` follows `buildStarted` and `buildFinished`, the new test run event and `aiActivityChanged`, and holds the same power assertion as today (`SleepPreventing`). It releases 30 seconds after the last reason ended, so two builds in a row do not flap. The delay comes from an injected clock.
3. The chip on Home names the reason: "Awake: build", "Awake: AI session", "Awake" for the switch by hand.
4. Settings → General: "Keep the Mac awake during builds", "… during test runs", "… while an AI session works". All on by default, also on battery (owner decision of 2026-12-05).
5. The display may still turn off, and a closed lid still sends the Mac to sleep: the assertion is `PreventUserIdleSystemSleep` as today. No mode for a closed lid: it needs an administrator.

**Tests.** `KeepAwakePolicyTests` as a table. `KeepAwakeStoreTests` over the spy of `SleepPreventing` (a build holds and releases after the delay; the switch by hand stays through a build; a reason that is off in Settings does nothing; an AI session that waits does not hold). The chip mapper.

**Off the main thread.** No timer and no poll. The store reacts to events, and there is one delayed task for the release.

**Pictures.** `home` with the chip during a build on the mock ports; `settings`.

**Documents.** ADR 030; `docs/features/home.md`, `settings.md`; `CHANGELOG.md`.

**Consents.** None.

### F6. Ports tool in Utils

**Branch** `feat/utils-ports`. **ADR** 031. **After** phase 1; the late step after phase 6, in W1, W2 or W3. **Wiring** yes. **Size** medium (about 32 files). **Session time** 3 to 4 hours, plus 30 minutes for the late step.

**Goal.** A tool "Ports" in Utils: which process listens on which port, to which project it belongs, and a button that stops it. It answers "the port is busy" and "which dev server still runs".

**Skills.** `add-feature`, `data-layer`, `ui-components`.

**Folders.** New: `Sources/DevHubDomain/Models/ListeningPorts/`, `Policies/ListeningPortPolicy.swift`, `Repositories/ListeningPortRepository.swift`, `UseCases/StopListeningProcessUseCase.swift`; `Sources/DevHubData/ListeningPorts/`; the mock and the spy; `Features/ListeningPorts/`. One line in `Models/CommandKind.swift` (`lsof` is a read). Late: the wiring files, `Features/Utils/UtilityID.swift`, `Features/Utils/Views/UtilityContent.swift`.

**Do.**

1. `ListeningPort`: port, protocol, address, pid, process name, full command, start time, folder of the process. `ListeningPortPolicy`: the scope of the address ("this Mac only" for a loopback address, "open to the network" for every other); the link for the browser (`http://localhost:<port>`); `canStop` (never DevHub itself, never its mock server, never a process of macOS under `/System/` or `/usr/libexec/`).
2. `LsofListeningPortRepository`: `/usr/sbin/lsof -nP -iTCP -sTCP:LISTEN` with the field output of `-F` (pin the fields with `man lsof` and fixtures); `ps -o lstart=,command= -p <pids>` for the start time and the command; one `lsof -a -p <pids> -d cwd -Fn` for the folders. All through `ShellRunner`. The flags `-nP` mean that `lsof` asks no name server.
3. `StopListeningProcessUseCase`: read the list again, check that the same pid with the same start time still listens on the port, then send SIGTERM (`kill(2)`, no executable). A process that is gone is "already stopped". "Force Stop" (SIGKILL) shows only when the process still listens three seconds after Stop.
4. The screen on `ScreenToolbar`: count · filter · Refresh. A row: the port (mono), the process name and pid, a `StatusBadge` for the scope (orange for "open to the network", with the hint "Other devices in your network can connect to this port"), a tag with the project or worktree when the folder of the process is inside one (`WorktreeLookup` and the project list), the tag "DevHub mock server" for the own ports. Hover actions and the context menu: Open in Browser, Copy Address, Copy PID, Stop… with `InlineConfirmation` ("Stop node (pid 4312)? Work that it did not save is lost.").
5. The list is read when the tool shows, on Refresh, and one second after a Stop. No timer.
6. `UtilityID.ports` with the title "Ports" and the prompt "Filter ports". The palette lists the tool by itself.

**Tests.** The parser with fixtures (IPv4, IPv6, every interface, several ports of one pid, a name with spaces). `ListeningPortPolicyTests`. `StopListeningProcessUseCaseTests` over the spies (the same process; another process on the pid; gone). `ListeningPortsStoreTests`. The row mapper (the scope badge, the project tag, no Stop for a protected process). An integration suite: a test opens a local socket and finds its own port in the list.

**Off the main thread.** Every read is a process through `ShellRunner`, so it shows in the command log as a read. Nothing polls. The check: Refresh ten times while the list scrolls.

**Pictures.** `utility.ports` on the mock ports, at 640 pt, a row with the confirmation open (a preview).

**Documents.** ADR 031; `docs/features/utils.md`; `docs/DEPENDENCIES.md` (the `lsof` row with "approved 2026-12-05"); `Scripts/allowed-tools.txt`; the skill `add-feature` when the Utils steps changed; `CHANGELOG.md`.

**Consents.** `lsof`: the owner said yes on 2026-12-05. It is a tool of macOS at `/usr/sbin/lsof`, it sends nothing, and it comes with the system, so it has no version of its own to pin. The row in `docs/DEPENDENCIES.md` records the decision and the date.

### F7. Clipboard history in Utils

**Branch** `feat/utils-clipboard`. **ADR** 032, step 1. **After** F2 (`ScreenStateRepository`); the late step after phase 6, in W3. **Wiring** yes. **Size** large (about 55 files). **Session time** 6 to 8 hours, plus 30 minutes for the late step.

**Goal.** A tool "Clipboard" in Utils: the last copied texts and images, a filter, a click that copies one again, and pinned items with a name (snippets). Passwords and tokens stay out of it.

**Skills.** `add-feature`, `data-layer`, `ui-components`.

**Folders.** New: `Sources/DevHubDomain/Models/Clipboard/`, the policies `ClipboardCapturePolicy`, `ClipboardRetentionPolicy`, the ports `ClipboardRepository` and `ClipboardHistoryRepository`; `Sources/DevHubData/Workspace/SystemClipboardRepository.swift` (AppKit stays in `Workspace/`); `Sources/DevHubData/Media/ClipboardThumbnailer.swift` (ImageIO stays in `Media/`); `Sources/DevHubData/Clipboard/` (the file store); mocks and spies; `Features/Clipboard/`. Late: the wiring files, `UtilityID`, `UtilityContent`.

**Privacy rules.** They are the centre of ADR 032. Rules 5, 6 and 7 follow the owner's decisions of 2026-12-05.

1. The history is off until the user turns it on in the tool, with one click (open question 2). The empty state says in plain words what is recorded, what is never recorded, and where it is kept.
2. A copy is skipped, and its content is not read at all, when the pasteboard has one of the marker types that password managers set: `org.nspasteboard.ConcealedType`, `org.nspasteboard.TransientType`, `org.nspasteboard.AutoGeneratedType`. This holds in every mode: such a copy is never stored, not on disk and not in memory.
3. A copy is skipped when the front app is on the ignore list. The list starts with the Passwords app and Keychain Access of macOS. The user adds an app from the list of running apps. No bundle ID of another company is written into the repository.
4. A text is skipped when it looks like a secret: `LogRedactor` would mask a part of it (a token, a key, a password). The repository in Data makes this check and gives the capture a flag; the Domain policy decides on the flag. Not `RedactionPolicy`: it also replaces every link and e-mail address, which are normal things to copy. A masked text is of no use for a paste, so the item is not kept at all. The tool shows a count: "3 copies were skipped because they looked like secrets". An image cannot be checked this way, and the explanation of the tool says so: "DevHub cannot see whether a screenshot shows a secret".
5. Limits. Texts: the plain text of a copy, and file paths; 100 KB per item; 200 items that are not pinned. Images: the PNG or TIFF data of the pasteboard, kept as PNG; 10 MB per image; 50 images that are not pinned (open question 5). A larger copy is skipped and counted. The same content again moves the old item to the top.
6. How long. On disk for 7 days by default; the choices are 1, 7 and 30 days. A switch "Keep the history in memory only": texts then live only in memory, and images in a temporary folder that DevHub empties when it quits and at the next start. Pinned items are always saved: the user chose them.
7. Where. One folder in the Application Support folder of DevHub: `history.json` (the texts and the facts of each image), `images/<id>.png`, `thumbnails/<id>.png`. Folder mode 0700, file mode 0600, left out of backups, each file written in one step. The retention rule runs at start and with every save, and it removes the files of an item with the item. The files are not encrypted (the owner accepted this): a key in the keychain would ask for the login password after every update, because an ad-hoc signature changes with each build. ADR 032 says so, and the tool says "Other apps of your account can read these files".
8. The content of an item never goes into `ActivityLog`, the command log, the Output panel, a notification, the support bundle or `UserDefaults`. `KeyValueStore` holds only the settings of the tool (`utils.clipboard.*`).
9. "Pause" stops the recording until the user turns it on again. "Clear…" removes the items that are not pinned, from memory and from the files.

**Do.**

1. `ClipboardCapturePolicy` (keep or skip with a reason) and `ClipboardRetentionPolicy` (count, age, size, the same content again), both pure, with separate limits for texts and images.
2. `SystemClipboardRepository`: a stream of captures. One timer on a background queue reads `changeCount` once per second. On a change it reads the types first; the text or the image data only when no marker type is there; then the front app. The size of an image is checked from the length of its data before anything is decoded. Check the thread rule of `NSPasteboard` in Apple's documentation: when a call needs the main thread, only that one call hops there.
3. `ClipboardThumbnailer` in `DevHubData/Media/`: a thumbnail of 256 pixels on the long side with ImageIO, made once when the image is captured, without a full decode of the image.
4. `FileClipboardHistoryRepository` with injected roots (the permanent folder and the temporary one): load, save (at most once in two seconds), clear, the image and thumbnail files. A file that cannot be read gives an empty history and one failure line in `ActivityLog`. A file in the folders that no item names is removed at start.
5. `ClipboardStore`: the items, pause, clear, pin with a name, delete, copy. A copy from the history writes through the repository (the text, or the PNG data of the image) and moves the item to the top.
6. The screen on `ScreenToolbar`: count · a `StatusBadge` "Recording" or "Paused" that is also the switch · `SegmentedTabs(.track)` All / Text / Images · filter · Clear… (confirms inline) · a menu with the keep time, the memory switch and the ignore list. Sections: Pinned, then the history by day. A text row: two lines of the text (mono), then the source app, the time and the size in grey. An image row: the thumbnail (48 pt), "1280 × 720 · 340 KB", the source app and the time. A click copies and shows a toast. Hover actions: Copy, Pin or Unpin, Delete. A pinned row shows its name first.
7. Snippets are pinned items with a name, nothing more. No text expansion while typing: it would need a watch on every key press. A command with inputs is a `copy` action of a custom tab (`docs/customization.md`).

**Tests.** `ClipboardCapturePolicyTests` as a table (each marker type for a text and for an image, an ignored app, too large, empty, a secret, the same content again). `ClipboardRetentionPolicyTests` (count and age for texts and for images, pinned items stay). The file repository over a `TemporaryDirectory` (file modes, a broken file, clear, the files of a removed item are gone, a file without an item is removed, the memory mode writes nothing into the permanent folder). `ClipboardThumbnailer` on an image made in the test (the size of the result). `ClipboardStoreTests` over the spies (off at first; pause; pin; copy without a second item). The row mapper for both kinds. An integration suite for `SystemClipboardRepository` on a private named pasteboard, never on the general one.

**Off the main thread.** The timer, the read of the pasteboard, the secret check, the PNG data, the thumbnail and every file write run in the repositories. The timer runs only while the history is on and not paused, and it stops while the display sleeps or the Mac is locked (`ScreenStateRepository`). It keeps running while the panel is closed: copies happen in other apps. The store gets one small value per copy, never the image data. A row loads only its thumbnail file, off the main thread, and keeps it in a small memory cache; the full image is read only for a copy. The row models are built when the list changes, and the list is lazy. The check: history on, Mac idle for 10 minutes, the CPU time of DevHub in Activity Monitor does not grow in a way that can be seen; `sample` shows no pasteboard or image work on the main thread; copy a screenshot of 10 MB while a list scrolls and the scroll does not stop; the bench does not change.

**Pictures.** `utility.clipboard` off (the explanation), on with pinned, text and image rows on the mock ports, at 640 pt.

**Documents.** ADR 032 (the privacy rules, the owner's decisions, what was rejected: encryption, text expansion, a direct paste); `docs/features/utils.md`; `docs/DEPENDENCIES.md` (nothing leaves the Mac; where the files are); `docs/ARCHITECTURE.md` (the two ports, the thumbnail helper in `Media/`); a decision in `docs/STATUS.md`; `CHANGELOG.md`.

**Consents.** No executable, no host, no macOS permission.

### F8. Clipboard quick paste

**Branch** `feat/clipboard-quick-paste`. **ADR** 032, step 2. **After** F7 and phases 2 and 7; not at the same time as phase 14 or 16a. **Wiring** yes, small. **Size** small (about 20 files). **Session time** 2 to 3 hours.

**Goal.** Reach a copied or pinned text from any app with the keyboard: a shortcut, a few letters, Return, ⌘V.

**Skills.** `panel-window`.

**Files.** `Sources/DevHubDomain/` (the shortcut value and one field in `AppSettings`); `Sources/DevHubData/Workspace/GlobalHotKey.swift` and `Notification+GlobalHotKey.swift` (a second shortcut with its own id); `Features/Palette/` (new files with the prefix `PaletteClipboard`, and the lines of the palette sources and mapper that add the mode and the group); `Shell/AppWindows.swift` (the shortcut and the return of the focus); one picker in Settings → General. Late: `AppActions`, `PresentationAssembly`, `StoreHarness`.

**Do.**

1. A second global shortcut, "Clipboard history": ⌃⌥V (the default, on from the start), ⇧⌘V or Off (owner decision of 2026-12-05).
2. The shortcut opens the panel or the window with the palette in clipboard mode: Pinned first, then the history, newest first. Letters filter. An image row shows its thumbnail and its size. ↩ copies the item, closes the palette and the panel, and makes the app that was in front active again. The user presses ⌘V.
3. In the usual ⌘K palette a query that starts with `;` shows the same mode, like `>` for the command line. Without the prefix the palette shows only a group "Snippets" with the pinned texts that match, at most five. History items never show in the usual search.
4. With the history off, the mode shows the empty state with "Open Clipboard".
5. No direct paste into the front app: Return copies, then the user presses ⌘V (owner decision of 2026-12-05). A direct paste would need the Accessibility permission and a key event sent to another app.

**Tests.** The palette mapper (the mode, the order, the filter, the limit of the group, nothing from the history without the prefix). The shortcut codec with old settings. The store rule of ↩ (copy, close, the event that returns the focus). `GlobalShortcut` (two shortcuts with different ids; the same keys for both are refused in Settings).

**Off the main thread.** Nothing new runs. The palette reads the items that the store already holds. A key press filters at most 200 short rows; the filter text is local state of the field.

**Pictures.** The palette in clipboard mode on the mock ports, with a query, at 640 pt. The shortcut and the return of the focus are checked with `Scripts/run.sh`.

**Documents.** ADR 032 (step log); `docs/features/palette.md`, `utils.md`, `settings.md`; the skill `panel-window` (the second shortcut); `CHANGELOG.md`.

**Consents.** None for this step.

### F9. Environment tool in Utils

**Branch** `feat/utils-environment`. **ADR** 033. **After** phase 1; the late step after phase 6, in W3. **Wiring** yes. **Size** medium (about 50 files). **Session time** 5 to 7 hours, plus 30 minutes for the late step.

**Goal.** A tool "Environment" in Utils that shows what is set up on this Mac for development and says in plain words what is wrong: where each tool is and which version, what `PATH` holds, what Homebrew installed, and which shell files change the setup.

**Why a tool in Utils and not a larger Doctor.** Doctor answers one question: can DevHub do its work. It is a short list of the tools that DevHub runs, with pass or fail, inside the Settings form. The new tool answers another question: what is on this Mac, and why does the terminal pick this tool. It has long lists, explanations, a filter and three sources of data. In Settings it would make the form two screens longer and would have no filter field. So Doctor stays as it is and gets one row, "Open Environment", like its Disk row. Both use `ToolLocating` and the same version read, so they show the same numbers.

**Skills.** `add-feature`, `data-layer`, `ui-components`.

**Folders.** New: `Sources/DevHubDomain/Models/DevEnvironment/`, the policies `PathAuditPolicy`, `ToolOriginPolicy`, `DevEnvironmentFindingPolicy`, `HomebrewCommandPolicy`, the port `DevEnvironmentRepository`; `Sources/DevHubData/DevEnvironment/` (repository, parsers); the mock and the spy; `Features/DevEnvironment/`. Late: the wiring files, `UtilityID`, `UtilityContent`, one row in the Doctor section of `Features/Settings/`.

**Do.**

1. **Two environments.** An app that starts from Finder does not read the shell files, so its `PATH` is short. The tool shows the `PATH` of the terminal (read once through `LoginShellVariables`, a login `zsh` with a limit of 10 seconds; not an interactive shell, see decision 81) and the `PATH` that DevHub has, and says which is which.
2. **Problems** (a card on top, from `DevEnvironmentFindingPolicy`). One line per finding: what is wrong, why it matters, and what to do, with a command to copy when there is one. The first list:
   - a folder of `PATH` does not exist, is there twice, is not a folder, or is an empty entry (it means "the current folder");
   - a tool is in more than one folder: which copy the terminal uses, and which copies are hidden behind it;
   - the terminal finds a tool and DevHub does not;
   - `xcode-select -p` points at the Command Line Tools and not at an Xcode, so `xcodebuild` cannot build;
   - Homebrew is missing, or its folder is not in the `PATH` of the terminal;
   - a shell file changes `PATH`, but the shell does not read that file in a new terminal window.
   No finding is an error of DevHub: the card says "Nothing to fix" when the list is empty.
3. **Tools.** A table: tool, version, path, where it comes from (Xcode, macOS, Homebrew, a global npm folder, a version manager, the home folder; `ToolOriginPolicy` decides by the path), and a note. Groups: Apple (`xcode-select -p`, `xcodebuild`, `swift`, `git`), languages (`ruby`, `node`, `python3`), package tools (`pod`, `bundle`), code hosts and AI (`gh`, `glab`, `claude`, `copilot`), other (`brew`, `ffmpeg`, `jira`, `circleci`). A tool is looked up along the `PATH` of the terminal with file checks, no `which`. The version comes from a run by the full path with a limit of 5 seconds, four at a time. When `xcode-select -p` fails, the tools under `/usr/bin` that are only a starter of the developer tools (`git`, `swift`, `python3`) are not run: a run would open the install dialog of macOS.
4. **PATH.** The folders in order with a number, a `StatusBadge` (ok, missing, twice, not a folder), the count of commands inside, and "added by `~/.zprofile`, line 3" when a shell file names the folder. One line of help on top: "PATH is the list of folders that the terminal searches for a command, from top to bottom. The first match wins."
5. **Homebrew.** The prefix, the version, "Installed by you" (name, version, one line of description), "Installed as a dependency" (folded), casks. A button "Check for Newer Versions" reads the outdated list and shows `brew upgrade <name>` to copy. DevHub never installs, upgrades or removes a package here. The section loads when its card opens.
6. **Shell files.** For the shell of the user: every start file in the order the shell reads it (for `zsh`: `/etc/zshenv`, `~/.zshenv`, `/etc/zprofile`, `~/.zprofile`, `/etc/zshrc`, `~/.zshrc`, `/etc/zlogin`, `~/.zlogin`, and `/etc/paths` with `/etc/paths.d/`), whether it exists, when the shell reads it in plain words, and only the lines that change `PATH` or load another file. Such a line passes `LogRedactor`. The rest of a file is never shown: a shell file can hold tokens. "Open in Editor" opens the file.
7. Everything is read when the tool opens and on Refresh, kept for the app run, with "read 5 min. ago" in the toolbar. No timer.
8. `UtilityID.environment`, title "Environment", prompt "Filter tools and folders".

**Homebrew commands.** `HomebrewCommandPolicy` holds the full list; a test pins it. Every call gets `HOMEBREW_NO_ANALYTICS=1` (set today), `HOMEBREW_NO_AUTO_UPDATE=1` and `HOMEBREW_NO_ENV_HINTS=1`.

| Command | Use | Network |
|---|---|---|
| `brew --prefix`, `brew --version`, `brew config` | the prefix, the version, the facts for the Problems card | no |
| `brew list --formula --versions`, `brew list --cask --versions` | what is installed | no |
| `brew leaves --installed-on-request` | "Installed by you" | no |
| `brew info --json=v2 --installed` | the descriptions | reads the formula list that is on disk; the session checks with `man brew` that `HOMEBREW_NO_AUTO_UPDATE=1` stops a download, and leaves the descriptions out when it does not |
| `brew outdated --json=v2` | "Check for Newer Versions", by the button only | yes: it may fetch the formula list from formulae.brew.sh and the taps from GitHub. This is the only call of the tool that uses the network |
| never: `install` (except the `ffmpeg` button that exists), `upgrade`, `update`, `uninstall`, `cleanup`, `tap`, `services`, `doctor` | — | — |

**Tests.** `PathAuditPolicyTests` as a table (missing, twice, empty, not a folder, the order). `ToolOriginPolicyTests`. `DevEnvironmentFindingPolicyTests` (one case per finding of point 2, and the empty list). `HomebrewCommandPolicyTests` (the list, the variables, no changing command). Parsers with fixtures: the `brew` JSON and version lists, the lines of a shell file (a `PATH` line, `path+=`, a `source` line, a line with a token that is masked or left out). The repository over a `TemporaryDirectory` for the shell files and the folder checks. `DevEnvironmentStoreTests` over the spies (the Homebrew section loads late; Refresh; a failed login shell read shows a notice and the `PATH` of DevHub). The row mappers.

**Off the main thread.** Every file check, file read and process runs in the repository or through `ShellRunner`. The sections load apart, so the screen shows the tools while Homebrew still reads. Nothing polls and nothing runs while the tool is not on screen. The check: open the tool on a Mac with 150 Homebrew packages and scroll while it loads.

**Pictures.** `utility.environment` on the mock ports with two findings, each section, at 640 pt; `settings` with the Doctor row.

**Documents.** ADR 033 (the two environments, the findings, the Homebrew list, why not Doctor); `docs/features/utils.md`, `settings.md`; `docs/DEPENDENCIES.md` (the `brew` row, the new tools); `Scripts/allowed-tools.txt`; `CHANGELOG.md`.

**Consents.** The owner said yes to both on 2026-12-05. The rows in `docs/DEPENDENCIES.md` record the decision and the date.

1. New executables that DevHub runs only with a version argument: `swift`, `ruby`, `node`, `pod`, `bundle`. `swift` comes with Xcode, `ruby` with macOS or Homebrew, `node`, `pod` and `bundle` from the user's own install. A version print sends nothing and reads no project file. They cannot be pinned: the tool reports the version that is installed. DevHub never runs them with another argument.
2. A wider use of `brew`: until now it was allowed only for `brew install ffmpeg`. The table above is the full new list: the read-only commands, and `brew outdated --json=v2` by the button. Never `upgrade`, `update`, `uninstall`, `cleanup`, `tap` or `services`.

### F10. Project dependencies in Utils

**Branch** `feat/utils-dependencies`. **ADR** 034. **After** phase 1; the late step after phases 6 and 7, in W3 or later. **Wiring** yes. **Size** medium (about 50 files). **Session time** 5 to 7 hours, plus 30 minutes for the late step.

**Goal.** A tool "Dependencies" in Utils (owner request of 2026-12-05) that shows the packages of the current project, for Swift Package Manager and for CocoaPods: a tree with versions, what the project asks for itself and what comes through another package, where each package comes from, and what is wrong (two versions, two sources, a lock file that is out of date).

**Skills.** `add-feature`, `data-layer`, `ui-components`.

**Folders.** New: `Sources/DevHubDomain/Models/ProjectDependencies/`, the policies `ProjectDependencyGraphPolicy` and `ProjectDependencyFindingPolicy`, the value `SemanticVersion`, the port `ProjectDependencyRepository`; `Sources/DevHubData/ProjectDependencies/` (the repository and the parsers); the mock and the spy; `Features/ProjectDependencies/`. Late: the wiring files, `UtilityID`, `UtilityContent`.

**What is read.** Only files of the active checkout, with pure parsers and fixtures. The first version runs no tool.

| File | Gives |
|---|---|
| `Package.resolved`, formats 1, 2 and 3: at the root, in `<name>.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/`, in `<name>.xcworkspace/xcshareddata/swiftpm/` | every resolved Swift package: identity, source (a git address, a registry, a local path), version, branch or revision |
| `project.pbxproj` | the packages that the Xcode project asks for itself (`XCRemoteSwiftPackageReference`, `XCLocalSwiftPackageReference`) with their rule: from a version, exact, a branch, a revision, a path |
| `Package.swift` of the project, for a package project | the direct packages, by a text scan of the `.package(…)` calls. The file is Swift code, so a manifest that builds its list in code is not understood; the tool then says "direct or transitive: not known" |
| `Package.swift` of each package in the checkouts on disk (`SourcePackages/checkouts/` in the DerivedData folder of the project, `.build/checkouts/`) | which package needs which, by the same scan, only when the checkouts exist |
| `Podfile.lock` | every pod with its version and its own dependencies (`PODS`), the direct pods with their rule (`DEPENDENCIES`), the source of each (`SPEC REPOS`, `EXTERNAL SOURCES`, `CHECKOUT OPTIONS`), the CocoaPods version |
| `Pods/Manifest.lock` | whether the installed pods match the lock file |
| `Podfile` | the targets and the pods each target names, by a text scan of `target` and `pod`. The file is Ruby code, so this part is a best effort |

`Podfile.lock` is YAML of one fixed shape: a small reader for this shape, like `WorkspaceYAMLParser`, and no YAML library. `project.pbxproj` is a property list in the old text format, which `PropertyListSerialization` reads.

**Do.**

1. Domain: `ProjectDependency` (name, manager, version, rule, source, and "direct", "transitive" or "not known"), `ProjectDependencySource` (a git address with a tag, a branch or a revision; a registry; a spec repository; a local path), `ProjectDependencyGraph` (the packages, the "needs" links, and whether the links are known for a manager), `ProjectDependencyFinding`.
2. `ProjectDependencyGraphPolicy`: direct and transitive, the depth, and the paths from the project to a package ("used by").
3. `ProjectDependencyFindingPolicy`. The first list:
   - the same library comes through Swift packages and through CocoaPods;
   - the same repository under two addresses (ssh and https, with and without `.git`), or in two versions in two `Package.resolved` files of the checkout;
   - a package follows a branch or a bare revision: "the code can change with each resolve";
   - `Pods/Manifest.lock` differs from `Podfile.lock`: "Run `pod install`", with the name of the build error it causes ("The sandbox is not in sync with the Podfile.lock");
   - the project asks for packages but has no `Package.resolved`;
   - a local path that does not exist;
   - the version of a pod does not fit the rule of another pod that needs it.
4. `FileProjectDependencyRepository.snapshot(checkout:)`: finds the files (the top level, the Xcode container of the project config, one level down), reads and parses them.
5. The screen on `ScreenToolbar`: the counts ("14 packages · 6 direct") · `SegmentedTabs(.track)` Tree / List · the manager (All, Swift packages, CocoaPods) · filter · Refresh. A "Problems" card on top with the findings. Tree: the direct packages on the top level; a row opens to the packages it needs; a package under several parents has the mark "also under 3". When the links of a manager are not known, its packages are a flat list in two groups, Direct and Transitive. List: every package once, by name, with "used by".
6. A row: the name (`Typo.rowTitle`), the version (mono), one `StatusBadge` (direct or transitive), the source as grey text (the host and path of a git address, "tag 1.2.3", "branch main", "local ../Shared"), an attention tag for a finding. Hover actions and the context menu: Copy Name and Version, Copy Address, Open Repository (the git address as a web link), Show in Finder for a local path or a checkout on disk. A selected package shows a details card: the rule, the resolved version, the revision, the files that name it, and the paths from the project to it.
7. A project without these files shows an `EmptyStateView` that names the files the tool looks for.
8. The tool reads when it shows, on Refresh, and after a change of the project, the active checkout or the branch while it is on screen.
9. `UtilityID.dependencies`, title "Dependencies", prompt "Filter packages".

**Not in the first version.** Each point needs an answer of the owner first (open question 4).

- "What is outdated." For a package with a git address the newest tag can be read with `git ls-remote --tags <address>`, by a button only. `git` is an allowed tool, but this call contacts the hosts of other people's repositories, which DevHub does not do today. For a pod from the central spec repository it needs `pod outdated`, which first updates the local spec data from the network and takes long. The model has a field for the newest version from the start, so the later step is small.
- The exact tree from `swift package show-dependencies --format json`. It works only in a package folder, not for an Xcode project, and it resolves the packages first: network, and writes to `.build`. The file scan covers the daily case without it.
- A drawn graph with boxes and lines. The tree and the "used by" paths answer the same questions and stay readable with 60 packages.

**Tests.** Parsers with fixtures: the three `Package.resolved` formats; the two sections of `project.pbxproj`; the scan of `Package.swift` (from a version, exact, a range, a branch, a revision, a path, and a manifest that is not understood); `Podfile.lock` (a pod with and without dependencies, subspecs, an external source with a tag, a branch and a path, several spec repositories); `Manifest.lock` equal and different; the `Podfile` scan. `ProjectDependencyGraphPolicyTests` as a table. `ProjectDependencyFindingPolicyTests` (one case per finding, and the empty list). `SemanticVersionTests`. The repository over a `TemporaryDirectory` (where the files are found). `ProjectDependenciesStoreTests` over the spy. The mappers (the tree rows, "also under", the source text, the flat form). Every fixture and the mock use invented package names and addresses under `github.com/example/`: never the name of a real library.

**Off the main thread.** The file search, the reads and the parsers run in the repository. A `project.pbxproj` can have several megabytes: write its parse time into the report. The store builds the tree rows when the data or the filter changes, never in `body`; the list is lazy. No timer and no watch on files. The check: a project with 80 packages; open the tool, type in the filter, open every row, and compare the scroll with another Utils tool.

**Pictures.** `utility.dependencies` on the mock ports: the tree, the list, a finding, the details card, at 640 pt.

**Documents.** ADR 034 (the files, what a text scan cannot know, the findings, what is put off and why); `docs/features/utils.md`; `docs/ARCHITECTURE.md` (the port); `CHANGELOG.md`.

**Consents.** None: the first version reads files only.

### L1. Claude and Copilot limits through the tools, without a token (later)

Not planned. Today DevHub reads the Claude Code token from the keychain and calls the usage address itself; for Copilot it takes the token from `gh auth token` or from the keychain and calls the usage address of GitHub. The idea: ask the installed tool for the limits, so no token leaves the tool and DevHub makes no network call of its own.

**Claude Code: checked, empty on 2.1.337.** The orchestrator ran the check on the owner's Mac on 2026-12-05.

- How: `claude` 2.1.337 in the stream JSON mode for input and output, without a saved session, without tools, MCP servers, setting sources and hooks, in an environment without the `CLAUDE_*`, `ANTHROPIC_*` and `CLAUDECODE` variables and with `DISABLE_AUTOUPDATER=1`.
- The control request `initialize` answered with success.
- The control request `get_usage` answered with success, twice, with and without the option that skips the behaviours part. The answer has the keys `behaviors`, `rate_limits`, `rate_limits_available`, `session` and `subscription_type`. `rate_limits_available` is `true`, but `rate_limits` is `null`.
- `~/.claude.json` holds no saved usage values.

Result: this version gives no limit numbers this way. DevHub keeps the source of today (the token and the usage address, `AnthropicUsageRepository`). Nothing is built. Check again on a later version of Claude Code: the same two requests, and whether `rate_limits` holds values. The request is not documented by the maker of the tool and can change with any update.

**Copilot CLI: open research point.** The owner's question of 2026-12-05: can the Copilot limits be read the same way, from the `copilot` program, without reading a token? Look at `copilot --help` for a command or an output mode that prints the premium request usage, and at the `session.usage_record` and `session.usage_checkpoint` events that Copilot CLI writes into `events.jsonl`. When the events hold the numbers, the tail reader of F2 can give them with no token, no process and no network call. Write down the tool version, the exact call, the shape of the answer and the time, also when the answer is "not possible".

When one of the two checks gives numbers, a brief is written and an ADR with the next free number: a second repository behind `ClaudeUsageRepository` or `CopilotUsageRepository`, with the repository of today as the fallback, and, after a week of use, the owner's decision about the keychain reads and the two hosts in `Scripts/allowed-hosts.txt`.

## 5. Owner decisions and open questions

### Decisions of 2026-12-05

The owner answered the questions of the first version of this plan. The briefs above already follow these answers.

| # | About | Decision |
|---|---|---|
| 1 | F2, "needs permission" for Claude Code | No hook. The state is guessed after 15 seconds of silence |
| 2 | F7, where the history is kept | On disk by default, for 7 days, not encrypted. A switch keeps it in memory only. Concealed and transient types are never stored |
| 3 | F8, direct paste | No. Return copies, then ⌘V |
| 4 | F8, the shortcut | ⌃⌥V, on by default |
| 5 | F9, consents | Yes to `swift`, `ruby`, `node`, `pod` and `bundle` with a version argument only. Yes to the read-only `brew` commands of the F9 table and to `brew outdated --json=v2` by a button. Never `upgrade`, `update`, `uninstall`, `cleanup`, `tap`, `services` |
| 6 | F5, defaults | All three reasons on by default, also on battery |
| 7 | F1 | Yes to two or three real runs of `claude -p`. `ANTHROPIC_*` stays. The setup of the project (`CLAUDE.md`, `AGENTS.md`, `.claude/skills`, `.claude/rules`, the project settings) must still load; only the global hooks, plugins and MCP servers of the user are off |
| 8 | Schedule | The late steps of F2 and F3 in W1 are accepted; phase 7 waits about one hour |
| 9 | L1 | The orchestrator ran the check on this Mac: Claude Code 2.1.337 answers the request but gives no limit numbers, so the source of today stays. New research point: can the Copilot limits be read from the `copilot` program without a token |
| 10 | F2, the open window | No "needs you" notification while the DevHub window is in front |
| 11 | F7, images | Images are in the history from the first version, with a size limit and thumbnails, on disk under the same 7 days |
| 12 | New feature | F10: a view of the packages and dependencies of the current project (Swift Package Manager and CocoaPods) |

### Open questions

1. **F3.** Alerts at 80 % and 95 %, fixed. Enough, or a picker in Settings? Without an answer the plan builds the fixed steps.
2. **F7, the first start.** The plan keeps the history off until you turn it on in the tool with one click, so nothing is recorded before you saw what is kept and where. Or should it record from the first launch?
3. **F1, the rest of the global setup.** The flag that turns the global hooks and plugins off may also leave out your global `~/.claude/CLAUDE.md`, your global skills and your global rules. The session checks this with real runs. When no flag keeps them, is a text run without them fine?
4. **F10.** (a) May DevHub run `git ls-remote --tags <address>` by a button to find newer versions? It contacts the hosts of the package repositories with your git login. (b) May it run `pod outdated` by a button? It updates the local spec data from the network and is slow. The plan: neither in the first version. (c) Is the tree with "used by" paths enough, or do you want a drawn graph with boxes and lines later?
5. **F7, image limits.** 10 MB per image and 50 images that are not pinned. Right, or other numbers?

## 6. Put off

- A line "2 AI sessions work" in Today on Home. Phase 9 rebuilds Home; the line comes after it, or the notch island (phase 19a) covers the need.
- "Go to the terminal of this session" from an AI row. It waits for the launch code of ADR 025 D7 (phase 3a). Phase 19a needs the same action for the island and adds it when it is missing; the AI row then gets it with a small change.
- A cache on disk for the AI session list, so the first open of the AI tab does not wait. The tail reader of F2 is a base for it.
- The other timers of the app (usage, requests, CI, the update check) could pause while the Mac is locked, with `ScreenStateRepository` of F2. A task of its own, with a measure of the wake-ups before and after.
- Text expansion for snippets, a picker for the alert steps, a tool list for Environment from the config.
- F10: newer versions of packages, the exact tree from `swift package`, a drawn graph, other package managers.
- **Join images and videos** (owner idea, 2026-12-05): a tool with a simple, clear interface that joins several images, and maybe videos, into one, side by side horizontally or vertically (for example screenshots of two simulators, or before and after). Research and work start only when the owner says so. A likely home is Utils next to Compress Video, which already runs `ffmpeg`.
