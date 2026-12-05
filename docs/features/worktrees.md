# Worktrees

The Worktrees tab (⌘4) lists the git worktrees of the project. A worktree is a second folder with its own checkout of the same repository. You can work on two branches at the same time without a switch.

Code: `Packages/DevHubKit/Sources/DevHubPresentation/Features/Worktrees/`, `DevHubData/Git/ShellWorktreeRepository.swift`, `DevHubDomain/UseCases/CreateWorktreeUseCase.swift`, `RemoveWorktreeUseCase.swift`, `CleanFinishedWorktreesUseCase.swift`.

## What it shows

### Toolbar

One toolbar row directly over the list:

- The number of worktrees.
- `base <branch>` in grey: the base branch for new worktrees and for the merged check.
- `DerivedData <size>` in grey: the total Xcode DerivedData of the linked worktrees. The main checkout is not counted.
- Buttons: Fetch, Prune N (only when folders are missing), Clean Finished (N)…, then the filter field and New….

When this does not fit in one row (the panel at 720 or 640 pt), the buttons and New… move to a second row on top, and the count, the base and the filter field stay in the row over the list. The confirmation of Clean Finished and the New… form (a card "New worktree") open under the toolbar. In a wide window the toolbar and the list are at most 880 pt wide and centred.

### List

The rows are in four groups:

| Group | What is in it |
|---|---|
| Main checkout | The project folder |
| In progress | Linked worktrees that are not finished, newest activity first |
| Finished · merged or remote branch deleted | The branch is merged into the base branch, or its remote branch was deleted |
| Missing folder | Git knows the worktree, but its folder is gone |

Each row has an icon and three lines:

1. An icon: house (main), branch (in progress), seal (finished), question mark (missing).
2. Line 1: the branch name, one status badge (`clean`, `N changed` or `folder missing`) and at most two attention tags. The attention tags are `needs bootstrap` (orange) and one of `merged into <base>` or `remote branch deleted` (purple); merged wins when both are true. `needs bootstrap` shows when the bootstrap marker exists in the main checkout but not in this worktree. A click runs the bootstrap script. While it runs, the row shows "Running <script>…" in its place.
3. Line 2: the path (relative to the main checkout when it is inside it), the short hash, and grey facts: `active` (blue, the active checkout of the header), `main`, `build source` (orange, only for a pin: the run bar is pinned to this checkout), `locked`, `not pushed`, `↑N ↓N`, the DerivedData size.
4. Line 3: the time and the subject of the last commit ("2 hr. ago · Add the login screen").

The row of the active checkout (ADR 023) has a highlighted background. The search field in the toolbar filters by name, path and last commit subject.

## Actions

