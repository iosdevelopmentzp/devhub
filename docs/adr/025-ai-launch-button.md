# ADR 025. AI launch button

Date: 2026-12-05. Status: accepted, not started. The owner accepted it on 2026-12-05; his decisions are in "Owner decisions" below. The phases and their briefs are in `docs/ui-redesign-plan.md` (phases 1a, 3a and 16a, and the "AI launch" paragraphs of the screen phases).

A picture of the button, the launch card and four screens is in an HTML file outside the repository. The orchestrator shows it to the owner.

Words in this ADR:

- **Touchpoint**: one place in the UI where a problem is shown and the button starts an AI session for it.
- **Launch**: DevHub writes a prompt, collects the files of the problem, and starts an AI tool in the terminal.
- **Launch card**: the small popover that shows what a launch will do, before it starts.
- **Session folder**: the folder where DevHub puts the prompt and the files of one launch.

## Context

The owner asked (2026-12-05) for a button that opens an AI session from the place where a problem shows: fix this build, answer this review comment, look at this failed job. The button has default prompts and each touchpoint can be customized. It must look "amazing" and still be clear: the user does not have to think about what it does. The session opens in the terminal of Settings, cmux or Terminal.

A second request came the same day: the files of the problem go with the session, as files or as links, and the user sees what is attached before the launch.

### What exists today

Launches in a terminal:

| Place (view) | Label | Shown when | Prompt builder | What the prompt holds | Runs in | Prompt file |
|---|---|---|---|---|---|---|
| Request details, header of the threads section (`PullRequestDetailsView`) | Fix with AI | an open request has threads | `ReviewPromptBuilder.prompt` | number, title, source and target branch, the address of the review page; per open thread: author, `file:line`, "a removed line", the text, the replies | the worktree of the source branch; DevHub creates it and runs the bootstrap when there is none | `~/.devhub/prompts/mr-<number>.md` |
| Request row, overflow and context menu (`PullRequestMenuItems`) | Fix Threads with AI ▸ tool | an open request has open threads | the same | the same | the same | the same |
| Worktrees, footer of the test run panel (`TestRunPanel`) | Fix with AI | the run has failed tests or compiler errors | `FixPromptBuilder.tests` | scheme, worktree name, the counts; per failed test: name, `file:line`, message; compiler errors and warnings | that worktree | `fix-tests-<worktree>.md` |
| Run bar, title of the build issues (`BuildIssuesList`) | Fix with AI | at least one error | `FixPromptBuilder.build` | scheme, checkout path, errors and warnings with `file:line` | the build source (`BuildStore.lastSourcePath`) | `fix-build-<scheme>.md` |
| Run bar, crash block (`CrashBanner`) | Fix with AI | the app that DevHub launched crashed | `FixPromptBuilder.crash` | process, bundle ID, version, exception, the path of the report, the messages, the first 20 frames with a mark on app frames | the last build source, else the project folder | `fix-crash-<app>.md` |
| AI tab "New", worktree row "Start AI Session Here", palette "Start Claude Code in …" | the tool name | always | none | nothing | the project folder or the worktree | none |
| AI tab row | Resume | the folder exists | none | `claude --resume <id>` or `copilot --resume <id>` | the session folder | none |

Answers as text, without a terminal (they stay as they are): "Write with AI" in the commit box and in the new request form, "Explain" in request details. They use `ai.textCommands` and the tool of Settings ("Write with AI and Explain use"); an arrow next to the button picks the other tool for one run.

How a launch works today:

1. The five "Fix with AI" places use one view, `AIProviderMenu`: a text link in the accent colour with a sparkles icon. A click opens a menu with "Claude Code" and "Copilot CLI". A hover hint says what is written and where the tool starts.
2. The store of the feature writes the prompt through `ReviewPromptRepository` into `~/.devhub/prompts/<name>.md`.
3. `AppActions.runAICommand` takes the command of the tool from `ai.commands` (default `claude "$(cat {prompt})"`, `copilot -i "$(cat {prompt})"`) and puts the quoted path in place of `{prompt}`.
4. `ShellWorkspaceOpener.runInTerminal` writes a `run-<uuid>.command` file and opens it with the terminal of Settings: `open -a <app> <file>`, or `open -na Ghostty --args … -e <file>`.
5. The activity log gets one line: "Started Claude Code on the build errors", with the folder.

### What is missing

1. Every click asks for the tool. There is no default tool for a launch.
2. Nothing shows the prompt, the tool or the terminal before the launch, and the prompt cannot be changed for one run.
3. The prompts are fixed in Swift. Only the command of the tool is in the config.
4. No file goes with the session. The build log, the `.xcresult` bundle, the pictures of a failed test and the job log stay in DevHub. The crash prompt has the path of the report, and that is the only link.
5. The prompt text does not pass through `LogRedactor`.
6. A prompt file is written over by the next launch with the same name and is never removed. Two projects share the folder, so `mr-12.md` of one project replaces `mr-12.md` of another.
7. The session has no name and no Remote Control.
8. DevHub keeps no record of a launch. The place of the problem does not show that a session exists for it.
9. Only five places have the button. A failed CI job, one review thread and a stopped rebase have none.
10. cmux is not in the terminal list. The branch of the cmux terminal adds it through `open -a cmux`, and a check by hand showed that this runs a `.command` file (D7).

## Decisions

### D1. One block and one flow

1. Every touchpoint uses the same button, the same launch card and the same launch code. A screen only says which touchpoint it shows and gives the data of the problem.
2. A plain click launches at once with the defaults. The second part of the button opens the launch card, where the user sees and changes everything first. This is the pattern that "Write with AI" has today: the main click uses the default, the arrow changes it for one run.
3. A touchpoint exists only where DevHub holds data that the user would copy by hand. A place where the AI tool can read everything from the checkout itself gets no button.
4. A launch never changes the active checkout (ADR 023 D1, decision 6: an action of a row runs once).

### D2. The button

Three looks were compared. The mockup shows all three.

| | Look | For | Against |
|---|---|---|---|
| A | Split capsule. Left part: the AI mark and the action with its count ("Fix 3 errors"). Right part: the tool and a chevron ("Claude ▾"). Soft AI tint, no solid colour | The label says what happens and with which tool. Two click targets with two clear roles. One look in every place | About 190 pt wide in the full form |
| B | Text link "Fix with AI ▾" in the accent colour, as today | Small. No new block | The tool is unknown before the click. Easy to miss. Every launch needs two clicks |
| C | Solid capsule with a colour gradient and white text | Easy to see | ADR 022 D2 allows the solid colour only for the main action of a screen. Next to Build & Run or Approve there would be two main actions |

