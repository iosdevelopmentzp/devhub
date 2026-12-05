# ADR 028. Live state of AI sessions

Date: 2026-12-05. Status: accepted. Step 1 (F2) is in `main`. Step 2 (F4) is built and wired on the branch `feat/ai-activity-screen`.

## Context

The owner's wish (2026-12-05, `docs/feature-plan.md`, F2 and F4): DevHub knows the live state of every Claude Code and Copilot CLI session on this Mac: it works, it needs a permission, it asked a question, it finished. A macOS notification comes at once when a session needs the user, and when a turn that took longer than one minute ends. No other tool is tracked.

Step 1 (F2) is the data, the rules and the notifications. No screen changes. Step 2 (F4) shows the state in the AI tab, on the tab mark and on the menu bar icon. The notch island (ADR 026, phase 19a) reads the same data.

None of the files below is documented by the makers of the tools. They can change with any update.

### Facts found on this Mac (2026-12-05, read-only)

Claude Code 2.1.337:

- `~/.claude/sessions/<pid>.json`, one file per process. Keys: `pid`, `sessionId`, `cwd`, `startedAt` (milliseconds), `procStart` (the start of the process as local time text, `Sat Dec  5 07:59:46 2026`), `version`, `kind`, `entrypoint`, `name`, `status`, `statusUpdatedAt`, `updatedAt` (milliseconds), sometimes `waitingFor`. Every file of 27 had `kind: "interactive"` and `entrypoint: "cli"`.
- A file stays after its process ended: 21 of 27 files belonged to processes that no longer ran. So the process must be checked: `kill(pid, 0)` and the start time of the process against `procStart`, because a pid can be used again.
- `status` takes the values `busy`, `idle`, `shell` and `waiting`. The tool computes it like this (read from the tool's own code, and seen live):
  - `waiting` while a dialog waits for the user; `waitingFor` then says which: `permission prompt` (every tool permission dialog), `sandbox request`, `worker request`, `goal proposal`, `input needed` (a question of `AskUserQuestion`, a form of an MCP server), `dialog open` (a local dialog that the user opened, such as a picker). The tool itself groups `permission prompt`, `sandbox request`, `worker request` and `goal proposal` as "permission" and `input needed` as "question".
  - `busy` while the model or a tool runs.
  - `shell` is `idle` while a shell in the background still runs.
  - `idle` otherwise.
  - Seen live: a session with an open `AskUserQuestion` call had `status: "waiting"`, `waitingFor: "input needed"`.
- The transcript `~/.claude/projects/<folder>/<session id>.jsonl`: the folder is the `cwd` with `/` and `.` replaced by `-` (DevHub tries that name first, then looks for the file in every folder). Records of the conversation (`user`, `assistant`, `system`, `attachment`) start with `{"parentUuid":`; records of metadata (`mode`, `ai-title`, `api-request`, and more) start with `{"type":`. An `assistant` record has `message.stop_reason` (`tool_use` or `end_turn`) and `tool_use` blocks with `id` and `name`. A `user` record has a text prompt, or `tool_result` blocks with `tool_use_id`. A `system` record with `subtype: "turn_duration"` and `durationMs` ends a turn. A line with tool output can be many megabytes long (188 KB was common).
- A run of `claude -p` (a one-shot run without a terminal) writes `entrypoint: "sdk-cli"` into its transcript (71 of 400 recent transcripts). The interactive sessions write `cli`; the desktop app writes `claude-desktop`.

Copilot CLI 1.0.112:

- `~/.copilot/session-state/<id>/events.jsonl`, one JSON object per line, and `workspace.yaml` (`cwd`, `name`, `summary`, `branch`). Every line starts with `{"type":"<event>"`.
- Events of a turn: `user.message`; then for each model call `assistant.turn_start`, `assistant.message` (with `toolRequests`), `tool.execution_start` (`toolCallId`, `toolName`), `tool.execution_complete` (`toolCallId`), `assistant.turn_end`. The turn of the user ends with an `assistant.message` without `toolRequests` and its `assistant.turn_end` (767 of 955 turns that a new prompt followed). `permission.requested` and `permission.completed` (both with `requestId`), `abort`, `session.task_complete`, `session.shutdown`, `session.start`, `session.resume`.
- The question tool is `ask_user` (and `exit_plan_mode`).
- Copilot CLI writes no process id. `~/.copilot/open-sessions-state.json` lists sessions with `working` and `refreshedAt`, but its three entries were weeks old while no `copilot` process ran, so it is not a live signal.

## Decisions

### D1. What is read

1. `FileAIActivityRepository` (Data, an actor) with three injected roots: `~/.claude/sessions`, `~/.claude/projects`, `~/.copilot/session-state`. It starts no process and needs no `ShellRunner`.
2. Claude Code: every session file. A session is listed only while its process runs (`kill(pid, 0)`, and the start time from `sysctl` is within 2 seconds of `procStart` when the file has it). A file of a process that ended is remembered as gone until the file changes. A session file with `entrypoint` that starts with `sdk`, or with a `kind` other than `interactive`, is a one-shot run (Write with AI, Explain, ADR 027) and is left out.
3. Copilot CLI: every `events.jsonl` that changed in the last 60 minutes and has no `session.shutdown` after its last `session.start` or `session.resume`.
4. The tail of a log: the first read of a file starts at its last 512 KB (or at the start of a smaller file) and drops the cut first line. Later reads go from the saved byte offset to the last full line. A file whose inode changed or that got shorter is read again as a new file. A line without its end is read on the next tick.
5. Before the JSON parse, a line is checked on the byte level. Claude Code: only lines with `"type":"user"`, `"type":"assistant"`, `"type":"system"`, `"type":"attachment"` or `"type":"progress"`. Copilot CLI: the event name at the start of the line, against the list of D1.6. A line over 64 KB first loses every string value longer than 1 KB (`AIActivityLineCompactor`), so a line with megabytes of tool output costs one byte scan and a small parse.
6. Each line becomes an `AIActivityRecord`: a prompt, a tool call, a tool result, a reply (an answer without a tool call), the end of a model step (Copilot), the end of a turn (with its duration when the file gives it), a permission asked or answered (Copilot), an interrupt, the start or the end of a session, or plain activity. `AIActivityPolicy.apply(_:to:)` folds the records into an `AIActivityTurn`.

### D2. States

`AIActivityState`: `working`, `needsPermission`, `needsAnswer`, `finished`, `idle`, `unknown`. `AIActivityPolicy.activity(for:now:)` decides:

1. Claude Code with `status`: `busy` is working. `waiting` is needs permission for `permission prompt`, `sandbox request`, `worker request` and `goal proposal`, needs an answer for `input needed`, and comes from the transcript for `dialog open`. Another `waitingFor` value, or none, is unknown. `idle` and `shell` are finished for 10 minutes after the end of a turn, then idle; a turn that was interrupted gives idle. A status that is not known comes from the transcript.
2. From the transcript (Copilot CLI, and Claude Code without `status`): an open permission request is needs permission. An open call of a question tool (`AskUserQuestion`, `ExitPlanMode`, `ask_user`, `exit_plan_mode`) is needs an answer. An open turn is working. A turn that ended is finished for 10 minutes, then idle. No record at all is unknown.
3. The guess (owner decision of 2026-12-05: no hook): a Claude Code session without `status`, with an open tool call, no record for 15 seconds and a live process, needs permission with `isGuess`. Its notification says "may wait for you". With `status` (version 2.1 and later) the explicit value wins and no guess is made.
4. A session whose process is gone is not listed, so it is never working. A Copilot turn without a new record for 10 minutes is closed (idle): its process is not known.
5. `AIActivity.changedAt` is the time of the last change of the state, not of the last record, so a working session does not change the list on every tick.

### D3. Notifications

`AIActivityNoticePolicy`:

1. "Needs you" at once, once per turn (the key is the session and the start of the turn).
2. "Finished" only for a turn of 60 seconds or longer, once per end of a turn.
3. Nothing for what was already so at the first read after the start of DevHub.
4. At most three notifications from one read, then one summary line. A read after a sleep or a lock can find many changes at once.

The notification kind "AI sessions" follows the rule of the other kinds: it posts only while the panel is closed and "Notify when the panel is closed" is on, so no notification comes while the DevHub window is in front (owner decision of 2026-12-05). A click opens the AI tab.

### D4. Off the main thread

1. The repository actor does every read and parse. The store on the main actor gets a new list at most once per second, and only when it differs.
2. `AIActivityPollPolicy`: a tick every 2 seconds while a session works or waits for the user, or a watched file changed in the last 30 minutes; every 15 seconds otherwise; no tick while the display sleeps or the Mac is locked, and one full read on wake. A tolerance of 20 % of the interval.
3. A tick is a `stat` per watched file and a `kill(pid, 0)` per live Claude Code session. A file is read only when its size, its change time or its inode moved. The directories are listed again every 15 seconds and on wake.
4. The reader keeps running while the panel is closed, because the notification is the point.
5. `ScreenStateRepository` with `SystemScreenStateRepository` (Data `Workspace/`, AppKit): a stream of `active`, `displayAsleep` and `locked` from `NSWorkspace` (`screensDidSleep`, `screensDidWake`, `sessionDidResignActive`, `sessionDidBecomeActive`) and the distributed notifications `com.apple.screenIsLocked` and `com.apple.screenIsUnlocked`. F7 uses it too.

### D5. Other features

`AIActivityLookup` (`Shared/`) gives the list and each live session: the ID, the name, the tool, the state, the start and the end of the turn, the time of the last change, the folder and the process id. Every finished turn shows as `finished`, also a short one: the 60 seconds are only the rule of the notification. `AppEvent.aiActivityChanged` comes when the count of working or waiting sessions changes.

### D6. On screen (step 2, F4)

1. **Badge.** `AIActivityBadgeMapper` gives one `StatusBadge` per state: "Working" (blue, the live dot, and the time of the turn as `Text(start, style: .timer)`, so there is no timer and no model per second), "Needs permission" and "Asked a question" (orange), "Finished" (green; the policy of D2 keeps it for 10 minutes). Idle and unknown have no badge. The hint names the tool; the guess of D2.3 says "may wait for a permission".
2. **Resume.** A session with a known process (`processID`, so only Claude Code) is open in a terminal: Resume is off with the hint "This session is open in a terminal". A missing folder wins over it. Copilot CLI keeps Resume (Known limits).
3. **Active section.** Over Favorites: the listed sessions that need the user, then the working ones, in the order of the list. A favorite in it keeps its star and does not show twice. Its icon is an orange hand while one waits, else a blue bolt.
4. **Live rows.** A session of the activity list that is busy or finished and that the session list did not read yet (a new session before the next read of `AISessionRepository`) gets a row from its activity (`AIActivitySessionMapper`): the name, the folder, the tool. It follows the provider and scope filters like every row.
5. **Toolbar.** The count of the listed sessions gets the live counts of the listed rows: "12 sessions · 2 working · 1 waits".
6. **Tab mark.** `TabItemMapper.mark` for the AI tab: an orange dot while a session needs the user, else a blue pulse while one works (the counts of `AIActivityLookup`, over every session, not only the listed ones).
7. **Menu bar icon.** `StatusItemState.aiWaiting` with an orange dot, the lowest rank of the dots: building, failed, CI failed and CI waiting win over it; it wins over Keep awake. It follows `AppSettings.showsWaitingAIInMenuBar` (default on). The hover hint of the icon is not changed (phase 16).
8. **Settings → AI usage.** "Track Claude Code and Copilot CLI sessions" (`tracksAISessions`; off stops the reader of D4) and "Show a waiting AI session on the menu bar icon" (`showsWaitingAIInMenuBar`; off while tracking is off).
9. **Off the main thread.** The screen reads only the list that `AIActivityStore` already holds. `AISessionsStore.list` builds the sections and the row models only when one of its inputs changed (the sessions, the activities, the favorites, the scope, the provider filter, the project folders, the search text); the result is kept outside observation (a memo), so a `body` that runs again for another reason builds nothing. The activity list changes at most once per second and only on a change of state (D2.5). The pulse stops when its row leaves the screen, because the list is lazy.
10. `AISessionsStore` gets the lookup through `connect(activity:)` after both stores are built: `PresentationAssembly` builds `AIActivityStore` after `AISessionsStore`, and a wiring step only adds lines.

## Layers

| Layer | Added |
|---|---|
| Domain | `Models/AIActivity/` (`AIActivity`, `AIActivityState`, `AIActivityFacts`, `AIActivityProcess`, `AIActivityReport`, `AIActivityRecord`, `AIActivityTurn`, `AIActivityTool`, `AIActivityNotice`, `AIActivityNoticeMemory`), `ScreenState`, `AIActivityPolicy`, `AIActivityNoticePolicy`, `AIActivityPollPolicy`, the ports `AIActivityRepository` and `ScreenStateRepository` |
| Data | `AIActivity/` (`FileAIActivityRepository`, `AIActivityTailReader`, `AIActivityFileStamp`, `AIActivityLineCompactor`, `AIActivityClaudeLineParser`, `AIActivityCopilotLineParser`, `AIActivitySessionFileParser`, `AIActivitySessionFile`, `AIActivityTranscriptLocator`, `AIActivityProcessProbing`, `SystemAIActivityProcessProbe`), `Workspace/` (`SystemScreenStateRepository`, `ScreenStateObserver`, `ScreenStateFlags`) |
| Mocks, TestSupport | `MockAIActivityRepository`, `MockScreenStateRepository`, `MockData.aiActivities`; `SpyAIActivityRepository`, `SpyScreenStateRepository` |
| Presentation | `Features/AIActivity/` (`AIActivityStore`, `Models/AIActivityNoticeText`, `Models/AIActivityNoticeTextMapper`), `Shared/AIActivityLookup` |
| Presentation, step 2 | `Features/AI/Models/` (`AIActivityBadge`, `AIActivityBadgeMapper`, `AIActivitySessionList`, `AIActivitySessionListMapper`, `AIActivitySessionMapper`, `AIActivitySummaryText`), `Features/AI/Views/AIActivityBadgeView`; changed: `AISessionsStore` (`connect(activity:)`, `list`), `AISessionRowModel`, `AISessionRowMapper`, `AISessionSectionsMapper`, `AISessionRow`, `AISessionsToolbar`, `AISessionsView`; `TabMarkSources`, `TabItemMapper`, `FeatureTabButton`; `StatusItemState.aiWaiting`, `StatusItemHint`, `AppWindows.updateStatusLabel`; `SettingsUsageSection` |
| Domain, step 2 | `AppSettings.showsWaitingAIInMenuBar` |

The wiring of the late step:

| Place | Added |
|---|---|
| Domain | `Ports.aiActivity`, `Ports.screenState`; `NotificationKind.aiSessions`; `ActivityTarget.aiSessions`; `AppSettings.tracksAISessions` (default on, no switch in Settings until step 2) |
| Data | `Ports.live`: one `SystemScreenStateRepository` for the screen port and for `FileAIActivityRepository` (the three roots in the home folder, `SystemAIActivityProcessProbe`); `NotificationTargetCodec` keeps `aiSessions` |
| Mocks, TestSupport | `Ports.mock()`, `PortSpies`, `Ports.spies()` |
| Presentation | `PresentationAssembly.aiActivity`, `View+Inject`, `StoreHarness.aiActivity`; `AppEvent.aiActivityChanged`; `NotificationKindText`, `NotificationEventRowMapper` (icon `sparkles`), `NotificationSymbol` (🙋 needs you, 🤖 the summary; a finished turn takes ✅); `AppActions.open(.aiSessions)` opens the AI tab; Home `ActivityRowMapper` hint "Open the AI tab"; `SettingsStore.onTracksAISessionsChange`; `AppWindows.start()` calls `AIActivityStore.setTracking(_:)` with the setting |

`AIActivityStore` logs each notice to `ActivityLog` with the kind and the target, so it shows in the Notifications screen and in Recent on Home, and hands it to `Notifier.notify(.aiSessions, …)`. `UseCases` needs no line: the store reads the port directly.

## Known limits

- The formats are not documented. A field that is missing gives the state `unknown`, never a crash and never a wrong notification.
- The guess of D2.3 can be late or wrong for a long tool run of an old Claude Code version.
- Copilot CLI: the process is not known, so a session that crashed stays in the list as idle until its log is 60 minutes old, and Resume cannot be hidden for it (F4).
- The start of a turn that began before the last 512 KB of a transcript is not known: the turn shows no start time, and "finished" needs the duration from the `turn_duration` record.

## Step log

| Commit | What it did |
|---|---|
| `f1e1493` | Step 1 (F2): `FileAIActivityRepository`, the activity and notice policies, `AIActivityStore`, `ScreenStateRepository`, the notifications `.aiSessions`, `ActivityTarget.aiSessions`. |
| `52ce7bf`, `3a35832` | Step 2 (F4), on the branch: badges, the Active section, live rows, the toolbar counts, the AI tab mark, the menu bar dot, two switches in Settings → AI usage; the late step connects `AISessionsStore` to `AIActivityLookup` in `PresentationAssembly` and `StoreHarness`. |
