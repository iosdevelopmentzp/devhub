---
name: build-and-run
description: "Build, test, smoke-run and install DevHub from the command line: Scripts/build.sh, test.sh, run.sh, install.sh, smoke.sh, the layer and anonymity checks, headless snapshots, the DEVHUB_* debug launch switches, the build settings that matter, and fixes for common xcodebuild, swift test and menu bar app problems."
---

# Build and Run

## Commands

| Command | Result |
|---|---|
| `Scripts/build.sh [Debug\|Release]` | `check-layers.sh` (`layers: ok`), `check-anonymous.sh` (`anonymous: ok`), `check-dependencies.sh` (`dependencies: ok`), then `xcodebuild -quiet` into `DerivedData/` (or `DEVHUB_DERIVED_DATA`) for the arch of this Mac; prints the `.app` path. A failed build prints `build: failed (<code>)` and exits with the code of `xcodebuild`. `SKIP_LAYER_CHECK=1` skips the layer check while you iterate |
| `Scripts/test.sh [args]` | `swift test -q` on `Packages/DevHubKit`, one summary line. `--skip integration` skips the process suites, `--filter <Suite>` runs one suite |
| `Scripts/smoke.sh` | starts the Debug build for 3 s and prints `alive` or `dead` |
| `Scripts/snapshot.sh <out folder> <name> [ENV=VALUE …]` | starts the Debug build (of `DEVHUB_DERIVED_DATA`, default `DerivedData/`) on the mock ports with `DEVHUB_OPEN_PANEL=1`, `DEVHUB_SNAPSHOT=<out folder>/<name>.png` and `DEVHUB_SNAPSHOT_DELAY=3`, waits for the picture (up to 40 s), stops the app by its absolute path and prints the path of the picture. The `ENV=VALUE` pairs come last, so they can change the delay. It does not build |
| `.github/workflows/ci.yml` | GitHub Actions (`macos-26`): the same checks on a clean machine for each push of `main` and each pull request. The anonymity check runs with the built-in patterns only |
| `Scripts/run.sh` | Debug build, quits the running copy of this build, opens the new one |
| `Scripts/install.sh` | Release build into `DerivedData/Install/`, copied to `/Applications/DevHub Generic.app` and opened. It copies the new app to `DevHub Generic.app.new` first, then stops the running copy (by its path) and swaps the folders. `DEVHUB_INSTALL_PATH` sets another target. `DEVHUB_SIGN_IDENTITY` or `~/.config/devhub/sign-identity` signs the app with a local identity, so macOS keeps its permissions after an update. It also creates the build clone `~/Library/Application Support/DevHub Generic/source` (`DEVHUB_SUPPORT_DIR` moves the folder) when it is missing and writes `update/installed.json` after the install. With `UPDATE_STATUS_FILE` set it writes the phases `building`, `installing` and `done` to that file |
| `Scripts/update.sh` | the self-update, run by the app from the build clone (ADR 014): a lock file with its pid in `update/update.lock`, `fetching` in `status.json`, `git fetch` and `reset --hard origin/main` (`DEVHUB_UPDATE_BRANCH`), then the `install.sh` of the clone. Output: `update/update.log`. `Scripts/update-status.sh` holds the shared JSON writer |
| `Scripts/make-launcher.sh` | creates `DevHub Launcher.app` (AppleScript) in the repo root that runs `run.sh`. Not committed |
| `Scripts/generate-example-config.sh` | rewrites `DevHubDomain/Policies/ExampleConfig.swift` from `docs/examples/devhub/` |

A clean build prints `layers: ok`, `anonymous: ok` and the app path. Any other line is an error or a warning: fix it before the next step. When a build fails, filter the output: `Scripts/build.sh 2>&1 | grep -E "error:" | sed 's#.*/Sources/##' | sort -u`.

The scripts stop only the build of this repository: `pkill -f "^$APP/Contents/MacOS/DevHub"`. Another app called DevHub on the same machine keeps running.

## Before every commit

1. `Scripts/build.sh` is clean.
2. `Scripts/test.sh` prints `Test run with … passed`.
3. `Scripts/smoke.sh` prints `alive`.
4. A change to a view: look at it with `Scripts/run.sh` or a headless snapshot.