**Decision: look A.** The owner agreed on 2026-12-05.

**Parts.**

- The AI mark: the `sparkles` symbol with a gradient from `Tint.indigo` to `Tint.pink`. This gradient is the one special detail of the button. It is used in no other place of the app, so the eye learns it as "an AI session starts here".
- The action: a verb and the thing, with the count when the touchpoint has one: "Fix 3 errors", "Fix 2 tests", "Fix 2 threads", "Fix this", "Investigate", "Resolve conflicts". `Typo.rowTitle` weight at the size of the place (12 or 13 pt).
- A thin divider, then the short tool name ("Claude" or "Copilot") and a chevron.
- Colours: two new `Theme` tokens. `Theme.ai` is the text and the divider (the indigo of `Tint`). `Theme.aiSoft` is the background (indigo at 10 %). No hex value outside `Theme`. The soft accent plate stays the mark of the selected tab; the AI tint is a different colour, so navigation and this action do not look the same.
- Shape: a capsule 26 pt high in a card header or a toolbar, 22 pt high inside a row. `Radius.control` when it stands in a row of square buttons.

**Sizes.** A pure rule picks the form by the free width, and a table test pins it:

| Form | Shows | Use |
|---|---|---|
| full | mark · "Fix 3 errors" · divider · "Claude ▾" | card headers, the Run bar, notices |
| short | mark · "Fix" · divider · "▾" | a thread footer, a narrow panel |
| icon | the mark in an `IconButton` | hover actions of a row (a job row, a failed test line) |

The icon form has a hover hint with the full sentence. A click launches; a right-click opens the same menu as the chevron.

**States.**

| State | Look | Click |
|---|---|---|
| Ready | soft AI tint | launches with the defaults |
| Hover | the background is stronger (colour and opacity only, ADR 022 D11); the hint shows | |
| Preparing | the mark pulses (`.symbolEffect(.pulse)`), the label says "Opening cmux…" or "Creating the worktree…"; the button does not take a click | |
| Session exists | a blue dot (blue is "running or current", ADR 022 D8) and the label "Resume in Claude"; the hint says when the session started | resumes that session (`claude --resume <id>`); the menu has "Start a New Session" |
| Not possible | grey, with the reason in the hint ("claude is not installed. See Settings → Doctor") | none |
| Failed | the button returns to Ready; the failure is an operation card and a red line in the activity log | |

"Session exists" holds while the problem is the same: the same list of build errors, the same failed test run, the same crash report, the same open threads, the same job. When the problem changes, the button is Ready again and the menu offers "Resume the Earlier Session". DevHub knows that a session exists, not that its terminal is still open (D7).

**What the user sees before the click.**

- On the button: the action and the tool.
- In the hover hint, one sentence: "Opens Claude Code in cmux, in ⌂ feature/ABC-123-short-title. Sends 3 errors and the build log (1,240 lines). ⌥-click to check or change it first."
- In the launch card: everything (below).

**The launch card.** It opens from the right part of the button, from ⌥-click, and from "Check First…" in the right-click menu. It is a popover 380 pt wide that points at the button. It is not a sheet and not an alert, and it does not change the layout of the row. It has, from top to bottom:

1. The title of the launch: "Fix 3 build errors".
2. Tool: a segment "Claude Code | Copilot CLI". The choice holds for this run. "Use as default" under the segment saves it.
3. "Runs in: ⌂ feature/ABC-123-short-title" (the wording of ADR 023 D6) and "Opens in: cmux". When DevHub must create a worktree first, the line says so.
4. Session name, and for Claude Code a switch "Remote Control".
5. Attachments: one line per file or link with a tick, a size and a note ("build log · 1,240 lines · secrets masked"). The user removes a tick to leave a file out (D5).
6. The prompt in a text field that can be changed. The part that DevHub writes from the data (the error list) is folded to one line "3 errors, 2 warnings" with "Show".
7. Buttons: "Open in cmux" (Return), "Copy Prompt", and a menu "Save as My Default" with "For This Project" and "For Every Project" (D6).

The card keeps its text while it is open. A key press in the prompt field changes only the local state of the field (ADR 022 D14).

**Right-click menu of the button:** "Fix with Claude Code", "Fix with Copilot CLI", "Check First…", "Copy Prompt", "Start a New Session" or "Resume the Earlier Session" when there is one, "Customize This Prompt…".

**Why not always the card first.** The owner asked for a quick launch. One click must be enough for the usual case. Settings gets a switch "Check the prompt before each launch" for a user who wants the card every time.

### D3. Touchpoints

The key is the name of the touchpoint in the config (D6). "Phase" is the phase of the redesign plan that places it.

**First** (priority 1):

| Key | Where the button is | Situation | What DevHub knows | Attachments (D5) | Label | Runs in | Phase |
|---|---|---|---|---|---|---|---|
| `buildErrors` | Run bar: in the line of the failed step, and in the header of the build issues card | Build & Run failed | scheme, configuration, target, checkout, errors and warnings with `file:line`, the build log | error list (in the prompt), build log (file) | Fix N errors | the checkout that was built | 13 |
| `failedTests` | Worktrees: header of the test run card; the icon form on a failed test line fixes that one test | a test run has failed tests or compiler errors | scheme, counts, failed tests with `file:line` and message, compiler errors, the `.xcresult` bundle, the pictures of failed tests | failure list (prompt), `.xcresult` (link), pictures of failed tests (copies), build log (file) | Fix N tests | that worktree | 16 |
| `crash` | Run bar: the crash notice line and its details | the app that DevHub launched crashed | exception, frames, the `.ips` report, app version; after phase 16 the branch and commit of that build; the log stream of the app when one ran | crash report (copy), the last log lines of the app (file) | Fix crash | the checkout of that build | 13 |
| `reviewThreads` | Request details: the trailing slot of the Conversation card; the "Needs attention" line; the row menu of the list | a request has open threads | number, title, branches, address, every open thread with `file:line`, text and replies, the diff lines at each thread | threads (prompt), diff lines of each thread (prompt), the request address (link) | Fix N threads | the worktree of the source branch | 12, 11 |
| `reviewThread` | Request details: the footer of one thread, next to Reply and Resolve; the same in a thread inside a diff | one comment needs a change | that thread, `file:line`, the diff lines, number, branches | the thread (prompt), its diff lines (prompt), the address of the comment (link) | Fix this | the worktree of the source branch | 12 |
| `ciJob` | Request details, Checks card: the icon form in the hover actions of a failed job row | one job failed | job name, stage, the failed step and its exit code, the end of the log, failed tests with messages, the flaky mark, the job address, the CircleCI artifact list | job log (file), failed step and failed tests (prompt), job address (link), artifact list (links) | Investigate | the worktree of the source branch | 12 |
| `ciChecks` | Request details: the "Needs attention" line when checks failed | the checks of a request failed | the same for every failed job, at most 5 jobs | the same, one log file per job | Investigate N jobs | the worktree of the source branch | 12 |
| `conflicts` | Git: the rebase and merge banner of the header | a rebase or a merge stopped on conflicts | the operation, the base branch, the files with conflicts | file list (prompt) | Resolve conflicts | the active checkout | 10 |
| `session` | Home: an icon in the summary header next to Finder, Xcode and Terminal; the context chip menu; the AI tab "New"; the worktree row menu; the palette | a new session with no prompt | the checkout | none | Claude Code (the tool name) | the active checkout, or the checkout of the row | 9, 7, 16 |

