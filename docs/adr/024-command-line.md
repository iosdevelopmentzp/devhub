# ADR 024. Command line in the bottom panel

Date: 2026-12-05. Status: accepted, done on the branch `feat/command-line`.

## Context

The owner's wish (2026-12-05): "a way to run commands as myself: `git reflog`, `git log`, or another command that I need right now". Not a full terminal: no `vim`, no interactive programs, no third-party code.

The terminal research on the branch `experiment/terminal` (`docs/experiments/terminal/research.md`, sections 2, 3 and 5) compared seven options. Option B, "a simple console", is the only one without a pty, an emulator or a new rule. A full terminal (SwiftTerm and an own pty runner) stays a separate decision.

Facts checked on this Mac (2026-12-05):

- A process that `Process` starts is the leader of its own process group (`getpgid(pid) == pid`), so `kill(-pid, SIGTERM)` stops the shell and every process it started, and never DevHub itself.
- With `TERM=dumb` and stdin from `/dev/null`, `git rebase -i` and `git commit` without `-m` stop at once ("Terminal is dumb, but EDITOR unset"), `read` gets end of file, and `ssh` says "Pseudo-terminal will not be allocated". A `core.editor` that waits for a GUI editor (`code --wait`) still waits: the Stop button ends it.
- `git log --stat` of a repository with 225,000 output lines took 6.0 s in a terminal and 8.0 s in the command line, and the panel stayed responsive. `git log --oneline` (16,000 lines) took 0.7 s.

## Decisions

### D1. Place

