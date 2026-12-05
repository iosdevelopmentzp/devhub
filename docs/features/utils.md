# Utils tab

The Utils tab holds the tools that do not belong to a project, the custom tabs of the `.devhub` folders, and every built-in tab the user moved out of the tab bar. A row of sub-tabs at the top chooses one; the selected sub-tab has accent text and a line under it, so it does not look like a main tab (ADR 022 D6). The choice is saved (`utils.selection`). The row of sub-tabs has no filter field: each tool has its filter in the row directly over its own list, and the prompt starts with "Filter". When the sub-tabs do not fit, the row scrolls sideways. The plan and the decisions of the tools are in ADR 009.

A new tool is one line in `UtilityCatalog.tools` (`Features/Utils/UtilityCatalog.swift`): its id, title, icon, filter prompt and view. The order of that list is the default order of the tools. `UtilityID` reads a saved id back only when the catalog has that tool.

Source: `Packages/DevHubKit/Sources/DevHubPresentation/Features/Utils/`, `Shell/TabLayout.swift`, `Shell/TabPlacementMenu.swift`, `Shared/Navigator.swift`, `DevHubData/Video/`, `DevHubDomain/Policies/VideoCompressionPolicy.swift`, `DevHubDomain/Repositories/VideoCompressionRepository.swift`.

| Tool | What it does |
|---|---|
| Compress Video | makes a screen recording or any video much smaller with ffmpeg, next to the original |
| Tickets | the Jira tickets of the project through `jira-cli`: mine, sprint, reported, watching or the whole project; group, sort and filter; details with comments; Start, Move to, Assign to Me, Add Comment, the branch name, the link (ADR 016) |
| Disk | scans the Xcode, simulator and package manager folders and deletes what you select (ADR 020) |
| Environment | what is set up on this Mac for development: problems with a fix, tools and versions, the PATH of the terminal and of DevHub, Homebrew, the shell start files (ADR 033) |
| Ports | which process listens on which TCP port, to which project or worktree it belongs, and a button that stops it (ADR 031) |
| a custom tab | the sections of a `.devhub/tabs/<id>.json` file ([Custom tabs](custom-tabs.md)) |
| a moved built-in tab | the same screen as in the tab bar, for example Logs or Network |

## Tab layout

- The tab bar holds Home, the built-in tabs, Utils, then the tabs placed in the bar. Utils holds the sub-tabs in the order: moved built-in tabs, the tools, custom tabs. That is the default order; the user can change it.
- **Drag a tab** in the tab bar or a sub-tab in Utils to change the order. The tab takes the place of the tab it is dragged over, at once. Every tab of the bar can be dragged, Home and Utils too. Dropping a movable tab on a tab of the other bar moves it there, before that tab; Home and Utils stay in the bar. A tab added later (a new custom tab) goes to the end of its bar. **Reset Tab Order** in the context menu of a tab goes back to the default order; it shows only when the order was changed. A right-click move into the other bar after a reorder puts the tab at the end there.
- Right-click a tab button in the tab bar: **Move to Utils**. Right-click a sub-tab button in Utils: **Show in Tab Bar**. The moved tab stays on screen in its new place. Home and Utils do not move. The hint of a button names the action.
- The choice is saved for the user, for every project, under `tabs.layout` (`tab.<id>` to `bar` or `utils`) and the order under `tabs.order` (the raw ids, both bars in one list). It wins over the `placement` field of a custom tab file. A custom tab without `placement` starts in Utils.
- ⌘1 to ⌘9 follow the positions in the tab bar, so a move or a drag changes the numbers. Sub-tabs have no shortcut; the ⌘K palette lists every tab of both places and opens it where it is.
- A notification, a palette entry or a row action that opens a moved tab (for example "Open the Logs tab") opens Utils on that sub-tab. The filter field and its saved text follow the shown sub-tab. A tool moved to the tab bar shows the same screen, with its filter over its list.
- `DEVHUB_TAB` takes a sub-tab too: `utility.compressVideo`, `utility.disk`, `utility.ports`, `tab.<id>`, or a built-in id. The Debug build opens Utils on it when the layout puts it there.

## Tickets

Source: `Features/Utils/Tickets/`, `DevHubData/Jira/`, `DevHubDomain/Models/Tracker/`, `Policies/TrackerSettingsPolicy.swift`, `TrackerQueryPolicy.swift`, `TrackerBranchPolicy.swift`, `Repositories/IssueTrackerRepository.swift`. The plan and the decisions are in ADR 016.