**Later** (priority 2, all placed by phase 16a):

| Key | Where the button is | Situation | What DevHub knows | Attachments | Label | Runs in |
|---|---|---|---|---|---|---|
| `baseBranchCI` | Home: the Today line "CI of main failed"; Git: the menu of the Checks step | CI of the base branch or of the branch failed | the run, the failed job, the commit, the log | job log (file), job address (link) | Investigate | the active checkout |
| `review` | Request details: "More" of the action row, for a request that waits for your review | you review a request with the help of the tool | number, title, description, branches, the files that changed since your review | the request address (link); no diff, the tool reads `git diff` in the checkout | Review with Claude | the worktree of the source branch |
| `ticket` | Tickets: the ticket page and the row menu | you start work on a ticket | key, title, description, comments, links, the branch name from `tracker.branchFormat` | description and comments (prompt), the ticket address and its attachments (links) | Start with Claude | the active checkout; the card offers a new worktree for the ticket branch |
| `logs` | Logs: the toolbar, next to Copy | the log shows an error | the lines that the filter shows, process, subsystem, simulator, the branch and commit of the build | the shown lines (file) | Investigate | the checkout of that build |
| `networkRequest` | Network: the header of the request details, for a failed or slow request | a request failed | method, address, status, time, headers, bodies, the mock rule that answered | the request and the response (file) | Investigate | the checkout of that build |
| `failedCommand` | Output panel: a failed entry; the failed operation card, next to Retry; the Command Line after a failed command | a command failed | the command, the folder, the exit code, the output | the output (prompt, or a file when it is long) | Investigate | the folder of the command |

The palette lists a command for each touchpoint that is live ("Fix 3 build errors with Claude"). Phase 16a adds it.

**No button:**

| Place | Why |
|---|---|
| Notifications, event and inbox rows | a click opens the place of the event, and the button is there |
| Simulator rows, device rows | no problem data |
| Worktree rows, other than "Start AI Session Here" | no problem data |
| Git: branch rows, History, Reflog, Stash, Changes | the tool reads all of it with `git` in the checkout. The commit message has "Write with AI" |
| Request list rows as a hover button | the row menu has the items; a button in every row would be noise |
| Network list rows | the details of a request have it |
| The notice on Home about a crash of DevHub itself | it is a bug report for DevHub, not work in the project |
| Disk, Compress Video, Settings, custom tabs | no problem data. A user adds an own AI action through the config (D6) |

### D4. Default prompts

A prompt has three parts:

1. **Facts.** DevHub writes them from the data: a title line, the facts of the problem, the error list or the threads. The user does not write this part.
2. **What to do.** A short instruction. This is the part that the config replaces.
3. **Attachments.** DevHub writes the list of files and links (D5).

The default instructions (English, as they go into the prompt):

| Key | Instruction |
|---|---|
| `buildErrors` | Make the build of {scheme} pass in this checkout. Fix the errors above. Change a warning only when it is part of an error. Keep each change small and in the style of the code around it. Build again to check. At the end, list each error with one line: what you changed. |
| `failedTests` | Make the failed tests above pass in this checkout. Fix the code under test first. Change a test only when the test itself is wrong, and say why. Run the failed tests again to check. At the end, list each test with one line: what you changed, or why you did not. |
| `crash` | Find the cause of this crash in this checkout. Start at the first frame marked (app) and read the attached report. Fix it with a small change, and add a test when the code allows it. At the end, say what caused the crash and what you changed. |
| `reviewThreads` | Work through the open review threads of {pr} above. Fix each point in this branch with a small change. When a point is wrong or needs a decision, do not change the code; write down why. Build and run the tests. At the end, give one reply line per thread. Do not post anything to the host. |
| `reviewThread` | Handle this one review comment on {file}:{line} of {pr}. Fix it with a small change, or explain why no change is needed. At the end, give me one reply line for the thread. Do not post it. |
| `ciJob` | The CI job {job} of {pr} failed at the step "{step}". Read the attached log and find the cause. When the cause is in this branch, fix it and run the same check here. When it is a flaky test or a problem of the CI service, do not change code; say what you found and what to run again. |
| `ciChecks` | The checks of {pr} failed. The failed jobs and their logs are listed above. Find the cause of each. Fix what this branch broke and run the same checks here. For a flaky test or a problem of the CI service, do not change code; say what to run again. |
| `conflicts` | A {operation} of {branch} onto {base_branch} stopped on conflicts in the files above. Resolve each conflict so that both changes keep their purpose. Do not continue the {operation}, do not commit and do not push. At the end, list each file with one line on how you resolved it. |
| `baseBranchCI` | CI of {base_branch} failed in {job} at commit {commit}. Find the cause from the attached log. Do not change code yet. Tell me whether my branch {branch} is affected and what the smallest fix is. |
| `review` | Help me review {pr}: {pr_title}. Read the diff from {base_branch} to HEAD in this checkout. List risky places, missing tests and questions for the author, each with file and line. Do not change files and do not post anything. |
| `ticket` | I start work on {ticket}: {ticket_title}. Read the description and the comments above, then look at the code. Propose a short plan with the files to change. Do not change files until I agree. |
| `logs` | These log lines come from {bundle_id} on {simulator_name}. Find what goes wrong and where in the code it starts. Do not change files until you have told me the cause. |
| `networkRequest` | The request {method} {path} ended with {status}. The attached file has the request and the response. Find the code that sends it and say why it fails. Do not change files until you have told me the cause. |
| `failedCommand` | The command above failed with exit code {exit_code} in {cwd}. Find the cause and fix it. Ask before a command that removes files or rewrites git history. |

The four builders of today (`ReviewPromptBuilder`, `FixPromptBuilder`) become the fact part and the default instruction of their touchpoints. Their texts stay close to what they say now.

### D5. Attachments

One rule decides how a thing goes with the session:

