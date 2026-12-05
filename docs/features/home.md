# Home

Home is the first tab (⌘1). It shows the active checkout of the selected project, what needs you today, the actions and the scripts from the `.devhub` folders, and the last events of the app.

Code: `Packages/DevHubKit/Sources/DevHubPresentation/Features/Home/`, `Features/Scripts/`, `Features/ConfigActions/`.

## What it shows

The tab is one column with five parts, from top to bottom. It uses the full width of the panel or the window; in a wide window the grids get more columns.

1. **Notices.** They appear only when needed, as bars with a coloured icon.
   - When DevHub crashed since the last look (macOS writes `~/Library/Logs/DiagnosticReports/DevHub-<date>.ips`; DevHub reads its own process name and bundle id, crashes of the last 3 days at the first launch), a red bar says "DevHub crashed 10 min. ago: <exception> · <top frame>" and a red Recent row says "DevHub crashed". **Copy for a Bug Report** copies the report (process, date, exception, messages, 40 frames) with the home folder and user name replaced; × hides it and saves its date (`app.crashSeenAt`), so only a newer crash shows again.
   - When a `.devhub` file has an error, a red bar says "N config problems", with one line per problem: the file and the reason. **Reload** reads the config again.
2. **Summary header.** A card about the active checkout of the header (ADR 023), the main checkout or a worktree.
   - The project name, and under it the path of the active checkout in a monospaced font, with a grey house for the main checkout or an orange stack for a worktree. A click on the path copies it.
   - The branch path of the active checkout (ADR 022 D10): Changes → Push → Request → Checks → Review → Merge, each step with its state and a short detail. A click on a step opens its place: Changes opens Git Changes, Push opens Git, the other steps open the request or the Pull Requests tab. A value that was not read yet is grey with "…". When the card is narrow, the labels hide and the circles stay.
   - Icons on the right: Finder, Xcode, Terminal, the AI mark and the code host. Each hint names the checkout ("Open the main checkout in Finder"). The AI mark starts the default AI tool in the active checkout (ADR 025, touchpoint `session`); its hint names the tool, the terminal and the checkout. It is hidden when the AI launch is turned off for this touchpoint.
   - **Keep awake** as a chip. A click turns Keep Mac awake on or off. While it is on, DevHub holds a `PreventUserIdleSystemSleep` power assertion, so the Mac does not go to sleep when idle; the chip says "Awake" and the menu bar icon shows a cup. The arrow of the chip opens a menu with Keep Mac Awake and **Keep Display On**. When Keep Display On is on, Keep Mac awake holds a `PreventUserIdleDisplaySleep` assertion instead: the display stays on too. Use it for simulator screenshots while an AI session works, because a dark display gives black screenshots. The chip icon becomes a display while both are on. A change while Keep Mac awake is on replaces the assertion at once. The choice is saved and stays after a restart. The ⌘K palette has the same items. The menu also says that closing the lid still puts the Mac to sleep: a power assertion does not stop the sleep on lid close, this is how macOS works. DevHub also keeps the Mac awake by itself while a build, a test run or an AI session works (ADR 030): the chip then says "Awake: build", "Awake: tests" or "Awake: AI session", uses the mode of Keep Display On, and lets the Mac sleep 30 seconds after the last work ended. An AI session that waits for you does not count. Each reason has a switch in Settings → General. A click on the chip still turns the switch by hand on or off; the switch by hand comes first.
3. **Today.** One line per thing that needs you, in this order, each a row 36 pt high that opens the place: requests that wait for your review (opens the Pull Requests tab in the "To review" scope), your open requests with failed checks (one request opens its details, several open the "Mine" scope), your requests with a CircleCI approval job on hold ("approve-release of #12 waits for your approval"; one opens the request, several open the "Mine" scope), the base branch whose latest CircleCI run failed ("CI of dev failed: build-and-test", opens the Git tab), finished worktrees that are safe to clean (opens Worktrees), booted simulators (opens Simulators). The title is on the left and the detail is grey on the right. The panel shows 3 lines and the window 4; "Show All (N)" in the header shows the rest, and "Show Less" folds them again. With nothing to show, the card says "Nothing waits for you". The request lines use the open requests that DevHub reads every 5 minutes.
4. **Actions & scripts.** One header with the filter field on the right, the lightbulb button (a short guide with a header example) and the arrow button (opens the first `.devhub` folder that exists in Finder; its hint names the scripts folder).
   - **Action tiles** come directly under the header. A tile is 44 pt high: the icon on the left, the title and the detail on the right. A tile is a built-in action or a config action. A running action shows a small spinner on its tile. The grid takes as many columns as fit tiles of at least 190 pt: 3 in the panel at 640 and 720 pt, more in a wide window. A tile of that width fits the longest built-in title ("Attach Last Build", with the spinner), so a title is not cut; a longer subtitle is cut, and its hint has the full text. The prompt and the result of a config tile (output view, failure) appear under the grid.
   - **Script cards** come directly after the tiles: one card per action with the `home.scripts` placement. A card shows the icon, the title (up to 2 lines), the tags (the number of inputs and the config layer `project`, `user` or `global`), the subtitle, and at the bottom the file name, "ran 5 min ago" or "never run" and the Run button. The star and the overflow menu show on hover in the top corner; the star of a favorite always shows. The prompt and the result of a script open inside its card. The grid has 2 columns in the panel, 3 from 900 pt, and one more for each 300 pt after that. Favorite scripts come first, then the other scripts in the saved order; a new script joins the end in config order.
   - A tile or a card of an action whose `run` is `ai` shows the AI mark next to its title.
   - The filter field filters the tiles by title and subtitle, and the script cards by title, subtitle and file name. When nothing matches, the block says "No actions or scripts match “…”".
