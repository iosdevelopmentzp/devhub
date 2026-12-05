# Settings tab

The Settings tab holds the app settings, the project list, the config folders and the Doctor check.

Source: `Packages/DevHubKit/Sources/DevHubPresentation/Features/Settings/`, `DevHubPresentation/Shared/SettingsStore.swift`, `ProjectSession.swift`, `Notifier.swift`, `DevHubDomain/Models/AppSettings.swift`, `DevHubDomain/Policies/DoctorPolicy.swift`, `DevHubDomain/UseCases/CheckToolsUseCase.swift`.

## What it shows

On top, outside the scroll, a row of anchor chips: General, Notifications, AI Usage, Pull Requests (Merge Requests on GitLab), Projects, Config, Tools, Tickets, Git, Doctor, Disk, About. A click scrolls to that section. The row scrolls sideways when it does not fit. The order of the chips is the order of the sections (`SettingsSectionID`).

Under it, one column of cards, at most 680 pt wide and centred in a wide window. Each section is a grey header (the shared `SectionHeader`), a white card (`PanelCard`) with one line per setting and a line between them, and a grey note under the card where the section has one. A line has the title on the left, a grey description under the title where it has one, and the switch, the picker or the button on the right.

The sections, from top to bottom:

1. General
2. Notifications
3. AI usage
4. Pull Requests (or Merge Requests on GitLab)
5. Projects
6. Project config
7. Global config folder
8. Tools
9. Tickets
10. Git
11. Doctor
12. Disk
13. About

Each section is explained under "Actions".

## Actions

### General

| Control | What it does |
|---|---|
| Launch at login | Registers or removes DevHub as a login item (`SMAppService.mainApp`). An error shows in orange under the switch. When macOS needs approval, DevHub says so and opens System Settings → General → Login Items |
| Window | "Menu bar panel" (default): DevHub opens under the menu bar icon and closes on a click outside it. "Normal window": one window with a title bar, a Dock icon and a main menu (DevHub, File, Edit, Window). The close button and ⌘W hide it, DevHub keeps running. The menu bar icon, the global shortcut and the Dock icon show it on the current desktop. It opens at launch when it was open when DevHub quit. The change applies at once |
| Show Dock icon | Panel mode only. On: DevHub shows a Dock icon (activation policy `regular`). Off: menu bar only (`accessory`). Window mode always shows the Dock icon |
| Open DevHub from anywhere | The global shortcut: Off, ⌥⌘D (default), ⌃⌥Space, ⌃⌥D. Panel mode: opens or closes the panel. Window mode: shows the window on the current desktop, or hides it when it is in front |
| Keep the Mac awake during builds | On (default): the Mac does not go to sleep while a build of DevHub runs, and can sleep 30 seconds after it ends (ADR 030). The display follows Keep Display On of the Home chip |
| Keep the Mac awake during test runs | On (default): the same for a test run of the Tests tab |
| Keep the Mac awake while an AI session works | On (default): the same while a Claude Code or Copilot CLI session works. A session that waits for you does not count |
| Syntax colours in diffs | On (default): Swift code in every diff (requests, Git changes, commits, stashes) gets the colours of the Xcode light theme for keywords, types, strings, numbers, comments, attributes and directives (ADR 019). Off: one colour per line as before |

### Notifications