- **In the prompt**: short text that the tool needs at once (error list, threads, failed step). The limit is about 8,000 characters for one thing; a longer text becomes a file.
- **A file in the session folder**: long text that DevHub holds in memory or reads from a host (build log, job log, log lines, a request). Text files pass through `LogRedactor` when they are written.
- **A copy in the session folder**: a small file that may go away or that the tool cannot reach (a crash report, the pictures of a failed test).
- **A link**: a thing that is large, or that lives on a host (the `.xcresult` bundle by its path, the request, the job, a CircleCI artifact, a ticket).
- **Nothing**: a thing inside the checkout or in git. The tool reads it there.

| Thing | Touchpoints | How | Limit | Secrets |
|---|---|---|---|---|
| Errors and warnings with `file:line` | `buildErrors`, `failedTests` | in the prompt | 200 lines, then "and N more" | paths are written from the checkout root |
| Build log | `buildErrors`, `failedTests` | file `build.log` | the 20,000 lines that DevHub keeps | `LogRedactor` |
| `.xcresult` bundle | `failedTests` | link: the path, with the command that reads it (`xcrun xcresulttool get test-results tests --path …`) | none; the bundle is not copied | not changed |
| Pictures of failed tests | `failedTests` | copies in `attachments/`; only attachments that `xcresulttool` marks as part of a failure | 10 pictures, 5 MB each | not changed; each has its own tick in the card |
| Crash report (`.ips`) | `crash` | copy `crash.ips`; macOS removes old reports | 2 MB | `LogRedactor` |
| Last log lines of the app | `crash`, `logs`, `networkRequest` | file `app.log`; for a crash the 500 lines before it, for `logs` the lines that the filter shows | 2,000 lines | `LogRedactor` (the log parser applies it already) |
| CI job log | `ciJob`, `ciChecks`, `baseBranchCI` | file `job-<name>.log`: the failed steps with their last 200 lines each, as the log button reads them. The card has a tick "Whole log" | 5,000 lines | `LogRedactor` (the log reader applies it already) |
| Failed step, exit code, failed tests of a job | `ciJob`, `ciChecks` | in the prompt | 50 tests, 4,000 characters per message | none |
| CircleCI artifacts | `ciJob` | links with their names. The card has a tick "Download into the session folder", off by default; it runs the download that "Download All" runs today | 20 links; a download of 50 MB at most | not changed; the addresses need the CircleCI login of the user |
| Address of the request, the job, the comment, the ticket | all request, CI and ticket touchpoints | link | none | none |
| Diff lines at a review thread | `reviewThread`, `reviewThreads` | in the prompt, the lines that the thread row shows | 60 lines per thread | none |
| Whole diff of a request | `review` | nothing: `git diff` in the checkout | | |
| A network request with its response | `networkRequest` | file `request.json` | 200,000 characters per body, then cut with a note | `NetworkRequestRedactor`, then `LogRedactor` |
| Ticket description and comments | `ticket` | in the prompt | 8,000 characters, 20 comments | none |
| Ticket attachments | `ticket` | links | 20 links | none |
| Output of a failed command | `failedCommand` | in the prompt; a file `output.log` when it has more than 200 lines | 5,000 lines | masked already by `ShellRunner` |
| Files with conflicts | `conflicts` | the list in the prompt | none | none |
| A screenshot of the simulator | `crash`, `logs`, `networkRequest` | a tick in the card, off by default: DevHub takes one now with `simctl` and puts it into the session folder | 1 picture | not changed |
| A video of the simulator | none | not attached: the tools do not read video | | |

**The session folder.** `~/.devhub/sessions/<project folder name>/<date and time>-<touchpoint>-<short id>/`. It is outside the checkout, so nothing lands in git. It holds `prompt.md`, the files of the table, and `launch.json` (the touchpoint, the tool, the checkout, the session name, what was attached and where each thing came from). The folder `~/.devhub/prompts/` of today is no longer written; its files stay until the user removes them.

**How the tool reaches the files.** The command of the tool gets the session folder as an allowed folder (`--add-dir`, D7). The prompt lists every file with its full path, a short note, and its size, under "Attachments". Both tools read local text files and pictures.

**When the files are removed.** A pure retention rule runs when the app starts: a session folder older than 14 days is removed, and when all folders of all projects are over 500 MB, the oldest go first. The folder of a favourite session of the AI tab stays. `ai.launch.keepDays` changes the 14 days. Settings shows the size and has "Clean Now".

**Secrets.** The data layer writes every text file of a session folder and the prompt through `LogRedactor`. No code path writes such a file without it. The launch card says "secrets masked" on each text line. The prompt and the files go to the AI service of the tool that the user chose, as the prompt of today does (`docs/DEPENDENCIES.md`). A picture can show personal data; that is why each picture has its own tick.

### D6. Customization

**The schema.** New fields in the `ai` object of `project.json`:

```json
{
  "ai": {
    "commands": { "claude": "claude {flags} \"$(cat {prompt})\"" },
    "launch": {
      "tool": "claude",
      "remoteControl": false,
      "sessionName": "{label} · {subject}",
      "keepDays": 14
    },
    "prompts": {
      "buildErrors": "Make the build pass. Follow the build notes in AGENTS.md of this repository.",
      "ciJob": {
        "label": "Triage",
        "tool": "claude",
        "prompt": "Find out why {job} failed. Do not change files.",
        "context": "full",
        "attach": ["jobLog", "failedTests"],
        "commands": { "claude": "claude {flags} --permission-mode plan \"$(cat {prompt})\"" }
      },
      "networkRequest": { "enabled": false }
    }
  }
}
```

| Field | Type | Default | Effect |
|---|---|---|---|
| `ai.launch.tool` | `claude` \| `copilot` | the tool of Settings, else `claude` | the tool of a plain click |
| `ai.launch.remoteControl` | bool | the switch of Settings, else `false` | Claude Code sessions start with Remote Control |
| `ai.launch.sessionName` | string | `{label} · {subject}` | the name of the session; `{subject}` is the branch, the request or the job of the touchpoint; cut at 60 characters |
| `ai.launch.keepDays` | number | `14` | how long a session folder stays |
| `ai.prompts.<key>` | string or object | built in | a string is the same as `{ "prompt": "<string>" }` |
| `….prompt` | string | the instruction of D4 | replaces the "What to do" part; placeholders are expanded |
| `….context` | `full` \| `none` | `full` | `full`: facts, your text, attachments. `none`: only your text; put `{facts}` and `{attachments}` where you need them. Use `none` for a prompt that calls a skill of your own |
| `….label` | string | the label of D3 | the verb on the button |
| `….tool` | `claude` \| `copilot` | `ai.launch.tool` | the tool of a plain click at this touchpoint |
| `….attach` | [attachment name] | every attachment of the touchpoint that is on by default | which attachments have a tick when the card opens; `[]` attaches nothing |
| `….commands` | object | `ai.commands` | the command of each tool at this touchpoint, for example to start in plan mode |
| `….enabled` | bool | `true` | `false` hides the button at this touchpoint |