5. **Recent.** The last 3 events of the app (builds, test runs, request changes, commands, failures), newest first, with a coloured dot: green for success, red for failure, grey for info. The header shows the number of events. An event with a place shows an arrow button that opens it (the run bar, the Worktrees tab, a request). "Show All" opens the Notifications screen with every event of the last 30 days ([Notifications](notifications.md)).

When no project is added yet, the panel shows "No project yet" and an Add Project button instead of Home.

## Actions

An action below shows an operation card in the tray at the bottom of the tab: the steps with their state and time while it runs, and after a failure the failed step, the lines that explain it, Retry (when the action can run again), Copy Error and Full Output. See [Operations](output.md#operations).

### Summary header

| Control | What it does | Command |
|---|---|---|
| Click on the path | Copies the path of the active checkout | — |
| Finder (icon) | Opens the active checkout in Finder | `NSWorkspace.open` on the folder |
| Xcode (icon) | Opens `xcode.container` of the active checkout, else its first `.xcworkspace`, else its first `.xcodeproj` | `open -a Xcode <container>` |
| Terminal (icon) | Opens the terminal app from Settings in the active checkout | `open -a <terminal> <path>` (Ghostty: `open -na Ghostty --args --working-directory=<path>`) |
| AI mark (icon) | Starts the default AI tool in the active checkout. A right-click lists both tools | see [AI launch](ai.md) and ADR 025 |
| Code host (icon) | Opens the web page of the repository | reads `git remote get-url <remote>` and opens the web URL |
| A step of the branch path | Opens the place of the step: Git Changes, Git, the request or the Pull Requests tab | — |
| Keep awake chip | Turns Keep Mac awake on or off; the arrow has Keep Mac Awake and Keep Display On. Names the reason while a build, a test run or an AI session keeps the Mac awake | IOKit power assertion |

### Built-in quick actions

| Tile | What it does | Command |
|---|---|---|
| Build & Run | Shows the Simulators tab and starts Build & Run with the run bar options | see the Simulators tab |
| Build & Attach | Shows the Simulators tab, builds, launches and attaches Xcode. The id is `builtin.runAttach` | see the Simulators tab |
| Open in Xcode | Same as the Xcode button, for the active checkout | `open -a Xcode <container>` |
| Open folder | Opens the active checkout in Finder | `NSWorkspace.open` |
| Terminal here | Opens the terminal app in the active checkout | `open -a <terminal> <path>` |
| Copy branch | Copies the branch of the active checkout. Disabled when there is no branch | — |
| Repository | Opens the web page of the repository | `git remote get-url <remote>` |
| New Pull Request | Opens the web page that creates a request from the branch of the active checkout into the base branch. It does not open the form inside DevHub | GitHub: `<web>/compare/<base>...<branch>?expand=1`; GitLab: `<web>/-/merge_requests/new?merge_request[source_branch]=<branch>&merge_request[target_branch]=<base>` |
| Pull Requests | Shows the Pull Requests tab. Only when it is listed in `home.quickActions` | — |
| Build | Shows the Simulators tab and builds with the run bar options, without an install or a launch. Only when it is listed in `home.quickActions` | see the Simulators tab |
| Run Last Build | Shows the Simulators tab, installs the last build and launches it, without a build. Only when `builtin.runLastBuild` is listed in `home.quickActions` | see the Simulators tab |
| Attach Last Build | The same, then attaches Xcode. Only when `builtin.attachLastBuild` is listed in `home.quickActions` | see the Simulators tab |

Build & Run, Build & Attach, Build, Run Last Build and Attach Last Build are disabled while a build runs.

### Config actions (tiles and script cards)

A config action runs in the same way on every placement:

1. When the action has `inputs` or `confirm`, a prompt opens under the tile grid or inside the script card. The label of each field is over the field. Its first line says where the action runs ("Runs in: ⌂ feature/ABC-123" for the main checkout, "Runs in: worktree feature/ABC-456" for a worktree, else the folder of `cwd`). Run starts the action, Cancel closes the prompt. Without `cwd` an action runs in the active checkout of the header.
2. `run.script` starts the file with the context variables. A file without the executable bit runs through the interpreter of its `#!` line, or through `/bin/zsh` when it has none. Output lines go to the Output panel. `@devhub` lines are directives.
3. `run.command` starts the argument array after placeholder expansion.
4. `run.terminal` opens the terminal app from Settings and runs the text there.
5. `run.open` opens a URL or a path with the default app.
6. On success, DevHub refreshes the stores named in `refresh`. On failure, a toast and a red "Recent" row show the message.

A script card also has:

| Control | What it does |
|---|---|
| Run | Starts the action (or opens its prompt) |
| Stop (while running) | Cancels the run |
| Overflow menu: Edit in `<editor>` | Opens the script file in the editor from Settings (`open -a <editor> <file>`) |
| Overflow menu: Reveal in Finder | Shows the script file in Finder |
| Star (on hover; always shown on a favorite) and overflow menu: Add to Favorites, Remove from Favorites | A new favorite goes to the end of the favorites. A removed favorite goes to the top of the other scripts |
| Drag a card onto another card | Moves the script to that place. A favorite moves only among the favorites, another script only among the other scripts |
| Overflow menu: Move Up, Move Down | Moves the script one place inside its group. Hidden at the edge of the group |
| "Run chmod +x" tag | Shown for a file without the executable bit. A click copies `chmod +x "<file>"`. Run stays disabled |
| Overflow menu: Copy chmod Command | Shown for a file without the executable bit. Copies the same `chmod +x "<file>"` command |

### Other controls

| Control | What it does |
|---|---|
| Reload (config problems) | Reads every `.devhub` layer again |
| Show All, Show Less (Today) | Shows every Today line, or folds them to 3 (panel) or 4 (window) |
| Show All (Recent) | Opens the Notifications screen (the bell in the header) |
| Arrow button on a Recent row | Opens the place of the event: the run bar, the Worktrees tab, a request or the review list |
| Clear (Recent) | Removes all events, also from the Notifications screen |
| Click on a Recent title or detail | Copies the text |

## Config

| Field | Effect on Home | Reference |
|---|---|---|
| `home.quickActions` | Order and visibility of the tiles. Without it, Home shows the built-ins (without `builtin.pullRequests`), then every action with the `home.quickActions` placement | [`project.json`](../extensions.md#2-projectjson) |
| Actions with `placements: ["home.quickActions"]` | Tiles | [Placements](../extensions.md#33-placements) |
| Actions with `placements: ["home.scripts"]` (the default) | Script cards | [Actions](../extensions.md#3-actions) |
| Header scripts in `scripts/` | Script cards with the id `script:<file name>` | [Scripts with a header](../extensions.md#4-scripts-with-a-header) |
| `inputs`, `confirm`, `cwd`, `refresh`, `when` | Prompt, working folder, refresh after success, visibility | [Actions](../extensions.md#3-actions), [Inputs](../extensions.md#32-inputs) |
| `xcode.scheme` | The subtitle of the Build & Run tile ("Scheme X") | [`project.json`](../extensions.md#2-projectjson) |
| `git.remote`, `git.baseBranch` | The repository link and the target of the New Pull Request link | [`project.json`](../extensions.md#2-projectjson) |

The three config layers and their merge rules are in [Where files live](../extensions.md#1-where-files-live). DevHub reads the config again each time the panel opens and when a watched file changes.

## Saved preferences

| Key | What it keeps |
|---|---|
| `configActions.lastRun` | The time of the last run, per project and action ("ran 5 min ago") |
| `configActions.inputs` | The last input values of inputs with `remember: true`, per project and action |
| `app.settings` | Settings values that Home uses: `editor`, `terminal` |
| `scripts.order.<project id>` | The order of the script cards |
| `scripts.favorites.<project id>` | The favorite scripts, in their order |
| `keepAwake.keepsDisplayOn` | Whether Keep Mac awake also keeps the display on |
| `context.checkout.<project id>` | The active checkout of the header, when it is a worktree. No value means the main checkout |

The events are saved under `app.recentEvents` and come back after a restart (30 days, 500 events at most).

## Limits

- Recent shows only the last 3 events; the Notifications screen shows the rest.
- The New Pull Request tile opens the web page. The form inside DevHub is in the Git and Pull Requests tabs.
- A tile shows no prompt of its own. The prompt and the result of a config tile appear under the whole grid.
- `refresh: ["logs"]` does nothing yet.
- With no project, Home is not shown. The Settings tab also shows "No project yet" until a project is added (`docs/STATUS.md`, known gaps).
