# AI tab

The AI tab lists the sessions of two command line AI tools: Claude Code (`claude`) and GitHub Copilot CLI (`copilot`). A session can be resumed in a terminal. The usage chip in the panel header shows how much of the plan limits is used.

Source: `Packages/DevHubKit/Sources/DevHubPresentation/Features/AI/`, `Features/Usage/`, `DevHubData/Claude/`, `DevHubData/Copilot/`, `DevHubData/AI/CompositeAISessionRepository.swift`.

## What it shows

### Session list

1. **The toolbar:** the provider segments (Copilot, Claude, Both), the scope segments (This project, All), the number of sessions with the live counts of the listed sessions ("12 sessions · 2 working · 1 waits"), the "New" menu (a new Claude Code or Copilot CLI session in the project folder), a refresh button and the filter field on the right. When this does not fit in one row, the segments and the buttons move to a second row on top, and the count and the filter stay in the row over the list.
2. **The list.** An "Active" section comes first while a listed session works or waits for you: the sessions that need you on top, then the working ones. Its icon is an orange hand while one waits, else a blue bolt. A running session that the list did not read yet (a new session before the next read of the list) gets a row from its live state. Favorite sessions come next, in a "Favorites" section with a yellow star and the number of favorites. The other sessions are grouped by day: "Today", "Yesterday", then the weekday and date. The newest session is first.

Each row shows:

1. an icon for the provider (orange when the folder exists, gray when it is missing), with a small yellow star when the session is a favorite;
2. the title;
3. the date and time of the last change, and the folder of the session (click to copy);
4. the live state as a badge: "Working" in blue with a pulse and the time of the turn (a SwiftUI timer, no model per second), "Needs permission" and "Asked a question" in orange, "Finished" in green for 10 minutes after the end of a turn; an idle session has no badge. The hint of the badge names the tool; a guess of an old Claude Code version says that the session may wait for a permission;
5. the provider (`Claude` or `Copilot`) and the git branch (click to copy) as grey facts, and a red `folder missing` tag when the folder no longer exists;
6. the last prompt, when it differs from the title.

Resume is off while the process of a Claude Code session runs, with the hint "This session is open in a terminal", so a second copy of a live session does not start. Copilot CLI writes no process id, so its Resume stays on (ADR 028, known limits).

The AI tab has a mark in the tab bar: an orange dot while a session needs you, a blue pulse while one works. The hint says how many. The menu bar icon gets an orange dot while a session needs you (Settings → AI usage → "Show a waiting AI session on the menu bar icon").

The search field in the toolbar filters by title, folder, branch, last prompt and provider name.

**This project** shows sessions whose folder is the project folder, a worktree of the project, or a folder inside one of them. A worktree folder next to the project folder counts too. A favorite session shows in every scope. **All** shows every session.

### Where the sessions come from

| Provider | Folder | What DevHub reads |
|---|---|---|
| Claude Code | `~/.claude/projects/*/<uuid>.jsonl` | The first `cwd` and `gitBranch`, the title (`custom-title`, else `ai-title`, else the last prompt) and the last prompt. A file without a `cwd` or a title is skipped |
| Copilot CLI | `~/.copilot/session-state/<id>/` | `workspace.yaml` and `events.jsonl`. The time is the newer change time of the two files |

DevHub keeps the parsed sessions in memory. On the next read it parses only the files that changed.

### Live state of the sessions

DevHub knows what every running Claude Code and Copilot CLI session does now (ADR 028). It reads in the background from the start of the app, also while the panel is closed. The AI tab shows the state in each row, in the "Active" section, in the toolbar and in the tab mark (ADR 028, step 2).