Attachment names: `issues`, `buildLog`, `resultBundle`, `testPictures`, `crashReport`, `appLog`, `jobLog`, `failedTests`, `ciArtifacts`, `links`, `diffLines`, `request`, `ticketText`, `output`, `screenshot`.

**A prompt as a file.** A file `ai/<key>.md` in a `.devhub` folder is the prompt of that touchpoint, with no JSON. It is the easy way for a long prompt, and it is what "Save as My Default" writes. In one layer a `prompt` in the JSON wins over the file.

**Layers.** The same three layers as every other config, the nearest wins: the user layer of the project (`~/.devhub/projects/<project folder name>/`), the project layer (`<repo>/.devhub/`), the global layer (`~/.devhub/`). The global layer has no `project.json`, so it gets one new file, `~/.devhub/ai.json`, that holds the content of the `ai` object. Fields merge one by one, as `project.json` files merge today. DevHub watches the `ai` folders and `ai.json` like the other config files.

**Placeholders.** Every context variable of `docs/extensions.md` section 3.4 in its lower-case form (`{branch}`, `{base_branch}`, `{checkout_path}`, `{worktree_path}`, `{scheme}`, `{configuration}`, `{simulator_name}`, `{bundle_id}`, `{project_name}`), and these:

| Placeholder | Value | Touchpoints |
|---|---|---|
| `{facts}` | the fact part that DevHub writes | all |
| `{attachments}` | the attachment list | all |
| `{session_dir}` | the session folder | all |
| `{errors}`, `{failures}`, `{threads}` | the error list, the failed tests, the threads, as blocks of text | where they exist |
| `{log}` | the path of the log file of the touchpoint | `buildErrors`, `failedTests`, `ciJob`, `crash`, `logs` |
| `{pr}`, `{pr_number}`, `{pr_url}`, `{pr_title}` | the request in the words of the host (`#12` or `!12`), its number, address and title | request and CI touchpoints |
| `{file}`, `{line}` | the place of a thread or of a failed test | `reviewThread`, a single failed test |
| `{job}`, `{job_url}`, `{step}`, `{exit_code}`, `{commit}` | the failed job, its address, the failed step and its exit code, the commit | CI touchpoints, `failedCommand` for `{exit_code}` |
| `{operation}` | `rebase` or `merge` | `conflicts` |
| `{ticket}`, `{ticket_url}`, `{ticket_title}` | the ticket | `ticket`, and every touchpoint whose branch has a ticket key |
| `{method}`, `{path}`, `{status}` | the request | `networkRequest` |
| `{cwd}` | the folder of the command | `failedCommand` |

A placeholder that the touchpoint does not have stays as written and shows as a config problem, like a bad header line of a script.

**How it fits `ai.commands`.** `ai.commands` stays the command of each tool for every launch. Its default gets one new placeholder, `{flags}`: `claude {flags} "$(cat {prompt})"` and `copilot {flags} -i "$(cat {prompt})"`. DevHub puts the session name, the session ID, the session folder and Remote Control into `{flags}` (D7). A command of the user without `{flags}` keeps working; the launch card then says that the name, Remote Control and the session folder are not passed. `ai.reviewCommand` stays the old name of `ai.commands.claude`. `ai.textCommands` does not change.

**How it fits config actions.** Two mechanisms, for two needs:

- A built-in touchpoint needs data that only its screen has (the errors, the threads). It is configured in `ai.prompts`. It is not a config action.
- An own AI button of the user is a config action with a new `run` shape: `{ "ai": "<prompt text>", "tool": "claude" }`. It uses the placements, the inputs, `cwd`, `when` and the context variables that every action has, so it can stand in `home.quickActions`, `git.pills`, `pullRequests.row`, `worktrees.row`, a custom tab or the palette. DevHub draws such an action with the AI mark and starts it through the same launch code, with a session folder and a session name. `tool` is optional.

```json
{
  "id": "triage-request",
  "title": "Triage with Claude",
  "placements": ["pullRequests.row", "palette"],
  "run": { "ai": "Read {pr_url}. Tell me what blocks the merge and what I must do next." },
  "cwd": "checkout"
}
```

No new placement is needed. The built-in touchpoints are not placements, because a config action at such a place would not get the errors or the threads.

**Settings.** A section "AI launch" in Settings:

1. "Fix with AI uses": Claude Code or Copilot CLI.
2. "Remote Control for Claude Code sessions": a switch.
3. "Check the prompt before each launch": a switch, off by default.
4. Prompts: one row per touchpoint with its name, where it shows, and a tag for where its prompt comes from (Built in, Global, Project, Mine). "Show" opens the prompt in the row. "Customize…" writes `ai/<key>.md` with the current text into the layer that the user picks and opens it in the editor of Settings. "Reset" removes a file that DevHub wrote, after an inline confirmation.
5. Session files: the size, the days, "Clean Now" with an inline confirmation, "Show in Finder".

Order of the tool choice, the first that is set wins: the choice in the launch card for one run, `ai.prompts.<key>.tool`, `ai.launch.tool`, Settings, `claude`.

### D7. The launch

**Which checkout.** A launch runs in the checkout that the problem belongs to. This is not always the active checkout. The column "Runs in" of D3 has the rule of each touchpoint. For a request touchpoint: the worktree of the source branch; the main checkout when it is on that branch; when neither exists, DevHub creates the worktree and runs the bootstrap, as "Fix with AI" does today. The hint and the card say "Creates a worktree for feature/ABC-123-short-title" before the click. The card and the hint always show the line "Runs in: …" with the house icon for the main checkout and the stack icon for a worktree (ADR 023 D6). A launch does not change the active checkout and does not pin a build source.

**Steps of a launch.**

1. Find the checkout. Create the worktree when the touchpoint needs one.
2. Read what is not in memory yet (the job log, the pictures of the failed tests).
3. Create the session folder, write the files through `LogRedactor`, write `prompt.md` and `launch.json`.
4. Build the command of the tool from `ai.commands` (or the commands of the touchpoint) with `{prompt}` and `{flags}`.
5. Start it in the terminal of Settings, in the checkout.
6. Save a launch record and write the activity line.

The click shows the "Preparing" state at once, and steps 1 to 5 run off the main actor (D10). A launch that takes longer than a moment (a new worktree, a download) is an operation card with its steps and Stop, like every other long action.