The tab reads Jira through the `jira` tool of `jira-cli`, with the user's own login. `jira` reads the token from `JIRA_API_TOKEN`, then `~/.netrc`, then the keychain item `jira-cli` whose account is the `login` of `~/.config/.jira/.config.yml` (checked in the source of 1.7.0). A menu bar app does not inherit the shell, so when `jira` fails to log in, DevHub reads `JIRA_API_TOKEN`, `JIRA_AUTH_TYPE` and `JIRA_CONFIG_FILE` from a login `zsh` that sources `~/.zshrc` (its output goes to `/dev/null`, 10 s at most, the output of that read is never recorded) and runs `jira` again with them. After one success it passes them to every `jira` call of the app run. The values live only for one call and are never stored. A personal access token on Jira Server or Data Center needs `auth_type: bearer` in the config or `JIRA_AUTH_TYPE=bearer`. Set-up once: `brew install jira-cli`, a token, `jira init`, and the token in one of the three places (`security add-generic-password -s jira-cli -a <login> -w` asks for it, so it does not stay in the shell history).

1. **Which project.** `tracker` in `project.json` ([extensions.md §2](../extensions.md#2-projectjson)): `kind`, `project`, `statuses`, `startStatus`, `filter`, `branchFormat`. Without `tracker.kind`, a `git.ticketURL` that points at Jira turns the tab on. A project without a tracker shows "No tracker for this project" with the config line to add.

2. **The toolbar.** Two rows over the list. The upper row holds the scopes as segments (a grey track with a white thumb), each scope inside the project of `tracker.project` or of the `jira` config, 50 tickets at most; when the page is full, "Show up to 100 tickets" at the end of the list reads it again with `--paginate 0:100`:

   | Scope | JQL before the status clause |
   |---|---|
   | Mine | `assignee = currentUser()` |
   | Starred | `issuekey in (<starred keys>)`, alone: no status clause, no `tracker.filter`; nothing is read without a starred key |
   | Recent | `issuekey in issueHistory()`, the tickets you opened last in Jira |
   | Sprint | `sprint in openSprints()` |
   | Reported | `reporter = currentUser()` |
   | Watching | `watcher = currentUser()` |
   | Project | none |

   The lower row, directly over the list: the count, the green chip of the tool ("jira 1.7.0", the login in its hint), "read 5 min. ago" (when the shown list was read from Jira; hidden first when the row is too narrow, then the chip), the filter field, the view menu and Refresh (reads the list and checks the tool again). The status clause is `statusCategory != Done`, or `(statusCategory != Done OR updated >= -14d)` with "Done in the last 14 days" on. The view menu: **Group by** Status (In progress, To do, Other, Done), Type (most tickets first), Assignee (by name, Unassigned last) or Priority (Highest to Lowest, other names, then No priority); **Sort by** Last updated, Newest or Priority (`--order-by updated|created|priority`); the done toggle; **Types** with a check per type of the loaded tickets; Reset View. Its icon is filled and blue while a filter is on. Scope, order, done toggle, grouping and hidden types are saved (`utils.tickets.scope`, `.order`, `.includesDone`, `.grouping`, `.hiddenTypes`). The filter field filters by key, summary, status, assignee, type and labels. When the type filter hides every ticket, the list says so and offers Show All Types.

   **The cache.** The list of each view (scope, order and the done toggle) and the details of each opened ticket are saved per project (`utils.tickets.cache.lists.<project>`, the last 8 lists; `utils.tickets.cache.details.<project>`, the last 30 tickets). The tab shows the saved list at once and reads Jira in the background; a scope change shows the saved list of that scope first, then reads. When a read fails while an old list is shown, a red bar over the list names the error and offers Retry; without an old list the message replaces the list. The ready state of `jira` (version and login, `utils.tickets.tool`) is saved too, so a refresh runs `jira issue list` alone. `jira version` and `jira me` run again on Refresh, on Check Again, after a failed read, and while the tool is not ready.

   **Stars.** The star in the hover buttons, or Star in the context menu, marks a ticket (`utils.tickets.starred.<project>`). Starred tickets show a yellow star next to the key, sit in a Starred section at the top of every list, and fill the Starred scope, which asks Jira for exactly those keys, done ones included.

3. **The tool chip and card.** The first time the panel opens on the tab, DevHub looks for `jira`, its config file (`~/.config/.jira/.config.yml`) and the login (`jira me`); later opens skip the check while the saved state is ready. While all is fine, the tool is a chip in the toolbar; only a problem shows the full card over the list (`TrackerToolModel.showsChip`).

   | State | Chip or card |
   |---|---|
   | looking | grey chip "Looking for jira…" with a pulsing icon |
   | ready | green chip `jira 1.7.0`, the login in its hint |
   | missing | orange "jira is not installed", `brew install jira-cli` to copy, Check Again |
   | no config file | orange "jira is not set up", `jira init` to copy, the bearer hint for a personal access token, Check Again |
   | no token, or the server did not take it | orange "jira cannot log in": the three token places, the `~/.zshrc` read, `auth_type: bearer`, and `security add-generic-password -s jira-cli -a <login of the jira config> -w` to copy, Check Again |
   | another failure | red "jira failed" with the message, Check Again |

4. **The list.** A row: the type icon (bug red, story green, epic purple, task blue, other grey), a yellow star when starred, the key (click to copy), the summary; under them one status badge with an icon (grey to do, blue in progress, green done), then at most two attention tags, then grey facts. The priority is an attention tag only when it is high (red Highest, Blocker, Critical; orange High, Major); any other priority is a grey fact. The due date ("Due Nov 18, 2026") is a red attention tag only when the day has passed and the ticket is not done; else it is a fact (orange text when it is today). The first two labels and "+N" with the rest in its hint, the assignee and "updated 2 hr. ago" are facts. The rule is in `TicketRowMapper`. On hover: **Star**, **Start** (`jira issue move <key> <startStatus>`, hidden when the ticket is already there or done), **Copy Branch Name** (`tracker.branchFormat`, for example `feature/ABC-123-login-button-stays-disabled`), **Open in Browser**. The context menu: Show Details, Star or Unstar, Open in Browser, Copy Key, **Copy Key and Summary** (`ABC-123 Login button stays disabled`), Copy Branch Name, Copy Link, **Assign to Me** (not in Mine), **Unassign** (`jira issue assign <key> x`, when the ticket has an assignee), **Watch** (`jira issue watch <key> <login>`), Start and **Move to** with every status of `tracker.statuses` except the current one. A move, an assign, an unassign or a watch shows a spinner in the row, logs ("Moved ABC-123 to In Review", "Assigned ABC-123 to you", "Removed the assignee of ABC-123", "Watching ABC-123") with the command, toasts, and reads the list again; a failure logs and toasts the reason.

5. **The ticket page.** A click on a row opens the page of the ticket (`jira issue view <key> --raw`). It moves in from the right over the list (`Motion.standard`); the list stays under it with its scroll position. On top, outside the scroll: "‹ Tickets" (a click or Esc goes back), the key (click to copy) and a More menu (Copy Key, Copy Key and Summary, Unassign, Move to). Under it: the type icon and the summary in 20 pt, the status badge, the attention tags and the facts of the row, then a row of buttons that lose their titles first from the right when the width is short: **Add Comment**, **Start**, **Assign to Me** (`jira issue assign <key> <login from jira me>`, not in Mine), **Watch** (hidden when you already watch the ticket), **Star** or Unstar, **Copy Branch Name**, **Copy Link**, **Open in Browser** (`TicketPageActionMapper`). Then section cards, at most 680 pt wide: **Description** (12 lines, then Show all; "Reported by", "created", "Resolved: Fixed", the due date, the labels, components and fix versions; the attachment names; the watchers, "3 watchers, you watch this ticket"), **Links** with their count (Parent, Sub-tasks, Linked tickets with their relation, "blocks" or "is blocked by", the status and an open button), **Time** ("Logged 1h 30m of 4h, 2h 30m left") and **Comments**: a bubble per comment with an avatar, the author and the time; the last 5 at first, "Show 3 earlier comments" opens the rest. A Jira Server answer has plain text; a Cloud answer has a document that DevHub turns into text (paragraphs, lists with •, mentions, links, emoji). Add Comment opens a field at the end of the Comments card and scrolls to it (⌘↩ sends, Esc cancels; `jira issue comment add --no-input -- <key> <text>`, then the details are read again). While the field is open, the back row is off, so the first Esc cancels the comment and the second goes back. Saved details show at once, and each opening reads them again in the background. A list read while the page is open updates its header; when the ticket left the list, the page keeps the last values. `DEVHUB_TICKET=<key>` opens the page in a Debug build.

6. **Commands.** `jira version`, `jira me`, `jira issue list -q <jql> --raw --paginate 0:50 --order-by <field> [-p <project>]` (or `0:100` after Show up to 100 tickets), `jira issue view <key> --raw` (reads), `jira issue move`, `jira issue assign <key> <login>`, `jira issue assign <key> x` (unassign), `jira issue watch <key> <login>`, `jira issue comment add` (actions), and the login `zsh -lc …` read (a secret command: its output is not recorded). All in the Output panel.

7. **Limits.** Checked by tests, the mock ports and headless snapshots (`DEVHUB_TICKET=ABC-123`); the scopes, the details, the actions and the cache were not run against a live Jira in the sessions that built them. Sprint needs Jira Software; without it the JQL fails and the list shows the message. Recent needs a Jira that keeps the issue history. The list is one page of 50 or 100. Jira statuses are matched by name, as `jira issue move` takes them. `jira-cli` can add a watcher but not remove one, so there is no Unwatch. A saved list has no age limit; the toolbar shows when it was read. The due day follows the calendar and time zone of the Mac. A summary without ASCII letters gives a branch name of the key alone. The `~/.zshrc` read covers `zsh` only, and a `.zshrc` that stops early for a non-interactive shell gives no variables. The ticket chip of the Git tab still shows only the key.

## Disk

Source: `DevHubPresentation/Features/DiskCleanup/`, `DevHubData/Disk/`, `DevHubDomain/Policies/DiskCleanupPolicy.swift`, `DevHubDomain/Repositories/DiskCleanupRepository.swift`. Decisions: ADR 020.

### What it shows

1. **The disk card.** The name of the volume of the home folder, "free of total" (the free space that Finder shows), and a bar with three parts: other files (grey), can be cleaned (orange), selected (green). On the right: the total that the scan found, the count of places, and "Scan Again". While the scan measures, the caption counts the folders that are left.
2. **A notice** while Xcode is open, and a notice after a clean ("Deleted 23 GB in 6 places.", or the count of the failed deletes). "OK" hides the result.
3. **The list**, in three sections with their totals: Xcode, Simulators, Package managers. A line has a selection box, an icon, the title, a safety tag, one detail line and the size. A kind with many items is a folded group (DerivedData by project, Device support files, Archives, Simulator data, Simulator runtimes): the group line has its own box (off, on, mixed) and an arrow; the lines inside are sorted by size.
4. **The row over the list.** "Select" with Recommended, All Safe and None, and the filter field ("Filter folders").
5. **The bottom bar.** The count and the size of the selection; "Clean Selected…".

The first time the tool opens in a launch, DevHub scans. Later opens read only the free space and whether Xcode runs. The filter field filters the lines by title and detail and opens every group.

### Safety tags

| Tag | Meaning | Kinds |
|---|---|---|
| not needed (green) | Nothing uses the files | DerivedData of deleted projects, unavailable simulators, simulator logs |
| rebuilt when needed (grey) | The tool makes or downloads the files again | DerivedData by project, shared build caches, documentation cache, Xcode cache, device support files, preview simulators, test simulator clones, every package manager cache |
| check first (orange) | Something is lost that does not come back by itself | archives (the dSYM files of a shipped build), simulator data (apps and their data), simulator runtimes (a download of several GB) |

A booted simulator has the tag "booted": its box and its Erase button are off until it is shut down.

### Lines

| Line | What it is | Delete runs |
|---|---|---|
| DerivedData of deleted projects | DerivedData folders whose `info.plist` names a `WorkspacePath` that no longer exists | `rm -rf -- <folders>` |
| DerivedData by project | One line per DerivedData folder whose project exists, with the workspace or project path | `rm -rf -- <folder>` |
| Shared build caches | The `*.noindex` folders of the DerivedData root (modules, packages, symbols) | `rm -rf -- <folders>` |
| Documentation cache | `~/Library/Developer/Xcode/DocumentationCache` | `rm -rf -- <folder>` |
| Xcode cache | `~/Library/Caches/com.apple.dt.Xcode` | `rm -rf -- <folder>` |
| Device support files | One line per version folder in `~/Library/Developer/Xcode/<platform> DeviceSupport`, with the platform and when it was copied | `rm -rf -- <folder>` |
| Archives | One line per `.xcarchive` in `~/Library/Developer/Xcode/Archives`, with the app version and the date from its `Info.plist` | `rm -rf -- <archive>` |
| Unavailable simulators | Simulators whose runtime is not installed; the size is the sum of their `dataPathSize` | `xcrun simctl delete unavailable` |
| Preview simulators | The device set `~/Library/Developer/Xcode/UserData/Previews/Simulator Devices` | `xcrun simctl --set previews shutdown all`, then `delete all` |
| Test simulator clones | The device set `~/Library/Developer/XCTestDevices` of parallel tests | `xcrun simctl --set testing shutdown all`, then `delete all` |
| Simulator logs | The folders in `~/Library/Logs/CoreSimulator` | `rm -rf -- <folders>` |
| Simulator data | One line per available simulator whose data is over 100 MB (`dataPathSize`), with the runtime and the last boot | `xcrun simctl erase <udid>`: the apps and their data go, the simulator stays |
| Simulator runtimes | One line per deletable runtime of `xcrun simctl runtime list -j` | `xcrun simctl runtime delete <id>` |
| Swift Package Manager, CocoaPods, Carthage cache | `~/Library/Caches/org.swift.swiftpm`, `CocoaPods`, `org.carthage.CarthageKit` | `rm -rf -- <folder>` |
| Homebrew downloads | `~/Library/Caches/Homebrew`. Installed formulae stay | `rm -rf -- <folder>` |
| npm, Yarn, pip cache | `~/.npm/_cacache`, `~/Library/Caches/Yarn`, `~/Library/Caches/pip` | `rm -rf -- <folder>` |
| Gradle caches, Go build cache | `~/.gradle/caches`, `~/Library/Caches/go-build` | `rm -rf -- <folder>` |

A folder that is empty or does not exist gives no line. The sizes come from `du -sck`, four folders at a time; `simctl` gives the sizes of simulators and runtimes.

### Actions

| Action | What it does |
|---|---|
| Scan Again | Reads the folders and the `simctl` lists again and measures them. The selection keeps the lines that still exist |
| Click a line, or its box | Adds the line to the selection or takes it out |
| The box of a group | Selects every line of the group that can be cleaned, or takes them all out |
| Recommended | Selects the "not needed" lines. The first scan does the same |
| All Safe | Selects the "not needed" and the "rebuilt when needed" lines |
| None | Clears the selection |
| Clean Selected… | Asks over the bar: the count, the size and one warning line per kind. Then it deletes one item after another as one operation card ("Clean 6 places"). A failed item does not stop the others; it stays selected, and Retry on the card runs the rest again |
| Delete (trash, on hover) or Erase (for simulator data) | Asks inside the line with the warnings of the kind, then runs as its own operation card |
| Reveal in Finder (folder, on hover) | Selects the folder in Finder |
| Right-click | Add to or take out of the selection, Reveal in Finder, Copy Path, Delete… or Erase… |

Nothing goes to the Trash: the Trash is on the same disk, so nothing would be freed. `DiskCleanupPolicy.isRemovable` checks every path before `rm`: it must be inside the DerivedData folder, `~/Library/Developer/Xcode`, `~/Library/Caches`, `~/Library/Logs/CoreSimulator`, `~/.npm` or `~/.gradle` (also after the symbolic links are resolved), never one of these folders itself and never with `..`.

### Limits

- A clone on APFS and a hard link count in full, so the freed space can be smaller than the size shown.
- The `simctl` deletes and `simctl erase` were checked by tests of their arguments only, not on a real simulator.
- DevHub does not block a delete while Xcode builds. It warns in the notice and in the confirmation.
- Not read: the Trash, Time Machine snapshots, the caches of other apps, pnpm stores, Cargo registries, the runtime caches in `/Library/Developer` (they need an administrator).

## Environment

Source: `DevHubPresentation/Features/DevEnvironment/`, `DevHubData/DevEnvironment/`, `DevHubDomain/Models/DevEnvironment/`, the policies `PathAuditPolicy`, `ToolOriginPolicy`, `DevEnvironmentFindingPolicy`, `DevEnvironmentShellFilePolicy`, `DevEnvironmentToolPolicy`, `HomebrewCommandPolicy`, the port `DevEnvironmentRepository`. Decisions: ADR 033. It is the last tool in Utils (`UtilityID.environment`); Settings → Doctor opens it with **Open Environment**.

### What it shows

- **Toolbar.** "Read 5 min. ago", the filter "Filter tools and folders" (tools, PATH folders, Homebrew packages) and Refresh.
- **Problems.** One finding per line: what is wrong, why it matters, what to do, and a command to copy when a safe one exists. "Nothing to fix" when the list is empty. A tool with several copies is a blue note, the rest are orange.
- **Tools.** Groups Apple (`xcode-select -p`, `xcodebuild`, `swift`, `git`), Languages (`ruby`, `node`, `python3`), Package tools (`pod`, `bundle`), Code hosts and AI (`gh`, `glab`, `claude`, `copilot`), Other (`brew`, `ffmpeg`, `jira`, `circleci`). Each row: name, version, origin tag, the path the terminal uses, and notes (hidden copies, the copy that DevHub uses, "DevHub does not find it"). Hover: copy the path, show in Finder.
- **PATH.** Terminal or DevHub. The folders in order with a number, a status (OK, Missing, Twice, Not a folder, Empty), the count of commands and "added by ~/.zprofile, line 3". Hover: copy the path, open in Finder.
- **Homebrew.** Folded. When it opens, DevHub reads the prefix, the version, "Installed by you", "Installed as a dependency" (folded) and the casks. "Check for Newer Versions" asks `brew outdated` and shows `brew upgrade <name>` to copy.
- **Shell Files.** The start files of the shell in the order it reads them, `/etc/paths` and `/etc/paths.d`, and the files of the other shell that exist. For each: when the shell reads it, "Not there" or "Not read", and only the lines that change `PATH` or load another file, masked. Hover: copy the path, Open in Editor.

### When it reads

Everything is read when the tool opens the first time and on Refresh, and kept until DevHub quits. No timer. The terminal `PATH` comes from one login `zsh` with a limit of 10 seconds; when it fails, a notice says so and the lists use the `PATH` of DevHub. Each tool version is a run by the full path with a limit of 5 seconds, four at a time. A starter of the developer tools in `/usr/bin` is not run when `xcode-select -p` fails, because it would open the install dialog of macOS.

### Commands

`xcode-select -p`; `<tool> --version` (or the version argument of Doctor) by the full path; `brew --prefix`, `--version`, `list --formula --versions`, `list --cask --versions`, `leaves --installed-on-request`, `info --json=v2 --installed`; `brew outdated --json=v2` by the button only. Every `brew` call gets `HOMEBREW_NO_ANALYTICS=1`, `HOMEBREW_NO_AUTO_UPDATE=1` and `HOMEBREW_NO_ENV_HINTS=1`. DevHub never installs, upgrades or removes a package here.

### Limits

- Only `zsh` gets the terminal `PATH`. For another shell the screen uses the `PATH` of DevHub and says so. `ZDOTDIR` is not followed.
- A shell line that changes `PATH` in a way the parser does not know (a function, a loop) is not shown, and its folders have no "added by".
- `brew outdated` was checked by its JSON shape, not run in this session (it may use the network).

## Ports

Source: `DevHubPresentation/Features/ListeningPorts/`, `DevHubData/ListeningPorts/`, `DevHubDomain/Models/ListeningPorts/`, `Policies/ListeningPortPolicy.swift`, `Repositories/ListeningPortRepository.swift`, `UseCases/StopListeningProcessUseCase.swift`. Decisions: ADR 031.

The tool answers "the port is busy" and "which dev server still runs". It is the last tool in the catalog (`UtilityID.ports`), and `DEVHUB_TAB=utility.ports` opens it in a Debug build.

1. **The toolbar.** The count ("5 ports", or "2 of 5 ports" while the filter hides some), the filter field ("Filter ports": port, process name, pid, command, owner) and Refresh.
2. **A row.** The port (mono) at the start; the process name and `pid <n>`; a scope badge: "this Mac only" (grey) for a loopback address, "open to the network" (orange, hint "Other devices in your network can connect to this port") for every other address, `*` included; a tag with the project or worktree whose folder holds the working folder of the process (the deepest one wins, so a worktree inside a project folder wins), or "DevHub mock server" (purple) for a port of DevHub itself. The second line: the address (`every interface` for `*`), "started <time>", then the full command, cut in the middle with the full text in a hint. The address and the time are never cut.
3. **Actions.** On hover and in the context menu: Open in Browser (`http://localhost:<port>`), Copy Address, Copy PID, Stop…. Stop asks inline: "Stop node (pid 4312)? Work that it did not save is lost." DevHub itself, pid 1 and processes under `/System/` or `/usr/libexec/` have no Stop; the hint says why.
4. **Stop.** `StopListeningProcessUseCase` reads the list again and sends SIGTERM (`kill(2)`, no executable) only when the same pid with the same start time still listens on the port; else the activity log says "had already stopped". One second later the list is read again. Two seconds after that it is read once more; when the same process still listens, the row offers Force Stop (SIGKILL) inline, with Cancel. Every Stop and Force Stop goes to the activity log.
5. **Reads.** `lsof -nP +c0 -iTCP -sTCP:LISTEN -FpctPn`, then in parallel `ps -o pid=,lstart=,command= -p <pids>` (with `LC_ALL=C`) and `lsof -a -p <pids> -d cwd -Fn`. All three are reads in the command log. The list is read when the tool shows (each time the panel opens on it), on Refresh and after a Stop. Nothing polls. A failed `lsof` shows its error with Retry and goes to the activity log; a failed `ps` or folder read only leaves the time, the command or the tag out.
6. **Limits.** TCP only, and only the processes of the user: `lsof` without `sudo` does not see the sockets of root. The owner tags use the project list and the worktrees of the current project.

## Compress Video

### What it shows

1. **The ffmpeg chip and card.** DevHub looks for `ffmpeg`, `ffprobe` and the `libx264` encoder each time the panel opens. While all is fine, ffmpeg is a chip at the right end of the Quality row; any other state shows the full card under that row (`VideoEngineModel.showsChip`).

   | State | Chip or card | Action |
   |---|---|---|
   | looking | grey chip "Looking for ffmpeg…" with a pulsing icon | none |
   | ready | green chip "ffmpeg 9.0.2", the path in its hint | none |
   | missing, Homebrew found | orange: "ffmpeg is not installed", the command `brew install ffmpeg` (click to copy) | **Install ffmpeg** runs `brew install ffmpeg` |
   | installing | a spinner and the current Homebrew step ("Pouring x264…") | none; every line is in the Output panel |
   | install failed | red: the `Error:` line of brew | **Try Again** |
   | missing, no Homebrew | orange: "ffmpeg and Homebrew are not installed" | **Get Homebrew** opens the releases page of Homebrew on GitHub (download the `.pkg` and open it), **Check Again** |
   | ffmpeg without `ffprobe` or `libx264` | orange, with `brew reinstall ffmpeg` to copy | **Check Again** |

2. **Quality** (segments in a grey track) and **Keep sound**, in one row on top. The text of the chosen quality is under the row. Both are saved (`utils.video.settings`) and go with each video when it is added.

   | Quality | What the user reads | ffmpeg |
   |---|---|---|
   | High | The same size and up to 60 fps. The best detail; the file stays larger. | `-crf 20`, `-fpsmax 60`, AAC 160k |
   | Balanced (default) | Up to 1920 px and 30 fps. Sharp text and a much smaller file. Good for most recordings. | `-crf 24`, long side up to 1920, `-fpsmax 30`, AAC 128k |
   | Small | Up to 1280 px and 30 fps. The smallest file for a chat; small text can blur. | `-crf 28`, long side up to 1280, `-fpsmax 30`, AAC 96k |

   Keep sound off adds `-an`.

3. **The drop zone.** Drop one or more videos anywhere on the tab, or press **Choose Videos…**. The menu bar panel closes when you click in Finder, so the zone also says: "Panel closed? Drop videos on the DevHub icon in the menu bar." A video dragged over the icon highlights it; the drop opens the panel on this tool and starts the videos. Other files are not taken. The zone takes the free height while the list is empty, then shrinks to one line. A file that is not a `.mov`, `.mp4`, `.m4v`, `.mkv`, `.webm` or `.avi` gets a toast and an activity line.

4. **The list** of videos, in the order they were added. One video runs at a time.

   | State | Row |
   |---|---|
   | waiting | "Waiting in the queue", or "Waiting for ffmpeg. Install it above." in orange. The video starts by itself after the install |
   | reading | "Reading the video…" (`ffprobe`) |
   | compressing | a bar, "Compressing 42 % · 12.0 s left · 4.2× speed". The facts line shows the size, frame rate, length and file size of the source |
   | done | "86.4 MB → 9.6 MB, 89 % smaller · 18.0 s" in green, or "… % larger" in orange, and the file name as a link that shows it in Finder |
   | failed | the reason in red, for example "Cannot read clip.mov: Invalid data found when processing input" |
   | stopped | "Stopped. No file was written." |

   The row directly over the list: "Videos", the count, the filter field ("Filter videos", by file name) and **Clear Finished**, which removes the done, failed and stopped rows; the files stay.

### Actions

| Action | Where | What it does |
|---|---|---|
| Stop | hover, menu | stops ffmpeg (SIGTERM) or takes a waiting video out of the queue. The hidden partial file is deleted |
| Open the Result | hover, menu | opens the MP4 in its default app |
| Show the Result in Finder | hover, menu, the file name | selects the MP4 in Finder |
| Drag the row | a done row | drags the MP4 file, for example into a chat or a ticket |
| Show the Original in Finder | menu | selects the source |
| Compress Again | hover, menu | adds the same video again with the current quality |
| Remove from List | hover, menu | removes the row; the files stay |

### Commands

| Step | Command |
|---|---|
| check | `ffmpeg -hide_banner -version`, `ffmpeg -hide_banner -encoders` (reads, hidden in the Output panel unless "Show reads") |
| install | `brew install ffmpeg` with `HOMEBREW_NO_ENV_HINTS=1` |
| read | `ffprobe -v error -print_format json -show_format -show_streams <file>` |
| compress | `ffmpeg -hide_banner -nostdin -y -loglevel error -progress pipe:1 -stats_period 1 -i <file> -map 0:v:0 -map 0:a:0? -c:v libx264 -preset medium -crf 24 -pix_fmt yuv420p -fpsmax 30 -vf scale=<w>:<h> -c:a aac -b:a 128k -movflags +faststart -f mp4 <folder>/.<name> compressed-<token>.mp4` |

The tools run by the path DevHub found (`/opt/homebrew/bin/ffmpeg`), so the Output panel shows the full path.

### Files

- The result is `<name> compressed.mp4` in the folder of the original, then `<name> compressed 2.mp4`. The original stays.
- ffmpeg writes a hidden file first. DevHub renames it at the end, and deletes it after a failure or Stop.
- A turned video (an iPhone video with a rotation) is scaled by its shown sides, and the result has no rotation.

### Notifications

A finished or failed video posts "Video compressed: <name>" or "Could not compress <name>" while the panel is closed (kind "Utils: compressed videos" in Settings → Notifications). A click opens this tab.

### Limits

- An HDR video (10-bit HEVC) becomes 8-bit SDR without tone mapping, so its colours look flat.
- DevHub installs ffmpeg only with Homebrew. It never runs the Homebrew installer, which needs an administrator password.

## Clipboard

The last tool in Utils (F7, ADR 032). The history starts with DevHub, so it records while the panel is closed. At quit DevHub saves the history and empties the temporary folder of the memory-only mode.

### What it shows

- Off at first: an explanation of what is recorded, what is never recorded and where it is kept, with "Turn On".
- On: the count and a status badge "Recording" or "Paused" (a click switches it), the filter field, a menu with the keep time (1, 7 or 30 days), "Keep the History in Memory Only" and the ignored apps, All / Text / Images and Clear… (confirms inline, removes the items that are not pinned).
- A notice when copies were skipped because they looked like secrets, were too large, or were images that could not be read. OK hides it.
- Sections: Pinned, then the history by day (Today, Yesterday, a date). A text row: two lines of the text in a monospaced font, the source app, the time and the size. An image row: a 48 pt thumbnail, "1280 × 720 · 340 KB", the source app and the time. A pinned row shows its name first.

### Actions

| Action | Where | What it does |
|---|---|---|
| Copy | click, hover, right-click | puts the text, or the PNG of the image, on the clipboard, moves the item to the top, shows a toast |
| Pin… / Unpin | hover, right-click | Pin asks for a name inline (optional); a pinned item is always saved and never removed by the limits |
| Rename… | right-click on a pinned item | the same inline name field |
| Delete | hover, right-click | removes the item and its files; a pinned item confirms inline |

### Never recorded

A copy with `org.nspasteboard.ConcealedType`, `TransientType` or `AutoGeneratedType` (its content is not read), a copy from an ignored app (Passwords and Keychain Access at the start; add a running app from the menu), a text that `LogRedactor` would mask, an empty copy.

### Limits

Texts up to 100 KB, 200 that are not pinned; images up to 10 MB, 50 that are not pinned. The same content again moves the old item to the top. Items older than the keep time go. The pasteboard is read once per second off the main thread, not while the display sleeps or the Mac is locked, and only while the history is on and not paused.

### Files

`~/Library/Application Support/<DevHub folder>/Clipboard/`: `history.json`, `images/<id>.png`, `thumbnails/<id>.png`. Folder mode 0700, file mode 0600, left out of backups, not encrypted: other apps of your account can read these files. Settings only in `utils.clipboard.settings`.

## Dependencies

Source: `DevHubPresentation/Features/ProjectDependencies/`, `DevHubData/ProjectDependencies/`, `DevHubDomain/Models/ProjectDependencies/`, `Policies/ProjectDependencyGraphPolicy.swift`, `Policies/ProjectDependencyFindingPolicy.swift`, `Values/SemanticVersion.swift`, `Repositories/ProjectDependencyRepository.swift`. Decisions: ADR 034. `DEVHUB_TAB=utility.dependencies` opens it in a Debug build.

The Swift packages and pods of the active checkout. DevHub reads files only: it runs no tool and makes no network call for this tool.

### What it reads

`Package.resolved` (formats 1, 2 and 3, at the top, in the `.xcodeproj` and in the `.xcworkspace`), `project.pbxproj`, `Package.swift` of a package project, the `Package.swift` of each checkout on disk (DerivedData `SourcePackages/checkouts/`, `.build/checkouts/`, a local package), `Podfile.lock`, `Pods/Manifest.lock` and `Podfile`. It looks at the top folder of the checkout, the folder of `xcode.container` and one folder down. A file that exists but cannot be read goes to the activity log.

### What it shows

1. **The toolbar.** The counts ("14 packages · 6 direct"), Tree / List, the manager (All, Swift Packages, CocoaPods; only when the project has both), the filter ("Filter packages": name, version, source) and Refresh.
2. **Problems.** Pods out of sync with `Podfile.lock` or not installed ("Run `pod install`"), packages asked for without `Package.resolved`, a local path that does not exist, a pod version that does not fit the rule of another pod, one package in two versions or under two addresses, one library through both managers, a package that follows a branch or a bare revision. Each with why it matters, a command to copy where there is one, and Show, which selects the package.
3. **Tree.** The direct packages on top; a row opens to the packages it needs; "also under 2" marks a package with more parents. With a filter, the tree opens the way to each match. When the links of a manager are not known (no checkouts on disk), its packages are a flat list in the groups Direct and Transitive (or "not known" when the manifest builds its list in code).
4. **List.** Every package once, by name, with its shortest "used by" path.
5. **A row.** The name, the version (mono), one badge (direct, transitive, not known), an attention tag for a problem, and the source in grey: the host and path of a git address, "branch main", "tag 1.2.3", "local ../Shared", "CocoaPods trunk". On hover and in the context menu: Copy Name and Version, Copy Address, Open Repository, Show in Finder (a checkout on disk or a local folder).
6. **Details.** A click on a row opens a card under it: the rule, the resolved version, the branch, the revision, the source, the targets of a pod, the files that name it and up to five paths from the project.
7. **No files.** An empty state names the files the tool looks for.

### When it reads

When the tool shows, on Refresh, and after a change of the project, the active checkout, the branch or the config while it is on screen; a change while it is hidden marks it for a read at the next show. No timer, no file watch. The reads, the parse and the graph run off the main thread.

### Limits

`Package.swift` and `Podfile` are code; a text scan reads only literal values. "What is outdated", `swift package show-dependencies` and a drawn graph are put off (ADR 034).