| Control | What it does |
|---|---|
| Notify while the panel is closed | The main switch, on by default. Off: no notification of the kinds below, except the script ones. Every event still goes to the Notifications screen (the bell) and to Recent on Home |
| Emoji in titles | On by default. A sign before the title of each notification shows the result: ✅ built or tests passed, 🚀 launched, ❌ build, tests or video failed, ⚠️ tests did not run, 👍 approved, ✏️ changes requested, 🟢 checks passed, 🔴 checks failed (also the base branch), 🎉 merged, 🚫 closed without a merge, 💬 comments, 👀 new review request, ⏰ review reminder, ✋ a CI job waits for your approval, 🔁 auto re-run, 🛑 auto re-run stopped, 📥 Inbox, 💥 crash, 🎬 video compressed, 🙋 an AI session needs you, ✅ an AI turn finished, 🤖 more AI sessions changed, ⏳ an AI limit reached 80 % or 95 %, 🔋 an AI limit refreshed. A script notification has no sign. Off: plain titles |
| Builds | A build or a launch finished, or the build failed. A click on the notification opens the run bar in the Simulators tab |
| Test runs | The tests of a worktree finished or did not run. A click opens the Worktrees tab |
| Pull Requests waiting for your review | The number of requests that wait for your review went up. A click opens that list |
| Reviews waiting for me for too long | A request waits for your review longer than "Remind me of a review after" (the picker under this switch: Never, 1, 2, 4, 8 hours or 1 day; default 4 hours). One reminder per request until it leaves your queue |
| Reviews of my pull requests | Someone approved your request or asked for changes. A click opens the request |
| Checks of my pull requests | The checks or pipeline of your request turned to failed. A click opens the request |
| Checks of my pull requests passed | The checks or pipeline of your request turned from running to passed. A click opens the request |
| Jobs of my pull requests waiting for approval | A CircleCI approval job of your request waits for your approval. A click opens the request, where the Approve button is |
| CI of the base branch | The latest CircleCI run of the base branch failed. A click opens the Git tab |
| Comments on my pull requests | Someone else commented on your request ("sam commented on #12"). Your own comments are silent. A click opens the request |
| My pull requests merged or closed | Your request was merged, or closed without a merge. A click opens the request |
| Watched pull requests | A request you watch got an approval, a request for changes, failed checks, a new comment, or was merged or closed. A click opens the request. |
| Inbox: mentions and requests on GitHub | Someone mentioned you, asked for your review or approval, assigned you, or commented where you take part, on GitHub. A click opens the request or the Inbox. |
| AI sessions | A Claude Code or Copilot CLI session needs your permission or asked a question, or a turn of one minute or longer finished. A click opens the AI tab |
| AI limits | A Claude or Copilot plan limit reached 80 % or 95 %, or such a limit has refreshed. Needs "Show usage for" in AI usage. A click opens the AI tab |
| Script notifications | A script printed a `notify` line. It shows even while the panel is open and when the main switch is off |
| Permission | Shows "Not asked yet", "Allowed" or "Denied". **Allow Notifications** asks macOS for permission. When denied, allow DevHub in System Settings → Notifications |

Rules of the notifications:

1. A notification needs the macOS permission.
2. Every kind except the script one appears only while the panel is closed and the main switch is on. A kind with its switch off never appears; its events still go to the Notifications screen.
3. A script line `@devhub {"notify": "Title", "body": "…"}` posts a notification even when the panel is open or the main switch is off, unless "Script notifications" is off.
4. The menu bar icon shows a circle while a build runs. After a failed build while the panel is closed, it shows a red dot until you open the panel. With "Show the CI state of my requests on the menu bar icon" on, it also shows a red dot while the checks of one of your open requests failed and an orange dot while a CircleCI job of one waits for an approval; these dots stay until the checks pass or the job is approved. With "Show a waiting AI session on the menu bar icon" on, it shows an orange dot while an AI session needs you; every other dot wins over it.
5. Changes of your own requests come from the read of the open requests every 5 minutes, or every 2 minutes while the panel is closed ([Pull Requests](pull-requests.md#other-places-that-use-the-same-data)). A refresh after an action of yours in DevHub (a comment, an approval) updates the baseline without a report.

6. The sign is added only to the macOS notification. The Notifications screen and Recent on Home keep the plain title.
7. A click on a notification opens DevHub at the place of the event: a request, the review list, the Worktrees tab, the run bar or the AI tab. Every event is also in the Notifications screen (the bell in the header, [Notifications](notifications.md)).

### AI usage

| Control | What it does |
|---|---|
| Show usage for | "Claude and Copilot" (the default), "Claude only", "Copilot only" or "Off". The usage chip and the menu bar show only the chosen providers, and DevHub reads only their usage. With Off, DevHub reads no token and calls neither api.anthropic.com nor api.github.com |
| Show usage in the header | Shows the usage chip in the panel header ([AI](ai.md#usage-chip)) |
| Show session usage in the menu bar | Shows the used percent of the first limit of the first chosen provider next to the menu bar icon |
| Track Claude Code and Copilot CLI sessions | On by default. DevHub reads the session files of the two tools in the home folder and knows which session works, waits for you or finished ([AI](ai.md#live-state-of-the-sessions)). Off: the reader stops, the AI tab shows no state and no "AI sessions" notification comes. ADR 028 |
| Show a waiting AI session on the menu bar icon | On by default. An orange dot on the menu bar icon while a session needs a permission or an answer. It has the lowest rank of the dots: a running build, a failed build and the CI dots win. Off while tracking is off |
| Write with AI and Explain use | Claude Code (the default) or Copilot CLI: the tool of "Write with AI" in the commit box and the new request form, and of "Explain" in the request details. The arrow next to each button picks the other tool for one run. `ai.textCommands` in `project.json` changes the command ([Pull Requests](pull-requests.md#write-with-ai-and-explain)) |
| Full context for Write with AI in the commit box, Full context for Write with AI in a new request, Full context for Explain | One switch per place, all off by default. Off: DevHub starts `claude` with `--setting-sources project,local --no-session-persistence`, so the `CLAUDE.md`, `AGENTS.md`, skills, rules, hooks and approved `.mcp.json` servers of the project load, and your global hooks, plugins, skills, MCP servers and claude.ai connectors do not. On: the run of that place loads your whole setup. A command from `ai.textCommands` and the Copilot CLI command are run as written. A session in a terminal always has the whole setup. The footer of the section says this. ADR 027 |

### Pull Requests

The title follows the code host: "Pull Requests" for GitHub, "Merge Requests" for GitLab.

| Control | What it does |
|---|---|
| Show the number of requests waiting for your review in the menu bar | Shows a count next to the menu bar icon, for example "3 PR" on GitHub or "3 MR" on GitLab. It counts open requests by other people, not drafts, that you have not approved. DevHub checks every 5 minutes |
| Show the CI state of my requests on the menu bar icon | On by default. A red dot on the icon while the checks of one of your open requests failed, an orange dot while a CircleCI job of one of them waits for an approval. The dot stays while that lasts; the hint of the icon names the request and the job |
| Remember what I reviewed | On by default. DevHub saves a fingerprint of the diff of each file when you approve, comment, ask for changes or mark every file as viewed, and shows the files that changed since in the details. Viewed marks stay until a file changes. Off removes everything it saved. See [Pull Requests](pull-requests.md#changed-since-your-review) |
| Forget Flaky Tests | The flaky tests DevHub found itself in this project (a test that failed in a CircleCI run and passed when the same commit ran again) with their count. The button removes them; the CircleCI Insights list stays |

### Projects

One row per project. The selected project has a filled indigo icon. A `launch identity` tag shows when the selected project has `launch.identity`.

| Action | What it does |
|---|---|
| Scheme field | The scheme Build & Run starts with. The run bar can switch it. A change applies at once |
| Bundle ID field | The fallback bundle ID for uninstall, deep links, push and the log process lookup. `xcode.bundleIDs`, `xcode.bundleID` and the last launch from DevHub come first ([Device identity](device-identity.md#the-bundle-id)). A change applies at once |
| Xcode picker | The Xcode of this project: "Default" (the `xcode.developerDir` of `.devhub/project.json`, else the Xcode of `xcode-select`) or one of the Xcode apps that Spotlight finds (`mdfind kMDItemCFBundleIdentifier == 'com.apple.dt.Xcode'`, newest first, read from `Contents/version.plist`; the Xcode of `xcode-select` and the chosen one are read from their `version.plist` when Spotlight does not list them). DevHub passes the choice as `DEVELOPER_DIR` to `xcodebuild`, `xcrun` and `xed`, and opens that Xcode with `open -a`. The selected project shows a line "Builds use …". Saved with the project. The run bar of the Simulators tab shows the chosen Xcode as a tag |
| Re-detect (circular arrows) | Finds the scheme and the bundle ID again in the project files, saves them and shows them in a toast |
| Remove (minus) | Asks inside the row, then removes the project from DevHub. The folder stays on disk. The last project cannot be removed |
| Add Project… | Opens a folder picker that starts in `~/Documents/Projects`. Adding a folder that is already in the list selects it |

How DevHub finds the scheme and the bundle ID (`XcodeProjectDetector`):

1. **Container:** the first `.xcworkspace` in the folder, else the first `.xcodeproj`.
2. **Scheme:** the first scheme name in sorted order, from `xcshareddata/xcschemes` and `xcuserdata/*/xcschemes`. For a workspace, the `.xcodeproj` files next to it count too. Without schemes: the container name, else the folder name.
3. **Bundle ID:** the shortest `PRODUCT_BUNDLE_IDENTIFIER` in the `project.pbxproj` files of the folder. DevHub skips values that contain `$`, `Tests`, `Extension`, `Widget`, `Intents`, `Clip` or `Notification`.

The project name is the folder name. `.devhub/project.json` can override the scheme and the bundle ID (`xcode.scheme`, `xcode.bundleID`).

### Project config

| Item | What it does |
|---|---|
| Layers | Lists the three config folders of the selected project with their paths: user, project and global. A folder that does not exist shows "(none)" |
| Create .devhub Starter | Writes `.devhub/project.json` into the selected project with what DevHub found: `name`, `kind`, `xcode.scheme` and `xcode.bundleID` (only for an Xcode project), `git.remote`, `git.host.kind` (after the first read of the remote) and `git.baseBranch`. Then it opens the file in the editor from Settings. Nothing is written when the file exists |
| Create .devhub Example | Writes an example `.devhub` folder into the selected project: `project.json`, actions, scripts and a custom tab. When the folder exists, nothing is written and the error shows in a toast |
| Reveal .devhub Folder | Opens the first config folder that exists, in this order: project, user, global. Without one, a toast says "No .devhub folder yet" |

Both buttons are off when there is no project.

### Global config folder

| Item | What it does |
|---|---|
| Path | Shows `~/.devhub`. A click copies the full path |
| Reveal | Opens the folder in Finder. When the folder does not exist, the row shows "not created" instead |

Actions, scripts and tabs in this folder appear in every project. An item with the same `id` in a project folder wins.

### Tools

| Control | Choices | Used by |
|---|---|---|
| Editor | Xcode, Cursor, VS Code, Zed | "Edit" on script rows in Home and custom tabs |
| Terminal | Terminal (default), iTerm2, Ghostty, Warp, cmux | Resume in the AI tab, "Fix threads with AI", `terminal` actions, and Open Terminal |

### Tickets

| Control | What it does |
|---|---|
| Ticket link | A URL with `{key}`, for example `https://tracker.example.com/browse/{key}`. A ticket chip opens it with the key in place of `{key}`. Without a link, a click on the chip copies the key |

A project can set its own pattern and link with `git.commitPrefix` and `git.ticketURL`.

### Git

| Control | What it does |
|---|---|
| Fetch when the Git tab opens | Never (default), or "If older than 5, 15, 30 or 60 min". DevHub runs Fetch once when the Git tab opens and the last fetch is older than this |

### Doctor

The Doctor section checks the tools that DevHub runs. It runs when the section appears, and on **Check Again**.

1. DevHub searches for each tool in `/opt/homebrew/bin`, `/usr/local/bin`, `~/.local/bin`, then in its own `PATH`.
2. DevHub runs the version command with a 5 second limit and shows the first version number in the output.
3. A found tool shows its version and path (click to copy). A missing tool shows "missing" in orange and **Copy Command** with the install command. A tool without a version also offers the install command. A tool with a minimum version (`circleci`: 1) shows "<version>, needs 1 or newer" in orange with the upgrade command. A tool that reports a newer version (`circleci version --json` with `outdated` and `latest`) shows "1.13.0, 1.14.0 available" in blue with the upgrade command; DevHub never updates a tool itself.
4. The **login row** of the code host of the current project ("gh login" or "glab login"; no row when the remote is not on GitHub or GitLab) shows the account and checks the token scopes. GitHub needs `repo` (pull requests), `read:org` (teams as reviewers; `write:org` or `admin:org` also count) and `notifications` (unsubscribe from pull requests); `gh auth status --active --hostname <host> --json hosts`. GitLab needs `api` (merge request actions and unsubscribe); `glab api user` and `glab api personal_access_tokens/self`. A missing scope is orange with **Copy Command**: `gh auth refresh --hostname <host> --scopes <missing>` on GitHub, `glab auth login --hostname <host>` on GitLab (a new token with the `api` scope). No login is orange with `<tool> auth login --hostname <host>`. A GitLab login without a personal access token shows "scopes unknown" in gray.
5. **CI Diagnostics…** in the header saves the CI diagnostics text (see the CircleCI section of the pull-requests page) through a save panel; it includes the latest CircleCI runs of the current branch and the base branch from the Git tab.
6. **Development setup** (after the notifications row): **Open Environment** opens Utils → Environment. It shows the tools, the `PATH` of the terminal and of DevHub, Homebrew and the shell files of this Mac, and what to fix there ([Utils](utils.md), ADR 033). Doctor and Environment find a tool and read its version in the same way, so they show the same numbers.
7. **Support bundle** (the last row): **Copy** puts one text for a bug report on the pasteboard, **Save…** writes it through a save panel ("DevHub support bundle <date>.txt"). It has the DevHub version, macOS, the settings without paths or links, the project kind, scheme and bundle, the config problems, the Doctor tools, the CI provider and its CLI, the last DevHub crash of the last 30 days, the last 50 Recent rows and the last 100 commands of every tool (20 lines from the start and 20 from the end of each output). Before it leaves DevHub, `RedactionPolicy` replaces tokens (`ghp_…`, `github_pat_…`, `glpat-…`, 40 hex characters such as a commit hash) with `<secret>`, every link with `<url>`, e-mail addresses with `<email>`, IPv4 addresses with `<ip>`, the project folder with `<project>`, the home folder with `~`, your user name with `<user>`, the bundle ids, schemes and project names with `<bundle>`, `<scheme>` and `<project>`, then the branches, logins, host, organization and repository and the words of `~/.devhub/anonymity-denylist.txt`. The CI diagnostics use the same policy.

| Tool | Version command | Purpose | Install command |
|---|---|---|---|
| `git` | `git --version` | Git tab, worktrees, branches | `xcode-select --install` |
| `xcodebuild` | `xcodebuild -version` | Build & Run | Install Xcode from the App Store, then `sudo xcode-select -s /Applications/Xcode.app` |
| `xcrun` | `xcrun simctl help` (shows "simctl") | Simulators, logs, launches | `sudo xcode-select -s /Applications/Xcode.app` |
| `gh` | `gh --version` | GitHub pull requests | `brew install gh && gh auth login` |
| `glab` | `glab --version` | GitLab merge requests | `brew install glab && glab auth login` |
| `circleci` | `circleci version --json` | CircleCI workflows, jobs and flaky tests (version 1 or newer) | `brew install circleci && circleci auth login`; an old or outdated version: `brew upgrade circleci` |
| `copilot` | `copilot --version` | Copilot CLI sessions | `npm install -g @github/copilot` |
| `claude` | `claude --version` | Claude Code sessions and AI review | `npm install -g @anthropic-ai/claude-code` |
| `python3` | `python3 --version` | Scripts of the example `.devhub` folder | `xcode-select --install` |
| `ffmpeg` | `ffmpeg -hide_banner -version` | Utils: compress videos (ffmpeg and ffprobe with libx264) | `brew install ffmpeg` |
| `jira` | `jira version` | Utils: Jira tickets (jira-cli, set up with `jira init`) | `brew install jira-cli && jira init` |

Two permission rows follow:

| Row | What it shows | Action |
|---|---|---|
| Accessibility | "allowed" or "not allowed". Build & Attach and Attach Last Build need it to click Debug → Attach to Process in Xcode | **Open System Settings** asks macOS for the permission |
| Notifications | "allowed", "denied" or "not asked" | none here; see the Notifications section |

A tool that a project does not use can stay missing.

### Disk

One row, "Free up disk space", with **Open Disk**: it opens Utils → Disk. The scan and the cleanup live there ([Utils](utils.md), ADR 020).

### About

Shows the app version (`CFBundleShortVersionString`) and the number of registered features.

## Config

The Settings tab reads no `.devhub` field for its own controls. It shows where the config lives:

1. The three config layers: [extensions §1](../extensions.md#1-where-files-live).
2. `xcode.scheme` and `xcode.bundleID` override the fields of the Projects section: [extensions §2](../extensions.md#2-projectjson).
3. `git.ticketURL` overrides the Ticket link for one project: [extensions §2](../extensions.md#2-projectjson).
4. The `launch identity` tag reads `launch.identity`: [Device identity](device-identity.md).

## Saved preferences

All keys live in the standard `UserDefaults` of the app.

| Key | Value |
|---|---|
| `app.settings` | One JSON object (`AppSettings`): `showDockIcon` (false), `showUsageStrip` (true), `showUsageInMenuBar` (true), `usageProviders` (`all`, or `claude` or `copilot`), `showReviewCountInMenuBar` (true), `globalShortcut` (`optionCommandD`), `editor` (`Xcode`), `terminal` (`Terminal`), `ticketURLTemplate` (empty), `autoFetchMinutes` (0), `notifyWhenPanelClosed` (true), `remembersReviews` (true), `aiTextProvider` (`claude`), `aiTextFullContext` (an object with the places you changed: `commitMessage`, `newRequest`, `explain`; empty by default), `scriptsFolder` (`~/.devhub/scripts`, not shown in Settings), `diffFontSize` (11), `diffSyntaxColors` (true) |
| `app.projects` | The project list: id, name, path, scheme, bundle ID |
| `app.selectedProject` | The id of the selected project |

The login item state lives in macOS (`SMAppService`), not in these keys. A missing field in `app.settings` gets its default value.

## Limits

1. With no project, the Settings tab shows "No project yet" until a project is added. Adding a project works from that screen and from the header menu.
2. The notification permission prompt and the menu bar icon state were checked by tests only.
3. The Doctor looks only in the folders listed above. A tool in another folder of your shell `PATH` shows as missing. Utils → Environment searches the `PATH` of the terminal and shows such a tool.
4. Re-detect reads only the top level of the project folder. A workspace or project in a subfolder is not found; set `xcode.container` instead.
5. The Editor and Terminal pickers offer a fixed list of apps. The terminal list and the `open` arguments of each terminal are in `TerminalCommandPolicy` (Domain).
6. Disk: the section only opens Utils → Disk. Its limits are on the Utils page.