**The flags.** DevHub fills `{flags}`:

| Tool | Flags |
|---|---|
| Claude Code | `--name <session name>`, `--session-id <new UUID>`, `--add-dir <session folder>`, and `--remote-control <session name>` when Remote Control is on |
| Copilot CLI | `--add-dir <session folder>` |

All four Claude Code flags are in the help text of `claude` 2.1.337. The wiring phase checks with a real run that the flags and the prompt argument work together in one command, and it fixes the order in a test of the command rule.

Phase 3a (2026-12-05): the real run did not happen and stays open. The order comes from the help text of `claude` 2.1.337: `--add-dir <directories...>` takes several values, so it never stands right before the prompt. The flags are `--add-dir <folder> --name <name>`, then `--remote-control <name>` when it is on, then `--session-id <uuid>`, which takes one value and comes last. `AILaunchCommandPolicyTests` pins this order. A `session` launch has no prompt and runs `<tool> <flags>`.

**Session name.** From `ai.launch.sessionName`. Examples: "Fix build · feature/ABC-123-short-title", "Fix threads · #12", "Investigate unit-tests · #12", "Fix crash · Example App". The same name is the name in Claude Code, the Remote Control name, and the workspace name in cmux when the cmux tool is used.

**Remote Control.** Off by default, because it makes the session reachable from the other devices of the user through the account of the tool. One switch in Settings turns it on for every Claude Code launch; `ai.launch.remoteControl` does the same for a project; the launch card has the switch for one run. Copilot CLI has no such mode, and the card hides the switch.

**The launch record.** DevHub saves the last 100 launches of a project: touchpoint, a key of the problem, tool, checkout, session ID, session name, time, session folder. It gives three things: the state "Session exists" of the button, a tag in the AI tab that says where a session came from ("Fix build · feature/ABC-123"), and the list for the retention rule. For Claude Code the session ID is known at once (`--session-id`). Copilot CLI gives no way to set the ID, so DevHub finds the session by its folder and its start time when it reads the session list; when it finds none, the button has no "Session exists" state for that launch.

**Terminal.** The launch uses `WorkspaceOpening.runInTerminal` with the terminal of Settings → Tools → Terminal. Terminal, iTerm2, Warp and Ghostty work as today.

**cmux.** DevHub starts a session in cmux as in the other terminals: `open -a cmux <file>.command` (way A). No new executable is needed.