## Look at the UI without a screen

```sh
APP=DerivedData/Build/Products/Debug/DevHub.app
DEVHUB_PROJECT=/path/to/a/throwaway/repo DEVHUB_OPEN_PANEL=1 DEVHUB_TAB=git \
DEVHUB_SNAPSHOT=/path/in/scratchpad/git.png DEVHUB_SNAPSHOT_DELAY=3 "$PWD/$APP/Contents/MacOS/DevHub" &
for i in $(seq 1 40); do [ -f /path/in/scratchpad/git.png ] && break; sleep 0.25; done
pkill -f "^$PWD/$APP/Contents/MacOS/DevHub"
```

`Scripts/snapshot.sh` does the same on the mock ports in one line. A picture run shows the panel for a second and takes the keyboard focus, so take all pictures in one batch at the end of the work, one run at a time:

```sh
Scripts/build.sh
OUT=/path/outside/the/repository
Scripts/snapshot.sh $OUT git DEVHUB_TAB=git
Scripts/snapshot.sh $OUT git-640 DEVHUB_TAB=git DEVHUB_PANEL_SIZE=640x820
Scripts/snapshot.sh $OUT pull-request DEVHUB_PULL_REQUEST=1842 DEVHUB_SNAPSHOT_DELAY=5
Scripts/snapshot.sh $OUT home-window DEVHUB_TAB=home DEVHUB_WINDOW_MODE=window
```

Start the app with its absolute path, as above. `pkill -f "^…"` matches the command line, so a copy started as `DerivedData/…/DevHub` (a relative path) is never found and keeps running with its own menu bar icon. Check with `pgrep -fl "Contents/MacOS/DevHub"` before you leave a session.

Then read the picture. Snapshot trap: SwiftUI does not redraw a panel that is covered by other windows, and `cacheDisplay` does not draw some controls (a prominent button looks empty). Check the result on the command line as well.

Use a throwaway repository for anything that runs actions or git steps: `git init`, one commit, a bare remote (`git init --bare upstream.git`, `git remote add upstream …`, `git push -u upstream main`), and a `.devhub/project.json`.

## Debug launch switches

Debug builds only. `DevHubComposition/Debug/DebugLaunch.swift` reads them and calls the `debug…` methods in `DevHubPresentation/Shared/PresentationAssembly+Debug.swift` and `+DebugGitOps.swift`. The switches after `DEVHUB_OPEN_PANEL` need `DEVHUB_OPEN_PANEL=1`.