An action below shows an operation card in the tray at the bottom of the tab: the steps with their state and time while it runs, and after a failure the failed step, the lines that explain it, Retry (when the action can run again), Copy Error and Full Output. See [Operations](output.md#operations).

### Toolbar

| Action | What it does | Command |
|---|---|---|
| Fetch | Downloads branches, then reads the list again | `git fetch --prune <remote>` |
| Prune N | Removes the entries of worktrees whose folder is gone | `git worktree prune` |
| Clean Finished (N)… | Asks first. Removes every finished worktree that is clean, not locked, not missing and not the build source. For each one it removes the worktree, its DerivedData folder and its local branch. The report counts only the DerivedData that was really removed | see "Delete" below, with both boxes on |
| New… | Opens a field for a branch name. Create makes the worktree (see below) | — |

### Where new worktrees go

The line under the branch field of New… shows the folder of the new worktree; its hint names the reason (the config key, the ignore rule, or the default). While new worktrees go next to the project, the line has "Keep Inside the Project". It adds two lines to `.git/info/exclude`:

```
# Worktrees created by DevHub
.worktrees/
```

Then git ignores the folder, `git status` of the main checkout stays clean, and new worktrees go to `<project folder>/.worktrees/<branch>`. `.git/info/exclude` is local to this clone and is never committed. Worktrees you already have stay where they are. To go back, remove the line from `.git/info/exclude`. A project that has `.worktrees/` in `.gitignore` works the same way without the button. The step is an operation card in the tray at the bottom of the tab and a line in Recent; a failure says why (for example a `!.worktrees/` rule in `.gitignore`).

### Create a worktree

New…, the Git tab, the Pull Requests tab and the command palette all use the same steps:

1. DevHub removes a `<remote>/` prefix from the name and checks it: `git check-ref-format --branch <branch>`.
2. The folder is `git.worktrees.folder/<branch>` when the field is set. Without it, the folder is `<project folder>/.worktrees/<branch>` when git ignores `.worktrees/` (`git check-ignore -q .worktrees/`), else a sibling of the project: `<project folder>-<branch>`. A `/` in the branch name becomes `-`. The New… form shows this folder under the branch field.
3. DevHub runs one of three commands in the main checkout:

   | Case | Command |
   |---|---|
   | A local branch with this name exists | `git worktree add <path> <branch>` |
   | Only `<remote>/<branch>` exists | `git worktree add --track -b <branch> <path> <remote>/<branch>` |
   | Neither exists | `git worktree add --no-track -b <branch> <path> <base>` |

4. DevHub copies each file of `git.worktrees.include` from the main checkout when it is missing in the new worktree.
5. DevHub runs the bootstrap script when the new worktree needs it, or always when `git.worktrees.bootstrap` is set without `git.worktrees.bootstrapMarker`.

### Bootstrap

The bootstrap script runs inside the worktree:

- an executable file runs as is: `<worktree>/<script>`;
- another file runs with the interpreter of its `#!` line: `#!/bin/bash` gives `/bin/bash <worktree>/<script>`, `#!/usr/bin/env bash` gives `/usr/bin/env bash <worktree>/<script>`;
- a file without a `#!` line runs with zsh: `/bin/zsh <worktree>/<script>`.

The output goes to the Output panel. A non-zero exit code shows a red Recent row "Bootstrap failed".

### Row actions

Hover buttons, the same items in the context menu (right-click):

| Action | What it does | Command |
|---|---|---|
| Make Active | Makes this checkout the active checkout of the header: Home, Git, scripts and the palette work there. Not shown for the active checkout or a missing folder | — |
| Build & Run… | Opens the simulator, profile and device ID picker, then builds this worktree once. The active checkout and the pin of the run bar stay | see the Simulators tab |
| Build & Run on Target Now (menu) | Builds this worktree once on the target simulator | see the Simulators tab |
| Run Tests | Runs the tests of this worktree on the target simulator. See "Run tests" below | `xcodebuild … test` |
| Pin as Build Source / Unpin Build Source (menu) | Pins the build source of the run bar to this checkout, or removes the pin so the run bar builds the active checkout again. Disabled on the active checkout ([Simulators](simulators.md#build-source)) | — |
| Open in Finder | — | `NSWorkspace.open` |
| Open in Xcode | Opens `xcode.container` in the worktree, else the first `.xcworkspace`, else the first `.xcodeproj` | `open -a Xcode <container>` |
| Open in Terminal | Opens the terminal app from Settings | `open -a <terminal> <path>` |
| Start AI Session Here → Claude Code, Copilot CLI (menu) | Opens the terminal app from Settings in the worktree and starts a new session ([AI](ai.md)) | `claude` or `copilot` |
| Copy Path, Copy Branch Name (menu) | — | — |
| Run `<bootstrap script>` (menu) | When `git.worktrees.bootstrap` is set | see "Bootstrap" |
| Config actions (menu) | Actions with the `worktrees.row` placement. They get `DEVHUB_WORKTREE_PATH`, `DEVHUB_BRANCH` and `DEVHUB_ROW_ID` (the path). Inputs open under the row | see [Placements](../extensions.md#33-placements) |
| Delete Worktree… | Not for the main checkout or a missing folder. See below | — |

### Run tests

The checkmark button (hover) and "Run Tests" (menu) run the tests of the worktree. Not for a missing folder or a `kind: command` project. One run per worktree at a time; other worktrees can test at the same time.

1. DevHub boots the target simulator of the run bar. Without a target, a red Recent row says "No simulator for the tests".
2. It runs `xcodebuild <-workspace|-project> <container> -scheme <scheme> -configuration <configuration> -destination id=<udid> -resultBundlePath <bundle> test` inside the worktree, with the scheme and configuration of the run bar. The container is `xcode.container`, else the first `.xcworkspace`, else the first `.xcodeproj` of the worktree. The bundle goes to `<temp>/DevHub-tests/<scheme>-<timestamp>.xcresult`; the newest ten bundles are kept.
3. A card under the row shows the current step (build steps, then "Running tests"), live counts, and after the run: `N passed · M failed · K skipped · <time> · <simulator>`. Each failed test shows its name, `File.swift:line` and the message; a click opens the file at that line in the editor from Settings. The title is "Tests · <scheme>" and a badge on the right says Running, Passed, N failed or Did not run. When the build broke and no test ran, the card shows the compiler errors. The failed tests come first, then the compiler errors, then "Slowest tests".
4. When the run ends, DevHub reads the bundle (`xcrun xcresulttool get test-results tests --path <bundle>`): the counts and the failed tests come from it now (the text output was only the live view), with the message, `File.swift:line` and the file found in the worktree. When a test failed, DevHub exports the attachments (`xcrun xcresulttool export attachments --path <bundle> --output-path <temp>/DevHub-tests/Attachments/<bundle name>`) and shows the ones of each failed test under it: images as pictures (snapshot tests attach the reference, the failure and the diff), other files by name; a click opens the file. The folder goes away with its bundle. "Slowest tests" (folded) lists the ten slowest tests with their time; a click opens the test file. A bundle that cannot be read leaves the text result and adds a red Recent row.
5. "Run Again" starts the same run; "Run N Failed Tests Again" runs only the failed tests of the bundle (one `-only-testing:<target>/<class>/<test>` each); "Open Results in Xcode" opens the `.xcresult` bundle; "Fix with AI" (after a run with failed tests or compiler errors) writes them into a prompt file (`~/.devhub/prompts/fix-tests-<worktree>.md`) and starts Claude Code or Copilot CLI in the terminal inside the worktree with the command from `ai.commands`; the stop button cancels (`xcodebuild` gets SIGTERM); the × button hides the panel.
6. The full `xcodebuild` output is in the Output panel. A Recent row and a notification (when the panel is closed) report the result.

DevHub reads both XCTest lines (`Test Case '-[Module.Suite test]' passed (0.1 seconds).`, `/path/File.swift:42: error: -[…] : message`) and Swift Testing lines (`✔ Test "name" passed after 0.1 seconds.`, `✘ Test "name" recorded an issue at File.swift:42:9: message`). Swift Testing prints only the file name; DevHub finds the file in the worktree (hidden folders, `Pods`, `Carthage`, `DerivedData`, `build` and `node_modules` are skipped). An unresolved file shows without a link.

### Delete

Delete asks first, inside the row. The confirmation shows warnings:

- "N uncommitted changes will be lost" when the worktree has changes;
- "The branch was never pushed" or "N commits are not pushed";
- "The worktree is locked".

It has two boxes:

| Box | Default | Command |
|---|---|---|
| Delete DerivedData (size) | on (disabled when no DerivedData folder is found) | removes the folder inside the Xcode DerivedData folder |
| Delete branch `<branch>` | on for a finished worktree, off for the others | `git branch -d <branch>` (refuses a branch that is not fully merged) |

The worktree itself is removed with `git worktree remove <path>`. A worktree with changes or a lock gets `git worktree remove --force --force <path>`.

DevHub finds the DerivedData folder of a checkout by the `WorkspacePath` value in `info.plist` of each folder under `~/Library/Developer/Xcode/DerivedData` (or the custom location set in Xcode). It measures the size with `du -sk <folder>`.

### Reads

- `git worktree list --porcelain`
- `git symbolic-ref --short refs/remotes/<remote>/HEAD` (the base branch when `git.baseBranch` is not set)
- `git branch --merged <base> --format=%(refname:short)`
- `git for-each-ref --format=… refs/heads` (upstream, ahead, behind, gone)
- for each worktree: `git status --porcelain=v2` and `git log -1 --format=%s%n%ct`

DevHub reads the list each time the panel opens, after a branch change in another tab, and after a config change to the git settings.

## Config

| Field | Effect | Reference |
|---|---|---|
| `git.remote` | The remote of Fetch and of the remote branch check | [`project.json`](../extensions.md#2-projectjson) |
| `git.baseBranch` | The base of new branches and of the merged check | [`project.json`](../extensions.md#2-projectjson) |
| `git.worktrees.folder` | Where new worktrees go; without it, `.worktrees/` inside the project when git ignores that folder, else next to the project | [`project.json`](../extensions.md#2-projectjson) |
| `git.worktrees.include` | Files copied from the main checkout into a new worktree | [`project.json`](../extensions.md#2-projectjson) |
| `git.worktrees.bootstrap` | The script that prepares a new worktree | [`project.json`](../extensions.md#2-projectjson) |
| `git.worktrees.bootstrapMarker` | The file that shows that a worktree is prepared | [`project.json`](../extensions.md#2-projectjson) |
| Actions with `worktrees.row` | Items in the row context menu | [Placements](../extensions.md#33-placements) |
| `refresh: ["worktrees"]` | Reads the list again after an action | [Actions](../extensions.md#3-actions) |

## Saved preferences

The Worktrees tab saves no preferences of its own. It uses `terminal` from `app.settings` for Open in Terminal. The `build source` tag comes from the pin of the run bar of the Simulators tab (`build.source.<project id>`).

## Limits

- `git.worktrees.include` copies plain paths only. An entry with `*` is skipped. A file that already exists in the worktree is not replaced.
- Run tests uses the scheme of the run bar. A separate test scheme can be picked there first; there is no `xcode.testScheme` field yet. A failed test without a target in the bundle cannot be run again alone.
- `needs bootstrap` needs three things: the script exists in the worktree, the marker exists in the main checkout, and the marker is missing in the worktree.
- The confirmation text of Clean Finished says that the local branches are removed. `git branch -d` still refuses a branch that is not fully merged; the report then says "branch kept".
- The context menus of rows were checked by tests only (`docs/STATUS.md`).