The check by hand (2026-12-05, cmux 0.65.2, made by the orchestrator session with the owner's consent) gave:

| Command | Result |
|---|---|
| `open -a cmux <folder>` | exit code 0; a new cmux workspace opens in that folder, its title is the folder path, and it is selected |
| `open -a cmux <file>.command` | exit code 0; a new workspace with the title "Terminal" opens and runs the script. The shell starts in the folder of the script, not in the checkout |

What follows for the launch:

1. The `.command` file changes to the checkout itself. `ShellWorkspaceOpener.runInTerminal` writes `cd <checkout> || exit 1` into the file already, so nothing changes there.
2. The cmux case of `TerminalCommandPolicy` is the default case: `open -a cmux <file>`. The fallback with the clipboard is not needed and is not built.
3. Every launch opens a new workspace and selects it. A launch in the background is not possible with way A.
4. The workspace title is "Terminal", not the session name. Claude Code sets the terminal title from `--name`; whether cmux shows that title on the workspace was not checked. Phase 3a looks at it once and writes the result here. The session name is in Claude Code and in the AI tab in every case.

   Phase 3a (2026-12-05): not checked, still open. The check opens a cmux window, and the picture runs of that session were blocked, so it did not run.

**The `cmux` command line tool, a later option (way B).** The tool is inside the app (`cmux.app/Contents/Resources/bin/cmux`) and talks to the running app. Its help text (0.65.2) lists `new-workspace` with `--name`, `--cwd`, `--command` and `--focus`. It would give a workspace with the session name, a launch that stays in the background, and "go to the workspace of this session" in place of a second session. It is not needed for the launch, and it is not part of this ADR. It is a new executable: it needs the risk analysis of `.claude/rules/dependencies.md` and the owner's "yes" (`Scripts/allowed-tools.txt`, `docs/DEPENDENCIES.md`). Not checked: whether the tool needs a password for its connection, the first version with `--command`, the licence, and whether it sends data anywhere. It would stay behind `TerminalCommandPolicy`, so the launch code would not change.

**Activity log and Output.**

- Success: one activity line "Started Claude Code: Fix 3 build errors", detail "⌂ feature/ABC-123-short-title · cmux · 2 attachments", outcome info. A click opens the AI tab at that session.
- Failure: "Could not open cmux" with the error text, or "Could not prepare the session" with the step that failed, outcome failure. Never a silent `catch`.
- Output panel: every command of the launch is in the command log, as today: the `open` command, a job log read, an artifact download, a `simctl` screenshot. The prompt text is not printed there; the path of the session folder is.
- The prompt is never passed on a command line. It is read from the file by the shell (`$(cat …)`), as today.

### D8. Shape in the code

No new tool and no new host for the first form (way A). The layers stay as they are.

**Domain**

| New or changed | For |
|---|---|
| `AILaunchTouchpoint`: the keys of D3 with their label, default instruction and attachment kinds | D3, D4 |
| `AILaunchRequest`: touchpoint, the placeholder values, the fact text, the attachments, the checkout rule | D1 |
| `AIAttachment` and `AIAttachmentPolicy`: in the prompt, file, copy or link; the limits of D5 | D5 |
| `AILaunchPromptPolicy`: facts, instruction, attachment list; placeholder expansion with `PlaceholderExpander` | D4, D6 |
| `AIConfig` gets `launch` and `prompts`; `AILaunchSettingsPolicy` merges the layers and says where each prompt comes from | D6 |
| `AILaunchCommandPolicy`: the flags, the session name, the command; the `ai.commands` rule moves here from `GitSettingsPolicy` | D7 |
| `AILaunchRecord`, `AISessionRetentionPolicy` | D5, D7 |
| Port `AISessionFolderRepository`: create a folder, write text, copy a file, remove folders, sizes. It replaces `ReviewPromptRepository` | D5 |
| `StartAISessionUseCase`: the six steps of D7 | D7 |
| `TerminalCommandPolicy`: the cmux case (the policy comes from the branch that adds cmux) | D7 |
| A config action `run` of the kind `ai` | D6 |

**Data, Mocks, TestSupport**

| New or changed | For |
|---|---|
| `FileAISessionFolderRepository` under `~/.devhub/sessions/` with an injected root; every text write goes through `LogRedactor` | D5 |
| The config loader reads `~/.devhub/ai.json` and the `ai/*.md` files of each layer; the watcher watches them | D6 |
| A mock and a spy for the new port | all |

**Presentation**

| New or changed | For |
|---|---|
| `Features/AILaunch/`: `AILaunchStore` (the state of each problem key, the launch records, the card model), `AILaunchButtonModel` and its mapper, `AILaunchCardModel` and its mapper | D2 |
| `AILaunchPoint`: the view that a screen places. It takes a touchpoint and a request, and it holds the button, the hint, the menu and the card | D1 |
| `AILaunchMenuItems`: the same choices for a row menu | D2 |
| `AppActions`: `fixThreads`, `fixTests`, `fixBuild`, `fixCrash` and `startAISession` go through `StartAISessionUseCase` | D7 |
| `AIProviderMenu` is removed when its last user moved to `AILaunchPoint` | D2 |

**UI**

| New | For |
|---|---|
| `AILaunchButton`: the split capsule with its forms and states. It takes plain values (label, tool name, state), because `DevHubUI` does not know the Domain | D2 |
| `AILaunchMark`: the sparkles symbol with the gradient | D2 |
| `Theme.ai`, `Theme.aiSoft` | D2 |
| A pure rule for the form by width, with a table test | D2 |

Tests: the prompt rule (three parts, `context: none`, an unknown placeholder), the attachment rule (every limit, text over the size becomes a file), the settings rule (three layers, a string in place of an object, the file against the JSON, the tool order), the command rule (the flags of each tool, with and without `{flags}`, with and without Remote Control), the retention rule, the repository over a `TemporaryDirectory` (a secret in a log is masked in the written file), the use case over spies (the order of the steps, a failed step is logged and stops the launch), the store (the states, "Session exists" ends when the problem key changes), the button and card mappers, the form rule.

### D9. Place in the redesign plan

Three new phases and one paragraph in eight briefs. All of it is in `docs/ui-redesign-plan.md`.

| # | Phase | After | Wiring | What |
|---|---|---|---|---|
| 1a | AI launch block | 1 | no | `AILaunchButton`, `AILaunchMark`, the two `Theme` tokens and the form rule in `DevHubUI`. Phase 1 is in `main`; its brief did not change |
| 3a | AI launch core | 1a, 3 | yes | Domain, Data, the store, `Features/AILaunch/`, the config, `run.ai`, and `AppActions`. The five buttons of today keep their look and already launch through the new code |
| 16a | AI launch: later touchpoints and Settings | 16 | no | the priority 2 touchpoints, the palette commands, the Settings section |

The screen phases place the priority 1 touchpoints while they rebuild the same views: phase 7 (chip menu), 9 (Home icon), 10 (conflicts), 11 (row menu), 12 (threads, one thread, job, checks), 13 (build errors, crash), 16 (failed tests, AI tab, worktree row). Each of them edits only its own files and calls `AILaunchPoint`, so two phases of one wave share no file.

The wiring order is 1, 3, 3a, 7, 8, 14, 15, 16. Phase 3a takes the wiring slot between phase 3 and phase 7. This is the cost: phase 7 waits for one more phase. The gain: phases 9 to 13 place the button in the views that they rebuild anyway, and no screen is touched twice. The owner chose this order on 2026-12-05.

### D10. The UI stays responsive

The rule of `AGENTS.md` (UI) holds here: a new feature adds no heavy work to the main thread. For the button this means three things.

1. **A click shows the launch state at once.** The click handler does one thing on the main actor: it sets the state of that problem to "Preparing" in `AILaunchStore`. The button changes in the same frame. Everything else starts in a task that runs off the main actor.
2. **A launch does its work off the main actor.** The table below says where each part runs.
3. **A view builds no model in `body`.** The button model of a row is a value that the mapper of the screen builds when its inputs change (ADR 021). The launch card model is built once when the card opens and again only when the tool, a tick or the data changes. A key press in the prompt field changes local state of the field and builds nothing.

| Part of a launch | Where it runs | Main thread cost |
|---|---|---|
| Set "Preparing", show the operation card | main actor | one state change |
| Take the data of the problem from the store of the screen | main actor | a copy of values that exist already (the issue list, the threads, the log lines). Swift arrays are copied by reference, so no line is touched |
| Build the fact text, expand the placeholders, build the attachment list | off the main actor, in `StartAISessionUseCase` (pure rules of the Domain) | none |
| Join the log lines, `LogRedactor`, write the files of the session folder | off the main actor, in `FileAISessionFolderRepository` | none. This is the heaviest part: up to 20,000 lines pass the redaction rules |
| Copy the crash report and the pictures | off the main actor, in the repository | none |
| Export the pictures of a failed test run (`xcresulttool`) | `ShellRunner` | none |
| Read a job log, the failed tests of a job, the artifact list; download artifacts | `ShellRunner` (`gh`, `glab`, `circleci`) | none |
| Take a simulator screenshot | `ShellRunner` (`simctl`) | none |
| Create a worktree and run the bootstrap | `ShellRunner`, as today | none |
| Open the terminal | `ShellRunner` (`open`) | none |
| Save the launch record, write the activity line, set "Session exists" | main actor | one small value, written through the key-value store as other preferences are |
| Read `ai.json` and the `ai/*.md` files, merge the layers | off the main actor, with the config read that exists | none; the store keeps the merged value |
| Remove old session folders, count their size | off the main actor, once after app start and on "Clean Now" | none |

More rules:

- **No timer and no polling.** Nothing in this ADR runs on a schedule. "Session exists" changes on three events: a launch ends, the session list of the AI tab is read again (it has its own cache already), or the problem changes.
- **The button does no file check.** Whether the session of a record still exists is known from the session list in memory, not from a look at the disk in `body` or in a mapper.
- **The launch card opens at once.** It shows the title, the tool, the checkout and the attachments that are in memory. A size that needs a read (the lines of a job log that was not opened yet) shows "…" and fills in when the read ends. The prompt text of the card is built off the main actor and arrives as one value.
- **A hover does nothing.** The hint text is part of the button model. No read starts on hover.
- **Rows.** A row reads only its own button model. A job row does not depend on the launch state of another job. The pulse of "Preparing" is one symbol effect on one button and stops when the launch ends.
- **Stop.** A launch that is an operation can be stopped. Stop ends the running process and removes the session folder that was started.

What the phases must show: phase 3a has a test that the repository and the shell calls of a launch do not run on the main actor, and a store test that the state is "Preparing" before the first of these calls. Every phase that places a touchpoint runs the bench of ADR 022 D14; phase 12 also shows that the touchpoints add no mapper call per key press. Phase 16a puts the `logs` and `failedCommand` buttons into a toolbar and into the hover actions of one entry, never into each line of a long list.

Main thread cost of each recommended touchpoint:

| Touchpoint | Read at launch | Main thread cost at launch | Cost while the screen is shown |
|---|---|---|---|
| `buildErrors` | none: the issues and the log lines are in `BuildStore` | a copy of two arrays | one button model per build result |
| `failedTests` | the pictures of failed tests, through `xcresulttool` | a copy of the failure list | one button model per test run; one per failed test line, built with the line model |
| `crash` | a file copy | a copy of the report value | one button model per crash |
| `reviewThreads`, `reviewThread` | none: the threads and their diff lines are in the details model | a copy of the thread values | a part of the details model, built again only when the threads change |
| `ciJob`, `ciChecks` | the job log, when it was not read yet | a copy of the job values | a part of the job row model, built again only when that job changes |
| `conflicts` | none: `BranchStatusStore` and the Git state hold the operation and the files | a copy of the file list | one button model in the header model |
| `session` | none | none | none |
| `baseBranchCI` | the job log | a copy of the run value | one button model |
| `review` | none | none | one menu item |
| `ticket` | the ticket details, when the page was not opened yet (`jira`) | a copy of the ticket value | one button model |
| `logs` | none: the lines are in the Logs store | a copy of the line array by reference; the filter of the screen is applied to the copy off the main actor | one button in the toolbar |
| `networkRequest` | none | a copy of one request | one button in the details header |
| `failedCommand` | none | a copy of the output | one button model per failed entry, built with the entry model |

### D11. Size of the work

The sizes are in the time of one AI session, not in days of a person. They are estimates of this ADR, not measured values. The time of the bench runs and of the picture run is not in them (about 10 minutes per phase, mostly waiting).

| Work | Session time | Note |
|---|---|---|
| Phase 1a, the block | 30 to 60 minutes | six small files and one table test |
| Phase 3a, the core | 3 to 5 hours, in one session or in two | the largest part: about 20 Domain and Data files with tests, the store, the card, the config decoder with `docs/extensions.md`, the move of five launches |
| The touchpoint paragraph of phase 7, 9, 10 or 11 | 15 to 30 minutes each, inside the phase | one call of `AILaunchPoint` or `AILaunchMenuItems` and one mapper test |
| The touchpoint paragraph of phase 12 | 45 to 90 minutes, inside the phase | four touchpoints, with the model parts of ADR 021 |
| The touchpoint paragraph of phase 13 or 16 | 30 to 60 minutes each, inside the phase | two or three touchpoints |
| Phase 16a, the later touchpoints and Settings | 2 to 4 hours | six touchpoints of 20 to 40 minutes each, the palette commands, the Settings section of about one hour |
| The `cmux` command line tool (way B), a later option that needs the owner's consent | 30 to 60 minutes | one more case in `TerminalCommandPolicy`, the dependency records, a test |

All of it, without way B, is about 8 to 15 hours of session time.

No item of this ADR was left out because of its size. Priority 2 is an order by use, not by cost: each of its touchpoints is 20 to 40 minutes. The owner can move any of them into the phase of its screen (for example `baseBranchCI` into phases 9 and 10, `review` into phase 12), and then phase 16a gets smaller. The items that are not in the plan are out for another reason: way B is not needed for the launch and needs a consent, a video cannot be read by the tools, and a reply posted by DevHub is an action on the host that stays with the user.

## Rejected

- **Look B, the text link of today.** The tool is not known before the click, and every launch needs two clicks.
- **Look C, a solid gradient capsule.** It breaks the rule that one screen has one solid action.
- **One "Ask AI" button in the header for the whole app.** It is far from the problem, and the user has to think about what it will send. The palette commands of phase 16a give the keyboard path with no new place in the header.
- **Always open the launch card first.** One more click for every launch. It is a switch in Settings for the user who wants it.
- **The launch card as a block under the row.** A config action opens its inputs under the row, but the card is higher than a row and would push a list down from many different places. A popover has the same size and place rule everywhere.
- **A config action for every built-in touchpoint.** An action cannot get the errors, the threads or the job log. The built-in touchpoints get `ai.prompts`; the user's own buttons get `run.ai`.
- **A new placement for each touchpoint.** The same reason, and the placements of today would get rows that only work for one kind of action.
- **Session files inside the checkout.** They would show in `git status` unless every project ignores the folder.
- **Session files in the temporary folder.** A session is resumed days later, and its prompt names the files.
- **Copy the `.xcresult` bundle.** It can be hundreds of megabytes. Its path is enough.
- **A button in every row of Notifications and of the request list.** The place of the problem has the button; a list of buttons is noise.
- **Post the reply of the tool into the review from DevHub.** The tool gives a reply line, and the user posts it. A change on the host stays an action of the user.

## Owner decisions

Given on 2026-12-05 through the orchestrator session.

| # | Question | Decision |
|---|---|---|
| 1 | The look | Look A: the split capsule "Fix 3 errors │ Claude ▾" in the soft AI tint with the gradient mark. The label names the tool |
| 2 | The click | A plain click launches at once. The right part of the button and ⌥-click open the launch card. Settings has the switch "Check the prompt before each launch", off by default |
| 3 | cmux | Way A: `open -a cmux <file>.command`. The check by hand of 2026-12-05 showed that it works (D7). The `cmux` command line tool is not needed; it stays a later option |
| 4 | Remote Control | Off by default. A switch in Settings turns it on |
| 5 | The plan | Phase 3a runs before phase 7. The screen phases place the touchpoints |
| 6 | The global file | `~/.devhub/ai.json` |
| 7 | Session files | `~/.devhub/sessions/`, 14 days, 500 MB |
| 8 | Attachments by default | Pictures of failed tests are attached. A download of CircleCI artifacts and a screenshot of the simulator are off |
| 9 | A new worktree on a click | A request touchpoint creates the worktree of the source branch when there is none, as today, and the hint says so before the click |
| 10 | Priority 2 | The list and the order of D3 |

## Step log

| Commit | What it did |
|---|---|
| `fbe68e4` | Phase 1a: `AILaunchButton` and its parts in `DevHubUI` (`AILaunchState`, `AILaunchButtonForm`, the pure rule `AILaunchButtonFit`, `AILaunchMark`), `Theme.ai` and `Theme.aiSoft`. No screen uses it yet. |
| `6e309ff` | Phase 3a: the AI launch core (touchpoints, prompt and attachment policies, `StartAISessionUseCase`, the session folder, `ai.launch`, `ai.prompts`, `ai.json`, `run.ai`, the launch card); the existing Fix with AI buttons use it. Open: the cmux title check and a real run with a prompt. |