A macOS notification of the kind "AI sessions" ([Notifications](notifications.md#kinds)) comes when a session needs your permission or asked a question ("Claude Code needs your permission", once per turn), and when a turn of 60 seconds or longer ends ("Claude Code finished · the turn took 4m"). The guess of an old Claude Code version says "may wait for you". Like every kind, it posts only while the panel and the window are closed. A click opens the AI tab. Every such event also goes to the Notifications screen and to Recent on Home. The reader runs while Settings → AI usage → "Track Claude Code and Copilot CLI sessions" is on (default on).

| State | Claude Code | Copilot CLI |
|---|---|---|
| Working | `status: "busy"` in `~/.claude/sessions/<pid>.json` | a turn without its end in `events.jsonl` |
| Needs permission | `status: "waiting"` with `waitingFor` `permission prompt`, `sandbox request`, `worker request` or `goal proposal` | `permission.requested` without `permission.completed` |
| Asked a question | `waitingFor: "input needed"` | an open `ask_user` or `exit_plan_mode` call |
| Finished | `idle` or `shell` for 10 minutes after the end of a turn (`turn_duration` in the transcript) | 10 minutes after the last answer of a turn |
| Idle | after that, and after an interrupt | the same |
| Unknown | a `waiting` value that DevHub does not know, or no record | no record |

- A Claude Code session is listed only while its process runs (`kill(pid, 0)` and the start time of the process). A one-shot run (`entrypoint` `sdk-cli`, as Write with AI and Explain start it) is left out.
- A Copilot CLI session is listed while its `events.jsonl` changed in the last 60 minutes and has no `session.shutdown`.
- A Claude Code version without `status` gets a guess: an open tool call, no record for 15 seconds and a live process mean "may wait for you".
- DevHub reads only the end of each log: the last 512 KB at first, then only new lines. A tick every 2 seconds while a session works or waits, or a file changed in the last 30 minutes, else every 15 seconds; no tick while the display sleeps or the Mac is locked.

### Usage chip

The usage chip sits in the panel header, on every tab (redesign phase 2; before, a usage strip sat above the header). It is on by default. Settings → "AI usage" can hide it, or limit it to Claude or to Copilot. DevHub reads the usage of the chosen providers only.

1. The chip shows every limit in percent ("35% · 18% · 32% · 42%") with a thin bar of the fullest limit.
2. A click opens a popover with the usage of today: the plan tag, "Updated <time>", and per meter the title, the reset time ("Resets in 2 h", or the weekday and time) and the used percent, with Refresh and Open Usage.
3. A meter is orange from 60 % and red from 85 %.
4. A Copilot plan without a premium request limit shows "No premium request limit".
5. An error shows in orange under the provider.

The Claude line is always there. The Copilot line appears only when DevHub found a Copilot token or got an error.

### Limit alerts

A macOS notification of the kind "AI limits" ([Notifications](notifications.md#kinds)) comes when a Claude or Copilot plan limit reaches 80 % and again at 95 % (ADR 029). It uses the usage that DevHub reads every 5 minutes; there is no other read.

| Notification | When |
|---|---|
| ⏳ Claude session limit: 85% used · Resets in 2h 15m. | a limit reached 80 % or 95 % in this window. A jump from 50 % to 97 % gives one alert |
| ⏳ Claude week limit (Opus): 96% used | the same for a limit of one model |
| ⏳ Copilot premium limit: 80% used | a Copilot limit; no reset line when the limit has no reset time |
| 🔋 Claude session limit refreshed · Now 0% used. | a new window of a limit started, and the window that ended had an alert |

1. One alert per step and per window of a limit. A window is known by the limit and its reset time; a reset time that moves by less than 10 minutes is the same window.
2. A limit without a reset time gets alerts, but no "refreshed". Its step is cleared when the use drops below 80 %.
3. Claude and Copilot are counted apart. A provider that is off, or whose read failed, is not checked.
4. The state is saved under `usage.alerts`, so a restart does not repeat an alert.
5. With "Show usage for: Off" DevHub reads no usage, so no alert comes. The switch "AI limits" in Settings → Notifications turns only the notification off; the event still goes to the Notifications screen and to Recent on Home.
6. Like every kind, it posts only while the panel and the window are closed. A click opens the AI tab.

## Actions

### Session rows

| Action | What it does | Command |
|---|---|---|
| Star | Adds the session to the favorites or removes it. The star shows on hover, and always on a favorite | none |
| Resume | Opens the terminal of Settings in the session folder and resumes the session. Off when the folder is missing | `claude --resume <id>` or `copilot --resume <id>` |
| Copy resume command | Copies the command with the folder | `cd '<folder>' && claude --resume <id>` (or `copilot`) |
| Copy session ID | Copies the ID | none |
| Show folder in Finder | Opens the folder. Off when the folder is missing | none |
| New → Claude Code in `<project>`, Copilot CLI in `<project>` (toolbar) | Starts a new session through the AI launch code (below, touchpoint `session`): a session folder, a session name ("Session · <branch>"), no prompt. The session appears in the list after its first prompt. A worktree row has the same items under "Start AI Session Here", for the worktree folder, and the ⌘K palette lists "Start Claude Code in `<project>`" | `claude --add-dir <session folder> --name <name> --session-id <uuid>` or `copilot --add-dir <session folder>` |
| Refresh | Reads the sessions again | none |

How Resume and New open the terminal:

1. DevHub writes a temporary `run-<uuid>.command` file into `<temporary folder>/DevHub/`. The file removes itself, changes to the folder and runs the command in an interactive login shell (`$SHELL -i -l -c …`). The shell stays open after the command.
2. DevHub opens the file with the terminal app: `open -a <Terminal|iTerm2|Warp> <file>`, or `open -na Ghostty --args --working-directory=<folder> -e <file>`.

### Usage chip

| Action | What it does | Request |
|---|---|---|
| Chip click | Opens or closes the popover | none |
| Refresh | Reads both providers again | see below |
| Retry | Shown on a provider with an error | see below |
| Open Usage | Opens the usage page of the provider in the browser | `https://claude.ai/settings/usage` or `https://github.com/settings/copilot` |

DevHub reads the usage every 5 minutes, and when the panel opens and the last read is older than 1 minute.

**Claude usage** (`AnthropicUsageRepository`):

1. DevHub reads the Claude Code login from the keychain: `security find-generic-password -s "Claude Code-credentials" -w`. When that fails, it reads `~/.claude/.credentials.json`.
2. An expired token shows an error. DevHub does not refresh the token.
3. DevHub sends `GET https://api.anthropic.com/api/oauth/usage` with the token as a bearer token and the header `anthropic-beta: oauth-2025-04-20`. The timeout is 15 seconds.
4. The plan comes from the `subscriptionType` of the login.

**Copilot usage** (`GitHubCopilotUsageRepository`):

1. When `gh` is installed, DevHub runs `gh auth token`.
2. Otherwise, or when that gives no token, DevHub runs `security find-generic-password -s copilot-cli -w`. This read stops after 10 seconds. After a stop, DevHub does not try the keychain again until the app restarts.
3. Without a token, the Copilot line is hidden.
4. DevHub sends `GET https://api.github.com/copilot_internal/user` with `Authorization: token <token>`. Status 401 or 403 shows that GitHub rejected the token.

The tokens are read for one request and then dropped. The Output panel shows the `security` and `gh auth token` commands, but not their output.

## AI launch

One launch code starts every AI session from a problem (ADR 025): "Fix with AI" in the request details and the request row menu (review threads), in the test run panel of Worktrees (failed tests), over the build issues of the Run bar (build errors), in the crash block (a crash), "New" in this tab, "Start AI Session Here" and an `ai` config action. The buttons of today keep their look: a click picks the tool, and the launch runs at once.

Steps of a launch (`StartAISessionUseCase`):

1. **Checkout.** A request launch runs in the worktree of its source branch; DevHub creates the worktree and runs the bootstrap when there is none. That launch is an operation card with Stop. The other launches run in the checkout of the problem.
2. **Session folder.** `~/.devhub/sessions/<project folder>/<date>-<time>-<touchpoint>-<short id>/`. DevHub writes the attachments there (the build log, a copy of the crash report, pictures of failed tests), then `prompt.md` and `launch.json`. Every text file passes the log redaction rules.
3. **Prompt.** Three parts: the facts that DevHub writes from the data (the error list, the failed tests, the crash frames, the threads), the instruction (the default of the touchpoint, or `ai.prompts`), and the attachment list with full paths and sizes.
4. **Command.** The command of the tool from `ai.commands`, with `{flags}` = `--add-dir <session folder> --name <session name> [--remote-control <name>] --session-id <uuid>` for Claude Code, `--add-dir <session folder>` for Copilot CLI.
5. **Terminal.** The terminal of Settings, as for every terminal run (cmux too).
6. **Record.** DevHub saves the launch (touchpoint, a key of the problem, tool, checkout, session ID and name, time, folder; the last 100 per project) and writes one activity line: "Started Claude Code: Fix 3 build errors" with "⌂ main · cmux · 1 attachment".

A failed step is a red activity line ("Could not prepare the session", "Could not open cmux", "Could not find the checkout"), and the session folder that was started is removed. The click only sets the state "Preparing" on the main actor; the prompt, the redaction, the file writes and the process run off it.

Session folders older than 14 days (`ai.launch.keepDays`) go when the app starts, and the oldest go while all of them are over 500 MB. The folder of a favourite session stays.

The new button block (`AILaunchPoint`: the split capsule, the launch card, the row menu `AILaunchMenuItems`) exists in `Features/AILaunch/` and is placed by the screen phases of the UI redesign. Its card shows the tool, "Runs in", the session name, Remote Control, the attachments with ticks, the prompt that can be changed, "Copy Prompt" and "Save as My Default". `DEVHUB_AI_LAUNCH_CARD=buildErrors` (or `reviewThreads`) opens the card over the panel on the mock ports, for pictures.

## Config

The session list reads no `.devhub` field. The AI launch reads `ai.commands`, `ai.launch`, `ai.prompts`, `~/.devhub/ai.json` and the `ai/<key>.md` files: [extensions §11](../extensions.md#11-ai-launch).

The terminal app comes from Settings → Tools → Terminal ([Settings](settings.md)).

## Saved preferences

| Key | Value | Written by |
|---|---|---|
| `claude.scope` | `This project` or `All` | `AISessionsStore` |
| `ai.provider` | `copilot`, `claude` or `both` | `AISessionsStore` |
| `ai.favorites` | The IDs of the favorite sessions | `AISessionsStore` |
| `ai.launch.records` | The last 100 AI launches of each project | `AILaunchStore` |
| `ai.launch.defaults` | The tool of a plain click, Remote Control, "Check the prompt before each launch" | `AILaunchStore` |
| `app.settings` → `showUsageStrip` | Shows the usage chip in the header | `SettingsStore` |
| `app.settings` → `showUsageInMenuBar` | Shows the session usage next to the menu bar icon | `SettingsStore` |
| `usage.alerts` | The highest alert step sent in the current window of each limit | `UsageAlertStore` |

## Limits

1. DevHub does not check that `claude` or `copilot` is installed before Resume. The terminal uses the PATH of your login shell. The Doctor section of Settings shows missing tools.
2. The first read can take several seconds when `~/.claude/projects` and `~/.copilot/session-state` hold about 1 GB. Later reads use the cache.
3. The session list is read-only. DevHub does not delete, rename or start sessions.
4. The scope "This project" compares folders by path. It knows only the worktrees that exist now. A session in a worktree that was removed appears only under All.
5. The usage chip needs a Claude Code login on this Mac. An expired token shows an error until Claude Code refreshes it.
6. A limit alert can come up to 5 minutes late. A window that started and ended between two reads is not seen. The steps 80 % and 95 % are fixed.
7. macOS can ask to allow `/usr/bin/security` to read the `copilot-cli` keychain item.
8. Resume was checked by tests only: a headless snapshot cannot click a button.
9. A Copilot CLI launch has no session ID, so its button has no "Session exists" state.
10. The Settings section of the AI launch (the default tool, Remote Control, "Check the prompt before each launch", the prompt list, the session files) comes in phase 16a. Until then "Use as Default" in the launch card sets the tool.
11. The live state comes from files that Claude Code and Copilot CLI do not document. A new version can change them; DevHub then shows the state unknown and sends no notification.
12. Copilot CLI writes no process id. A Copilot session that crashed stays listed as idle until its log is 60 minutes old.