| Switch | Effect |
|---|---|
| `DEVHUB_PROJECT=<path>` | adds and selects a project (saved) |
| `DEVHUB_UPDATE_STATE=available\|running\|failed` | puts the footer update button into that state (mock ports; sample commits, "Building · 1:20", a failure with a log) |
| `DEVHUB_PULL_REQUEST=<n>` | shows the Pull Requests tab and opens request `n` |
| `DEVHUB_PULL_REQUEST_WINDOW=1` | with `DEVHUB_PULL_REQUEST`: opens the request in its own window instead of the panel; `DEVHUB_SNAPSHOT` draws that window |
| `DEVHUB_REVEAL_FILE=<path>` | with `DEVHUB_PULL_REQUEST`: once the details are loaded (up to 60 s), opens the diff of that file and scrolls to it; `*` opens every file |
| `DEVHUB_BENCH_PR=<files>x<lines>` | mock ports only: the mock request has that many synthetic Swift files with that many changed lines each (`54x300`, `8x1500`) instead of the sample diffs (`MockData+Bench.swift`) |
| `DEVHUB_SCROLL_BENCH=<json path>` | with `DEVHUB_PULL_REQUEST_WINDOW=1`: measures the request window and writes a JSON report, then quits. Main thread busy time per step (`RunLoopMeter`): slow scroll (250 steps of 40 pt), fast scroll (200 steps of 450 pt), 20 key presses in the comment box and 7 in the file filter, 10 CI history toggles, mapper calls, view count and memory (ADR 021). Use an optimized build with `-DDEBUG` and `DEVHUB_REVEAL_FILE='*'`. `DEVHUB_BENCH_QUICK=1` skips the scroll phases, `DEVHUB_BENCH_SCROLL_ONLY=1` stops after them, `DEVHUB_BENCH_SETTLE=<seconds>` waits that long after the load (default 5) |
| `DEVHUB_TICKET=<key>` | reads the config and the tickets, then opens the details of that ticket in Utils → Tickets (use with `DEVHUB_TAB=utility.tickets`; `ABC-123` with the mock ports) |
| `DEVHUB_FIND=<text>` | with `DEVHUB_PULL_REQUEST`: once the details are loaded, puts the text into the find field of the request and goes to the first match (opens its file, scrolls to its line) |
| `DEVHUB_DIFF_LAYOUT=unified\|sideBySide` | sets the saved diff layout of the Pull Requests details |
| `DEVHUB_PORTS=mock` | starts the app on `PresentationAssembly.preview()`: mock ports, an in-memory store and the sample projects, nothing saved. With `DEVHUB_OPEN_PANEL=1 DEVHUB_PULL_REQUEST=1842` the details show the mock CircleCI workflow with durations, steps, artifacts, the auto re-run menu, the diagnostics menu and one earlier run; the request list shows the "on hold" tag, Home the approval line of the Today card, and the Git tab the CircleCI line of the branch (`MockData+CI`). The Git tab shows a failed push card and the footer a running script (`seedOperations` in `PresentationAssembly+Preview.swift`); the run bar shows the crash of `MockData.crashReport` |
| `DEVHUB_PANEL_SIZE=<width>x<height>` | sets the panel size (`640x820`), kept within the minimum 640 × 560 and the screen. It is the saved size, so with the real ports it stays after the run; with `DEVHUB_PORTS=mock` nothing is saved. Window mode keeps its own saved frame. A value it cannot read is a failure line in the activity log |
| `DEVHUB_CLIPBOARD=on` | turns the clipboard history on (Utils → Clipboard), so a picture shows the list instead of the off state |
| `DEVHUB_WINDOW_MODE=panel\|window` | sets the window mode (saved). In window mode `DEVHUB_OPEN_PANEL` shows the main window and `DEVHUB_SNAPSHOT` draws it |
| `DEVHUB_RUN_ACTION=<id>[,<id>]` | runs config actions with their default inputs |
| `DEVHUB_REQUEST_ACTION=<id>` | opens the input prompt of one action on Home |
| `DEVHUB_GIT_SECTION=<Local\|Remote\|History\|Reflog\|Changes\|Hidden\|Stash>` | selects a section of the Git tab (saved) |
| `DEVHUB_GIT_SCOPE=<all\|mine>` | shows All or Mine in Local and Remote of the Git tab (saved per project) |
| `DEVHUB_GIT_EXPAND=stash:<index>\|commit:<hash>` | once the repository is read, expands that stash or commit row and the diff of its first file |
| `DEVHUB_GIT_OPS=<step>,<step>` | runs git and worktree steps and waits until the stores are idle after each one: `fetch`, `pull`, `push`, `forcepush`, `rebase`, `continueop`, `abortop`, `updatebase`, `stash:<msg>`, `popstash`, `switch:<b>`, `switchstash:<b>`, `update:<b>`, `delete-branch:<b>`, `checkout-remote:<remote/b>`, `select:<path>\|main` (sets the active checkout of the header), `stage:<path>`, `unstage:<path>`, `discard:<path>`, `stageall`, `unstageall`, `commit:<msg>`, `commitpush:<msg>`, `amend:<msg>`, `action:<id>`, `wt-create:<b>`, `wt-delete:<b>`, `wt-prune`, `wt-fetch`, `sleep:<s>`. It writes to the repository: use a throwaway one |
| `DEVHUB_BUILD_RUN=<udid or name>` | runs Build & Run on that simulator and waits until it ends; `DEVHUB_BUILD_PROFILE=<id>` picks a launch profile, `DEVHUB_LAUNCH_ID=<id>` sets the launch identity of that simulator, `DEVHUB_BUILD_BRANCH=<branch>` builds that branch once, without a change of the build source (a worktree is created when it has no checkout; with `DEVHUB_BUILD_LAST=1` the branch is pinned first), `DEVHUB_BUILD_LAST=1` runs Run Last Build instead (no `xcodebuild`) |
| `DEVHUB_BUILD_PIN=<main\|worktree path\|branch\|context>` | reads the worktrees, then pins the build source of the Run bar (saved per project with the real ports); `context` removes the pin. For a picture of the orange badge: `Scripts/snapshot.sh $OUT simulators-pinned DEVHUB_TAB=simulators DEVHUB_BUILD_PIN=<branch of a mock worktree>` |
| `DEVHUB_MOCK=<udid or name>,<off\|passthrough\|mock>[,<set name>]` | sets the mock server mode (and the set) of that simulator, runs Apply & Relaunch and selects the simulator in the Network tab |
| `DEVHUB_LOG_STREAMS=<udid or name>[,<udid or name>]` | starts a log stream on each simulator; the Logs tab shows one chip per stream |
| `DEVHUB_OPEN_PANEL=1` | opens the panel at launch |
| `DEVHUB_TAB=<id>` | selects a tab (saved): a built-in id, `utility.compressVideo`, `utility.tickets`, `utility.disk`, `utility.ports`, `utility.environment` or `tab.<id>`; a tab placed in Utils opens Utils on it |
| `DEVHUB_PALETTE=<query>` | opens the command palette with that text (empty text is allowed) |
| `DEVHUB_SHOW_OUTPUT=1` | opens the Output tab of the bottom panel (saved) |
| `DEVHUB_COMMAND_LINE=<command>` | reads the worktrees and the Git state, then shows the Command Line tab (saved) and runs the command there with the real ports. It runs in the checkout of the selected project: use a read-only command or a throwaway repository |
| `DEVHUB_SNAPSHOT=<png path>` | writes a picture of the panel |
| `DEVHUB_SNAPSHOT_DELAY=<seconds>` | waits longer before the picture (default 1) |