1. The bottom panel has two tabs in its header: "Output" (the command log, as before) and "Command Line". `OutputPanelState.mode` (`OutputPanelMode`) keeps the tab and saves it as `output.mode`. It is not a tab of the tab bar: the command line stays next to the screen the user works in.
2. The footer has a "Command" button (⌃`) next to "Output" (⇧⌘O). Each button shows its tab, or hides the panel when its tab is already shown. "Open When a Command Fails" switches the panel back to Output.
3. The ⌘K palette: a query that starts with `>` shows one item, "Run <command>", that runs the rest of the query in the command line. `>` alone shows the command line.

### D2. How a command runs

1. A new port `CommandLineRunning` (Domain) with `run(_ request: CommandLineRequest) -> AsyncThrowingStream<CommandLineEvent, any Error>`. `CommandLineEvent` is `.output([String])` (a chunk of lines) or `.exited(Int32)`. The live type `ShellCommandLineRunner` (Data `CommandLine/`) runs `zsh -c "<command>"` through `ShellRunner.stream`, so every command is in the command log and in the Output tab. No new executable: `zsh` is already in `Scripts/allowed-tools.txt`.
2. The folder is the checkout of `CheckoutContext` (the one the Git tab and the scripts use), else the project folder, else the home folder. The header of the command line shows the folder and the branch.
3. `CommandLinePolicy.request(command:folder:context:)` builds the request. The environment is `ActionContext.environment` (the `DEVHUB_*` variables of scripts, from `ActionContextPolicy`) plus `GIT_PAGER=cat`, `PAGER=cat`, `TERM=dumb` and `GIT_TERMINAL_PROMPT=0`, because the process has no terminal. `CommandLineEnvironment` (Presentation) collects the inputs like `ConfigActionsStore.contextInputs` does, without the app containers: those need a `simctl` call for every command, so `DEVHUB_APP_CONTAINER`, `DEVHUB_DATA_CONTAINER` and `DEVHUB_GROUP_CONTAINERS` are empty here.

### D3. No input, and Stop

1. `ShellRunner` gives every process `/dev/null` as stdin (`FileHandle.nullDevice`). A menu bar app started by launchd already had that; a Debug build started from a terminal no longer lets a child read that terminal.
2. A command that waits for input ends with end of file instead of waiting. A line under the field says that interactive commands (`git rebase -i`, an editor, a password prompt) do not work here, with "Open in Terminal" (the existing `AppActions.openTerminal(at:)`). `CommandLinePolicy.looksInteractive` turns the line orange for a command that will most likely wait (`git rebase -i`, `git add -p`, `git commit` without a message, `vim`, `less`, `ssh`, `sudo`, a bare `python3`).
3. Stop cancels the task. `ShellRunner` stops the process with the new `ProcessStop.terminateGroup`: SIGTERM to the process group when the child leads its own group, else `terminate()`. ⌘. is the key of Stop.

### D4. Output

1. `ShellCommandLineRunner` collects lines in `OutputChunker` and sends a chunk every 0.1 s, so the store and the view change at most ten times a second.
2. The store keeps the last 5,000 lines (`CommandLinePolicy.lineLimit`) and counts every line it got. Over the limit a line says "Showing the last 5000 of N lines. To see the first lines, add -n 50 or | head -50 to the command." The last lines, not the first, as in a terminal; the Output tab keeps its own 4,000 lines per entry.
3. `ReadOnlyTextView` (DevHubUI) shows the text in a read-only `NSTextView` with a monospaced font and non-contiguous layout. It appends when the new text continues the old one and replaces it otherwise. It follows the end only while the view is scrolled to the end, so a long `git log` that arrives at once shows its first lines, and a slow command shows its newest line.
4. The header shows "Exit code N · <duration>" (green for 0, red else), "Stopped · <duration>" or "Could not start: <reason>".

### D5. Secrets

1. Every line goes through `LogRedactor` in `ShellRunner.stream(…, redactsOutput: true, …)`: the command line and the command log get the masked line. `LogRedactor.redact` first looks for one of its words (`bearer`, `eyJ`, `token`, `password`, `secret`, `key`, `authorization`) and returns a line without them unchanged, so 225,000 lines cost little.
2. History: the last 50 commands under `commandLine.history` (`KeyValueStore`). ↑ and ↓ in the field go through it and back to the draft. A command with a secret word (`token`, `password`, `passwd`, `secret`, `bearer`, `authorization`, `api_key`, `apikey`) is not saved (`CommandLinePolicy.mayHoldSecret`).
3. The activity log gets only the program name and the folder of a failed command ("grep exited with code 1"), never the whole command, because the activity log is saved.

### D6. Refresh

After a command whose text has a part that starts with `git` (`git fetch && git rebase origin/main`, `GIT_TRACE=1 git log`), stopped or not, the store posts `AppEvent.branchesChanged`. The Git tab, the changes, the history and Worktrees refresh on it, as after the other git actions. Other commands post nothing.

### D7. cmux as the terminal

Settings → Tools → Terminal offers cmux next to Terminal, iTerm2, Ghostty and Warp; Terminal stays the default. The list and the `open` arguments of each terminal are in `TerminalCommandPolicy` (Domain), used by `ShellWorkspaceOpener` and the Settings picker. DevHub opens cmux only with `open`; it does not run the `cmux` command line tool, because that is a new executable and the owner chose the way without it.

Checked by a run on 2026-12-05 with cmux 0.65.2:

- `open -a cmux <folder>` exits 0, opens a new cmux workspace in the folder (the title is the folder path) and selects it. Open in Terminal and Terminal here use it.
- `open -a cmux <script>.command` exits 0, opens a new workspace titled "Terminal" and runs the script. The shell starts in the folder of the script, not in the project, so the script of `runInTerminal` changes to the folder itself (it already did). So cmux uses the same `runInTerminal` path as Terminal, iTerm2 and Warp, and no fallback (open the folder, copy the command) is needed.
- The Settings picker was not run by hand: `TerminalCommandPolicyTests` checks the list and the arguments.

## Layers

| Layer | Added |
|---|---|
| Domain | `CommandLineRequest`, `CommandLineEvent`, port `CommandLineRunning`, `CommandLinePolicy`; field `Ports.commandLine`; `TerminalCommandPolicy` (D7) |
| Data | `CommandLine/ShellCommandLineRunner`, `CommandLine/OutputChunker`; `ProcessStop.terminateGroup`; `ShellRunner` stdin and `redactsOutput`; the fast path of `LogRedactor` |
| Mocks, TestSupport | `MockCommandLineRunner`, `MockData.commandLineOutput`; `SpyCommandLineRunner` (`events`, `runError`, `holdsOpen`, `emit(_:)`, `terminationCount`) |
| UI | `ReadOnlyTextView` |
| Presentation | `Features/CommandLine/` (`CommandLineStore`, `CommandLineEnvironment`, `Models/` `CommandLineRun`, `CommandLineLocation`, `CommandLineModel`, `CommandLineMapper`, `Views/` `CommandLineView`, `CommandLineInputField`), `OutputPanelMode`, `OutputPanelTabs`, `Shell/CommandLineToggle`, `AppActions.showCommandLine()` and `runInCommandLine(_:)`, the palette item |
| Composition | `DEVHUB_COMMAND_LINE=<command>` (Debug): shows the command line and runs the command |

## Not done

- A pty, colours, cursor movement, an editor, a password prompt: that is the full terminal of the research (option C), with its own consent.
- Input to a running command.
- One command line per worktree, or more than one command at a time.

## Check

Tests: `CommandLinePolicyTests`, `OutputChunkerTests`, `ShellCommandLineRunnerTests`, `ShellCommandLineRunnerIntegrationTests` (stdout and stderr, folder and environment, end of file on input, masked secrets in the output and in the command log, Stop ends the children), `LogRedactorTests`, `CommandLineStoreTests`, `CommandLineMapperTests`, `PaletteMapperTests`, `OutputPanelStateTests`, `AppActionsTests`. Headless snapshots with `DEVHUB_COMMAND_LINE` on the owner's project: `git log --oneline` (16,000 lines), `git log --stat` (225,000 lines), and a slow loop that prints 40 lines (the view follows the end, Stop shows while it runs).

## Step log

| Commit | What it did |
|---|---|
| `036de40` | The command line: the `CommandLineRunning` port and `ShellCommandLineRunner` (zsh through `ShellRunner`, stdin from `/dev/null` for every process, `ProcessStop.terminateGroup`), `CommandLinePolicy`, `OutputChunker`, the fast path of `LogRedactor`, `Features/CommandLine/` with the store, mapper and views, the Output / Command Line tabs of the bottom panel, the `>` query in the palette, `DEVHUB_COMMAND_LINE`. |
| `8aeaec7` | cmux as the terminal (D7): `TerminalCommandPolicy` with the terminal list and the `open` arguments of each, used by `ShellWorkspaceOpener` and the Settings picker; cmux opens a folder or runs a `.command` file through `open -a cmux`. |
