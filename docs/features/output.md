# Output panel

The Output panel is the command log at the bottom of the panel. It is not a tab. It shows every process that DevHub starts, with its folder, its output and its exit code. Every process goes through `ShellRunner`, so nothing runs without an entry here.

The bottom panel has two tabs in its header: **Output** (this command log) and **Command Line**, where you run your own command (see "Command Line" below, ADR 024).

Code: `Packages/DevHubKit/Sources/DevHubPresentation/Features/Output/`, `DevHubPresentation/Shared/CommandLog.swift`, `Shared/OutputPanelState.swift`, `Shell/OutputToggle.swift`, `DevHubData/Shell/ShellRunner.swift`, `DevHubDomain/Models/CommandKind.swift`.

## What it shows

### Footer button

The footer has an "Output" button (⇧⌘O). It shows the Output tab of the panel, or hides the panel when that tab is already shown. A "Command" button (⌃`) next to it does the same for the Command Line tab and puts the cursor into its field; it shows a spinner while a command runs there. Before the word it shows:

- a spinner while a command that is not a read runs;
- a red dot when one of the last 5 commands failed and was not a read.

A failed action shows an operation card in the tray at the bottom of the tab, with the failed step, the lines that explain it and the whole output on request (see "Operations" below). The panel opens by itself on such a failure only when "Open When a Command Fails" is on in the filter menu (off by default). It then shows the Output tab, also when Command Line was shown.

### Panel

The panel is 260 points high by default. A drag on its top edge changes the height: 120 points at least, and never more than the window height minus 320 points. A double-click on the edge restores 260. The height is remembered. Both tabs share the height. The header of the Output tab has:

- the Output and Command Line tabs;
- the number of shown commands;
- a filter field ("Filter output"), 220 pt wide;
- a filter menu (funnel icon) with "Show reads", "Failed only" and "Open When a Command Fails"; the icon is filled while "Failed only" is on;
- Follow (arrow to a line, blue while on): on by default, the list scrolls to the newest command and its new lines; off, the list stays where you scrolled;
- Copy All, Clear and a button that hides the panel. Every icon has a hint.

Each entry shows:

1. A status icon: a spinner while it runs, a green check for an action, a grey check for a read, a red cross for a failure. The hint of the red cross shows the exit code.
2. The command line, for example `$ git fetch --prune origin`.
3. The start time (`14:05:09`), the working folder and the duration.
4. The last 8 lines of output, red for a failure. "… N more lines above" shows when there are more.
5. The error text when the process could not start.

While Follow is on, the list scrolls to the newest entry when an entry is added or gets new lines.

### What counts as a read

DevHub sorts each command into one of four kinds. "Show reads" off hides the reads.

| Kind | Commands | Output |
|---|---|---|
| read | `git status`, `log`, `for-each-ref`, `rev-parse`, `symbolic-ref`, `check-ref-format`, `reflog`, `rev-list`, `show-ref`, `config`, `diff`, `cherry`, `merge-base`, `ls-remote`, `remote`, `show`, `worktree list`, `stash list`, `branch` without a change flag; `xcrun simctl list`, `get_app_container`, `listapps`, `bootstatus`, `spawn … read`; `gh` and `glab` reads (see below); `xcodebuild -showBuildSettings`; `osascript` without a click; `du`, `ps`, `grep`, `plutil`, `pgrep` | shown |
| action | every other command | shown |
| secret | `security …`, `gh auth token` | replaced with "Output hidden: it contains credentials." |
| app log | `xcrun simctl spawn … log …` | replaced with "App log lines are shown in the Logs tab only." |

`gh` and `glab` follow the same rules:

1. A GraphQL query (`api graphql`) is a read. A GraphQL mutation is an action.
2. An `api` call with `-X GET` or `--method GET` is a read. An `api` call with another method is an action.
3. An `api` call without a method is a read when it sends no fields (`-f`, `-F`, `--field`, `--raw-field`, `--input`). With fields it is an action.
4. The subcommands `view`, `list`, `checks`, `diff` and `status`, for example `gh pr view`, are reads. Other subcommands are actions.

A command that streams its output (a build, a script, a bootstrap) is never shown as a read.

## Actions

| Action | What it does |
|---|---|
| Output (⇧⌘O) in the footer | Shows or hides the panel |
| Drag the top edge | Changes the height of the panel. A double-click restores the default height |
| Filter output | Filters entries by the command, the output and the error text |
| Show reads (filter menu) | Also shows read-only commands |
| Failed only (filter menu) | Shows only the commands that failed: a non-zero exit code or a start error. Running commands are hidden |
| Open When a Command Fails (filter menu) | Opens the panel by itself when an action fails, as before the operation cards. Saved |
| Follow | On: the list scrolls to the newest command and its new lines. Off: the list stays where you scrolled. Turning it on scrolls to the end once |
| Copy All | Copies every shown entry as a transcript: `# in <folder>`, `$ <command>`, the output, `# exit code N`, `# <error>` |
| Save (arrow into tray) | Saves the same transcript to a file of your choice (a save panel, `devhub-output.log` by default). A Recent row says "Saved <name>" |
| Clear | Removes every finished entry. Running entries stay |
| Hide (chevron) | Hides the panel |
| Copy (entry icon) | Copies the transcript of one entry |
| Show all N lines / Show less (entry icon) | Shows the whole output of an entry, or the last 8 lines again |
| Click on the command line | Copies the command |
| Right-click an entry | Copy Command, Copy Output (when there is output), Copy Command and Output; Open in Editor (writes the transcript of the entry to `~/.devhub/scratch/output-<time>.log` and opens it in the editor from Settings); Save Output… (a save panel); Open Folder in Terminal and Reveal Folder in Finder when the command ran in a folder |

The panel runs no commands of its own.

## Operations

An operation is one action that you started. `OperationScope.current` (a Domain task-local ID) is set while the action works, and `ShellRunner` puts it into the `started` event of every command, so the command log knows which commands belong to which action. `OperationLog` (`Shared/Operations/`) keeps the running operations and the last 30 finished ones, in memory only.

Code: `DevHubPresentation/Shared/Operations/`, `Features/Operations/` (`OperationsTray`, `OperationsTrayMapper`, `OperationCard`, `OperationsIndicator`), `Shared/ActionRunner.swift`, `DevHubDomain/Models/OperationScope.swift`, `DevHubDomain/Policies/FailureDigestPolicy.swift`.

Each operation is one thin row in a strip at the bottom of the tab, above the Output panel, in the order the operations started: the state icon or a spinner, the title, the failure message or the last output line, the progress text and the time, then Retry, Stop, a chevron and a close button. A running script draws its progress as a thin bar along the bottom of its row. The strip takes its own space under the list and covers nothing. At most 3 rows show; a fourth line says "N more in the footer list". The chevron, or a click on the row, opens the card of that operation above the strip, over the list, with the steps, the failure lines, Full Output and Copy Error; the chevron or the close button of the card closes it, and only one card is open at a time. A request window has its own strip and card with the operations of that request. Each operation has its origin: where the action started and which place its Retry repeats.

| Origin | Started by |
|---|---|
| `OperationOrigin.git` | Fetch, Pull, Push, Force Push, Rebase, Stash, Switch, Update, Delete and the other actions of `GitStore` |
| `.changes` | Commit, Commit & Push, Stage, Unstage, Discard, Write with AI in the commit box |
| `.action(<id>)` | config actions and scripts from a tile grid, a script row, the Git pills, a toolbar bar or a custom tab; the `progress` line sets the detail text and the bar of the card and the footer |
| `.simulators` | Boot, Shut Down, Erase, Remove Apps, Remove Apps from All (with its progress and Stop) and the other actions of `SimulatorsStore` |
| `.simulator(<udid>)` | Record, the QA settings, the app data changes of that simulator |
| `.messaging` | Send Push |
| `.worktrees` | Fetch, Prune, Clean Finished, New (create), Keep Inside the Project |
| `.worktree(<path>)` | Delete, Bootstrap (with Retry) |
| `.pullRequest(<number>)` | Approve, Revoke, Ready, Draft, Update, Merge, Auto-merge, Retry and Cancel the checks (with Retry); Comment, Request Changes, a line comment, Resolve, Reply, Retry a job, the CircleCI Re-run, Cancel and Approve; Explain |
| `.newPullRequest` | Write with AI in the new request form |
| `.disk` | Delete in Settings → Disk |

A row shows the title, the message or the last line, the progress text and the time while it runs, the duration after. The card shows:

- while it runs: a spinner, the title, the time since the start, the steps (commands that are not reads, and reads that failed) with their duration, the last output line, the progress bar of a script and Stop for a config action;
- after a failure: "<title> failed" in red, the message, the steps with a red cross on the failed one, the lines of the failed step that explain it (`FailureDigestPolicy`: lines with `error`, `fatal`, `failed`, `rejected`, `conflict`, `denied`, `not found`, `hint:` and similar words, else the last 6 lines, at most 8 lines, colour codes removed), and Retry, Copy Error, Full Output and a close button;
- after a success with a failed step (a commit whose push failed): an orange card "<title> · a step failed" with the same failure part;
- after a success: a green line with the duration that goes away after 4 seconds.

A new operation at the same origin hides the finished row of the last one. A success goes away after 4 seconds; a failure stays until its close button. Retry runs the same action again with the same inputs.

The footer shows the operations next to the build state: the title and progress of a running operation, "N running", or "N failed" in red until the list is opened. A click opens the list of this session with the same cards; the close button of a card removes it from the list, and "Clear Finished" removes every finished one.

## Command Line

Code: `DevHubPresentation/Features/CommandLine/`, `DevHubData/CommandLine/`, `DevHubDomain/Policies/CommandLinePolicy.swift`, `DevHubUI/ReadOnlyTextView.swift`.

The Command Line tab runs one command at a time, as you, in the current checkout. It is not a terminal: the command gets no keyboard input and no colours.

| Part | What it shows or does |
|---|---|
| Header | The two tabs; while a command runs a spinner and "Running…", then "Exit code 0 · 1.2 s" (green check), "Exit code 128 · 0.3 s" (red cross), "Stopped · 4.0 s" (orange) or "Could not start: <reason>"; buttons Open in Terminal, Copy (the command and its output), Clear and Hide |
| Folder line | The folder (click to copy) and a branch tag. The folder is the active checkout of the header, the same one scripts get as `DEVHUB_CHECKOUT_PATH`; without a checkout the project folder; without a project the home folder |
| Field | `$` and a text field. Return or Run starts the command. While it runs the field is off and Stop (⌘.) shows instead of Run. ↑ shows the previous command of the history, ↓ the next one and at the end the text you typed before |
| Hint line | "No keyboard input here: interactive commands (git rebase -i, an editor, a password prompt) do not work. Use Open in Terminal for them." It turns orange with a warning for a command that will most likely wait for input (`git rebase -i`, `git add -p`, `git commit` without a message, `vim`, `less`, `ssh`, `sudo`, a bare `python3`). Open in Terminal opens the folder in the terminal app from Settings |
| Output | `$ <command>`, then stdout and stderr together in a monospaced, selectable text. The view follows new lines while it is scrolled to the end; scroll up to stop that |

How a command runs:

- `zsh -c "<command>"` through `ShellRunner`, so the command is also an entry in the Output tab. The environment has the `DEVHUB_*` variables of scripts ([extensions](../extensions.md); the app container variables are empty here) and `GIT_PAGER=cat`, `PAGER=cat`, `TERM=dumb`, `GIT_TERMINAL_PROMPT=0`.
- Input is `/dev/null`. A command that reads input gets end of file: `git commit` without `-m` stops with "Terminal is dumb, but EDITOR unset", `read` gets an empty line. A command that still waits (a `core.editor` that opens an app and waits) runs until you press Stop.
- Stop sends SIGTERM to the command and to every process it started (its process group).
- Lines arrive in chunks, at most ten times a second. The view keeps the last 5,000 lines; over that an orange line says "Showing the last 5000 of N lines. To see the first lines, add -n 50 or | head -50 to the command."
- Secrets are masked with `LogRedactor` (`Bearer …`, JWTs, `token=…`, `password: …`), in the view and in the Output tab.
- After a command with a part that starts with `git` (also when you stopped it) the Git tab, its changes and history, and Worktrees read the repository again (`AppEvent.branchesChanged`).
- A non-zero exit or a failed start adds an activity line with the program name and the folder only ("git exited with code 128"), not the whole command.

The ⌘K palette runs a command too: type `>` and the command, then Return (see [the palette](palette.md)).

## Config

The panel reads no `.devhub` field. Config scripts and commands appear in it like every other process: a `run.script` or `run.command` action, a header script, a source script of a custom tab, `build.command`, `run.command`, the simulator status script and the worktree bootstrap script. See [Actions](../extensions.md#3-actions) and [Script line protocol](../extensions.md#7-script-line-protocol).

## Saved preferences

| Key | What it keeps | Default |
|---|---|---|
| `output.visible` | Whether the panel is open | closed |
| `output.showsReads` | The "Show reads" box | off |
| `output.follows` | Follow: `on` or `off` | on |
| `output.opensOnFailure` | "Open When a Command Fails" in the filter menu | off |
| `output.height` | The height of the panel in points | 260 |
| `output.mode` | The shown tab: `output` or `commandLine` | `output` |
| `commandLine.history` | The last 50 commands of the Command Line tab, oldest first. A command with a word such as `token`, `password` or `secret` is not saved | empty |

The entries and the output of the command line are not saved. The search text, "Failed only" and the expanded entries are not saved either.

## Limits

- The log keeps the last 300 entries and the last 4,000 lines of each entry, in memory only. "… N earlier lines dropped" shows when lines were removed.
- An argument longer than 160 characters is cut with `…`. An argument with a line break (for example a GraphQL query) shows as `'…script…'`.
- The height is capped by the window: in a small window the panel shows less than the saved height, and the saved value comes back in a taller window.
- DevHub does not change the output of a shown command. Only the secret and app log kinds are hidden.
- `xcrun simctl boot` on a booted simulator shows a red row (exit code 149) although the run continues (`docs/STATUS.md`, known gaps).