## Build settings that matter (app target)

| Setting | Value | Why |
|---|---|---|
| `ENABLE_APP_SANDBOX` | `NO` | shell commands |
| `CODE_SIGN_STYLE` | `Automatic`, no team | ad-hoc "Sign to Run Locally" |
| `INFOPLIST_KEY_LSUIElement` | `YES` | no Dock icon |
| `PRODUCT_BUNDLE_IDENTIFIER` | `devteams.DevHub` | keeps the preferences of the first generic app |
| `SWIFT_VERSION` | `6.0` | Swift 6 language mode |

The package sets its own Swift settings in `Packages/DevHubKit/Package.swift` (tools 6.2, upcoming features `MemberImportVisibility`, `InferIsolatedConformances`, `NonisolatedNonsendingByDefault`). Never touch the file reference sections of `project.pbxproj`.

## Common problems

| Symptom | Fix |
|---|---|
| tests read wrong enum values or the test process dies with signal 6 right after an enum change | `rm -rf Packages/DevHubKit/.build`, then `Scripts/test.sh` again |
| `Fatal access conflict detected` in a test run | a closure changed a list that is being changed; look for a `deinit` that unsubscribes while `AppEvents` removes a handler |
| `… is not available due to missing import of defining module` | `MemberImportVisibility`: import the module that defines the member |
| a store test times out right after a build | the main actor is busy; `waitUntil` waits 10 s by default, never shorten it |
| `anonymous: …` lines | a name, bundle ID, suite or host that is not a sample value; see `.claude/rules/anonymity.md` |
| build ok, nothing visible | menu bar app: look for the icon; `pgrep -f "$PWD/DerivedData"` confirms it runs |
| `resource fork, Finder information, or similar detritus not allowed` | `xattr -cr DevHub/` |
| a script is blocked after a copy | `xattr -d com.apple.quarantine <file>` |
| preview fails to render | the preview needs `.previewEnvironment()` |
| Accessibility prompt again after a rebuild | expected with ad-hoc signing; allow DevHub again in System Settings |
