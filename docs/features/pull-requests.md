# Pull Requests

The Pull Requests tab (⌘3) lists the pull requests (GitHub) or merge requests (GitLab) of the project. You can read the details, review threads and files, and approve, merge or update a request.

DevHub does not call the web API itself. It runs the command line tool of the host: `gh` for GitHub, `glab` for GitLab. The tool keeps the login token. On GitLab the tab title is "Merge Requests", a number is `!12` and checks are "pipeline". On GitHub the title is "Pull Requests", a number is `#12` and checks are "checks".

Code: `Packages/DevHubKit/Sources/DevHubPresentation/Features/PullRequests/`, `DevHubDomain/Repositories/CodeHostRepository.swift`, `DevHubData/GitHub/`, `DevHubData/Git/Glab*`.

## How DevHub finds the host

1. DevHub reads `git remote get-url <remote>` and converts it to a web URL (`git@github.com:example/app.git` becomes `https://github.com/example/app`).
2. The host kind is `git.host.kind` when set. Without it, a host name that contains `github` means GitHub. Every other host means GitLab.
3. The host name for the tool is `git.host.name` when set, else the host of the URL.
4. The project path is the URL path, for example `example/app`.

In the commands below, `<repo>` is `example/app` on `github.com` and `<host>/example/app` on another GitHub host. `<project>` is the percent-encoded GitLab path, for example `example%2Fapp`.

## What it shows

### Toolbar

One row over the list (`ScreenToolbar`, ADR 022 D5, phase 11 of the redesign):

| Control | What it does |
|---|---|
| Scope | A grey track with Mine (you opened them), To review, Assigned (assigned to you), All |
| State (a menu that shows its value, "Open ▾") | Open, Merged, Closed, Any state. Starts at Open on each launch. Disabled for "To review": that scope is always Open |
| Filter ▾ | Target branch, Labels (several at once; a request must carry every chosen label), Author, Assignee, Reviewer (a requested reviewer), "Only with conflicts", "Only ready to merge", Clear Filters. The label says "Filter (2)" with two active filters, and the icon is blue. The lists hold the values of the loaded rows. Active filters show as chips under the toolbar; the ✕ on a chip removes that one filter. A click on a label in a row adds or removes that label in the filter |
| View ▾ | The list style: Detailed (two attention tags in colour, the other facts in grey), Calm (the tags in grey, colour only for conflicts; the state column keeps its colours), Compact (one line per request with the state column). Under a divider the notifications of the host: "Unsubscribe from All by Others (N)" unsubscribes you on the host from every open request by other people that you are subscribed to, in the loaded open list; "Subscribe Again (N)" subscribes you again to the ones DevHub unsubscribed (saved per project). Your own requests are never changed. One request: its row menu |
| Count | The number of requests in the list, in a grey plate |
| Filter field | "Filter merge requests" (⌘F, Esc clears) |
| Refresh | Reads the requests again. While a read runs over a shown list, a thin progress line runs under the toolbar and the list stays in place |
| New… | Opens the new request form for the branch of the active checkout of the header (the hint names the branch). Disabled when that checkout has no branch |

At 860 points and wider, Filter and View show their labels. Narrower, they fold into icons with hints. Under 700 points, New… moves to a row above, so the filter field stays directly over the list (`PullRequestsToolbarFit`). Nothing is cut at 640 points.

### List

Each row (`PullRequestRow`) shows:

- an accent stripe 3 points wide at the left edge when the request changed since your last visit to this scope;
- the avatar of the author and the title, up to two lines;
- a grey facts line: `draft`, `merged` or `closed` when the request is not plainly open, the number, the author (not in Mine), the source and target branches, the added and removed lines and the file count (the hint adds the commits);
- a tag line, only when there is something to show: at most two attention tags, then the ticket, the facts and the labels as grey text without a capsule. The attention tags win in this order: conflicts, a CircleCI job on hold, behind the target, the merge status (`needs rebase`, `ready to merge`, any other status of the host), `auto-merge`, `stale`. A tag that does not fit into the two goes to the grey facts. The facts are the source branch on this Mac on an open request (`active`, blue: the branch of the active checkout of the header; `main checkout`; `worktree`; `local`) and `watching`;
- on the right, the state column. It has a fixed width, so it stands on one vertical line in every row (`PullRequestStatusColumn`, `PullRequestStatusMapper`).

| Cell | Loaded | Loading (a grey plate with "…") | Failed to load (grey, the reason in the hint) |
|---|---|---|---|
| Checks or pipeline: a ring (a click opens it in the browser) | green with a check (passed), red with a cross (failed), blue with a pulse (running), blue with a clock (waiting to start), orange with a pause (a manual job or a CircleCI job on hold), grey with a cross (cancelled), a grey track with a dash (no checks on the last commit) | the request is open, the host sent no checks, and its merge status says that checks run or must pass, or it still computes the merge status (`checking`, `unchecked`, `preparing`) | the host sent a state that DevHub does not know |
| Review | an orange bubble (changes requested; it wins over approvals), a green seal (approved; "you" for your own approval), an indigo eye (it waits for your review, by `git.pullRequests.reviewQueue`), a grey eye (it needs approval; the hint names the requested reviewers), a grey seal (no review yet, a draft, or a finished request that nobody approved) | the host still computes the merge status of an open request that has no approval and no request for changes | — |
| Conversation | a speech bubble with the number of comments, then "N open" in orange when threads are open; "0" in light grey | — | — |
| Age | the time since the last update, or since the merge or the close: "now", "12m", "5h", "3d", "2w", "4mo", "1y". The hint has "updated … , opened …" | — | — |

The ring is full for a finished pipeline. When the details of the request are loaded, it shows the share of passed jobs (skipped jobs count as passed) and the hint says "3 of 4 jobs passed". Before that, a running pipeline is an empty blue ring with a pulse. Only a running pipeline pulses, and a loading plate never pulses, so a long list runs no animation per row. "No checks" and "0" are loaded values and look different from a loading plate.

Every value of the column comes from the list query of the host, which is read once per page: the check rollup and the merge state on GitHub (`statusCheckRollup`, `mergeStateStatus`, `reviewDecision`, `latestReviews`), the head pipeline and the merge status on GitLab (`headPipeline`, `detailedMergeStatus`, `approvedBy`, `reviewers`), the comment count (GitHub `totalCommentsCount`, GitLab `userNotesCount`) and the thread counts (GitHub `reviewThreads` with `isResolved`, GitLab `resolvableDiscussionsCount` and `resolvedDiscussionsCount`). So the conversation cell is never in the loading state, and DevHub makes no request per row. The share of passed jobs comes from the details, which are read only for an opened request.

Calm keeps the same column and makes the attention tags and facts grey, except conflicts and your review; it hides the ticket when the title has its key. Compact shows one line per request: the avatar, the state of a finished request, the title, the number, a red mark for conflicts, an auto-merge mark, the author and the same state column.

A click on a row opens the details as a page in place of the list (below). When the panel is 960 points wide or more, the list and the details show side by side instead. A handle between them changes the width of the list.

At the end of the list, "Load N more" reads the next page. N is `git.pullRequests.pageSize`, 30 by default, from 1 to 100, the same for every scope and both hosts. Make it smaller when the host answers 502 on a large list.

The filter field in the toolbar filters the loaded rows by title, number, author, branches and labels. The filter menu narrows the same rows by exact values.

### Details page

Under 960 points a click on a row opens the details as a page: a "‹ Merge Requests" row on top (`BackBar`, the host word) and the details pane at the full width under it. The page moves in from the right in 0.22 s; what loads inside it later appears without an animation. "‹", Esc and a second click on the same row close it. The list under the page stays as it was, with its scroll position and its rows. ⌘F on the page opens the "Find in diffs" bar of the details pane, the same bar as the magnifier. `DEVHUB_PULL_REQUEST=<n>` opens the page of request `n`.

### Details

The details have a header that stays in place, a row of anchor chips, and one scroll of sections (ADR 022 D4, phase 12 of the redesign).

1. The header: the title (20 pt, up to two lines), a line with the avatar and the author, the reference, the branches, the state of the request and the ticket, a grey line with the dates, the counts and the labels, and the action row. In the action row the main action is solid: Approve, or Merge when there is no Approve; the other actions are plain. The header is outside the scroll view.
2. The anchor chips: Overview, Conversation with the number of open threads, Checks or Pipeline (only when the request has checks), Files with the number of listed files. A click scrolls to that section; the chips do not follow the scroll. On the right: the progress mark of a refresh, Find (⌘F on the page, ⌥⌘F in the split pane, where ⌘F belongs to the list filter; the pane only), Refresh and Open in Window (the pane only).
3. Needs attention: one line built from the data that exists, in this order: failed jobs, "changes requested by …", open threads, a CircleCI tool that is not ready, files changed since your review. A click on an item scrolls to its section. One AI button stands at the end for the first reason: failed checks before open threads (`ciChecks`, `reviewThreads`). No reason, no line. When the details column is narrower than 660 points (`PullRequestDetailsLayout`), the line takes two rows: the title and the AI button on top, the items under them, so the column never gets wider than the panel.
4. Description: the text at most 680 pt wide, folded after 12 lines. "Explain" is in the header of the card, and its result shows under the description with "Hide".
5. Review: "Approved by", "Changes requested", "Waiting for" (a requested reviewer without an answer, then each requested GitHub team) and "Assigned to", one avatar and name per person with a mark; "you" stands for your own account. An open request without reviewers says "none requested". GitHub takes the latest review of each person and the review requests; GitLab takes the review state of each reviewer. The "Reviewers" and "Assignees" menus in the header of the card list the people of the project (every page) with a check mark on the current ones; a click adds or removes that person. On GitHub the Reviewers menu also lists the teams of the repository under a divider ("example/ios (team)"); a click requests or removes the team. The menus show on an open request that you wrote or that you can merge. Each change shows as an operation card and refreshes the list.
6. Conversation: a feed of the open threads (ADR 022 D9). A thread starts with its place `file:line` in a mono chip: a click shows the line in the diff, or opens the file when the line is not in the diff. On hover the header shows "open the file in the editor" and "open in the browser". The first comment and the replies are bubbles with the avatar and "author · time"; your own comments have the soft accent background. The paragraphs of one comment are 6 pt apart, threads 16 pt apart. Up to three replies show at once; more show behind "Show N replies". The footer has a narrow "Reply…" field that opens on a click (Send, Cancel), the AI button "Fix this" (`reviewThread`) and a labelled Resolve. A thread you resolve folds into one line "✓ Resolved · place · Show" and stays there until DevHub quits or the project changes. The header of the card has "Fix N threads" (`reviewThreads`) while the request is open and has open threads. At the bottom a comment box with your avatar: "Comment" (⌘Return) posts a comment on the request. "Request Changes" sends the text as a review that asks for changes; it shows only on GitHub, on an open request by someone else. The text stays in the box until the post works.
7. Checks (Pipeline on GitLab): the checks or pipeline tag (click opens it in the browser), the duration, Cancel while it runs, Auto re-run and the CI diagnostics menu are in the header of the card. When every job passed the card is folded to "N passed · duration"; a click on the title opens it. With a failure or a running job it is open. Under the header: the CircleCI notice, the failed job links of an old answer, and, with two or more stages or workflows, the stages as a step diagram in pipeline order (a click scrolls to the jobs of that stage). The groups follow with the failed ones first. A group header shows the state of the group; inside, failed jobs come first, then running, waiting and passed. A job row shows the status, the name, how long the job ran, an "allowed to fail" mark, a flaky mark and, when it failed, a folded "reason" that opens the failure message (GitLab) or the check title (GitHub). On hover, directly after the text: approve (CircleCI on hold), the log (the last 200 lines inside DevHub, timestamps, colours and tokens removed, with Copy Log), Retry for a failed or cancelled job, the artifacts (CircleCI), the browser, and on a failed job the AI icon "Investigate" (`ciJob`). Log and Retry need a GitHub Actions job or a GitLab job; an external status check has only the link. With CircleCI (see the CircleCI section), a check that points at a CircleCI workflow is replaced by the jobs of that workflow. The earlier CircleCI runs stay at the end of the card.
8. Files: only the header of the section is a card: the title with the number of files, then the controls (Show N hidden, the Threads menu, A− size A+, Unified or Side by Side, Expand All, Collapse All), the counts, the group chips, the line "N files changed since your review" and the hide suggestion. The files and their diffs follow at the full width, without a card around them. By default every file is listed. The eye-slash button of a file hides it in the requests of this project (saved, `gitlab.hiddenFiles.<project>`); a line under the header names the tests, Xcode project files and lock files of the request (`HiddenFilePolicy.suggestedPatterns`) and "Hide Them" hides them, only on that click. Files that match `git.pullRequests.hiddenFiles` in `project.json` are hidden too. Groups from `git.pullRequests.fileGroups` show as chips under the header, one per group with a match ("Tests 12"): a click hides or shows the files of that group for this request, a group with `hidden: true` starts hidden, and the hidden tag of such a file names its group. The hide suggestion skips files that belong to a group. "Show N hidden" in the header lists the hidden files with a "hidden" tag, "Hide N" hides them again, per request until DevHub quits; the eye button of a file you hid shows it again for good. The counts in the header follow the listed files. A click on a file shows its diff. Inside a changed pair of lines the words that differ get a stronger background (the removed and added lines of one block are paired in order; lines that share less than 40 % get no marks). A `.swift` file shows its code in the colours of Xcode (keywords, types, strings, numbers, comments, attributes, directives; `Theme.syntax*`, ADR 019): the old and the new side are scanned apart, each hunk starts fresh, the whole-file mode is exact, and the word, find and selection backgrounds stay on top; Settings → General turns it off. The segmented control in the header switches every diff between Unified and Side by Side (the file before the change on the left, after it on the right, row by row); the choice is saved. The split button of a modified or renamed file switches only that file and opens its diff; the choice of a file lasts until DevHub quits. Side by side needs 600 points of width: a narrower view keeps the unified diff, and the control and the file buttons say so in their hints. A− and A+ in the header (⌘− and ⌘=) change the text size of every diff in DevHub from 9 to 20 pt; a click on the size between them or ⌘0 goes back to 11 pt. The size is saved. Hover a diff line and click the bubble with a plus, or right-click the line and choose "Comment on This Line…": a box opens under the line, and "Comment" (⌘Return) starts a new review thread there. Esc closes the box. The text stays when the post fails. Threads can show under their line in the diff; a thread opened there shows its replies at once. "Expand All" opens the listed files that are not viewed. A thread in the diff uses the same bubbles in a smaller size; folded, it is one line with the avatar, the author, the first line of the text and the number of replies. A "Viewed" box folds the file and greys its name. The text-lines button of a modified or renamed file shows the whole file at the last commit of the request with the changes in place (DevHub reads the file from the host once per request) and opens its diff; a spinner stands in for the button while the file is read, and a second click shows only the changed parts again. The whole-file and split buttons have an accent background while they are on. The context menu of a file header has the same actions as its buttons, plus Copy Path. Diffs up to 1500 lines are laid out at once, so a scroll in a long diff does not jump; a longer diff is drawn lazily. Only the diffs within one screen of the visible part are drawn; a diff farther away keeps its height as an empty block until it comes near. Diff lines and the buttons of a file header react to the pointer only while it is over them. While the diffs scroll, the header of the file at the top of the view stays visible there (`DiffViewportPolicy.pinnedHeader` picks it from the header and diff frames that the rows report, `PinnedFileHeader` draws it over the scroll view with the same buttons); the next header pushes it up. The compass button opens the whole file in the browser at the last commit; "Open in Browser at This Line" in the menu of a diff line opens it at that line.
9. Find in diffs. The request window has a "Find in diffs" field above the details (⌘F focuses it); the details pane of the tab shows the same bar after a click on the magnifier in its header, ⌘F on the page or ⌥⌘F in the split pane. The text is found in the diffs of every listed file, open or folded, without case (`DiffFindPolicy`); a hunk header is skipped. The open diffs mark every match in yellow and the current one in orange; the bar says "3 of 12", "12 matches" or "No matches". Return or ⌘G goes to the next match, ⇧⌘G to the previous one: the file opens when it is folded and the view scrolls to the line, which gets the focus mark. Esc clears the field in the window and closes the bar in the pane; a closed bar forgets the text. The text is kept per request until DevHub quits.

"Open in Window" opens the request in its own window (1120 × 760 at first, at least 1000 × 560). The window stays open after the panel closes. Its left side is a file sidebar: "N of M viewed" with a bar, a filter field, the group chips, and one row per listed file with its letter, name, folder, counts, open threads, a "changed since review" mark and the viewed circle (a click on the circle marks the file). A click on a row opens the diff of that file and scrolls to it; the arrows at the top go to the previous and next file. The context menu of a row has Show Diff, Mark as Viewed, Open in Editor, Open in Browser, Copy Path and Copy File Name. The window shows the same header, anchor chips and sections as the pane. The window shows the hints of its buttons, and it takes the newest state of the request (title, checks, head commit for line comments) from the list when the list has it.

Refresh in the row of the anchor chips (⌘R in the window) reads the request again from the host: description, threads, checks and files. The shown data stays until the answer comes, so nothing jumps; viewed marks, open files, whole files and the layout of each file stay, and a whole file is read again at the new commit. A failed refresh keeps the shown data and writes the error to the activity log.

The sections before Files stand in a column of at most 760 pt in the middle of a wide window. While the details load, grey placeholder rows show; a failed read shows a notice line with Retry.

The diff of each file is prepared once per request in the background when the details load: line numbers, changed words and syntax colours (`DiffAnalysisPolicy`, ADR 021). The details show when it ends. The text of the comment box and of a line comment stays in its box while you type and goes to the store when it is sent or when the box closes, so a key press, the file filter or an opened section does not build the diffs again.

### Changed since your review

Settings → Pull Requests → "Remember what I reviewed" (on by default) lets DevHub compare a request with your last review. Everything stays on this Mac. On GitHub the details query also reads your last submitted review and the dates of the last 50 commits.

1. DevHub saves a fingerprint of the diff of each file when you approve, post a comment, ask for changes, or mark every file as viewed. It can do this only for a request whose details you opened, because the fingerprint comes from the diff you saw. The fingerprint counts only the added and removed lines, so a rebase that moves a file's changes without editing them does not count as a change.
2. When the request has new commits, a line above the files says "N files changed since your review <time>". Each such file has an orange "changed since review" tag. "Show Only These" lists only them; "Show All Files" brings the rest back. With no change the line is green: "No file changed since your review <time>".
3. "Viewed" marks are saved with the fingerprint of the file. They come back after a restart and drop off a file whose diff changed.
4. "Forget" on the line removes what DevHub saved for that request. Turning the setting off removes it for every project.
5. DevHub keeps the last 200 requests per project.
6. A review made in the browser on GitHub counts too. When your last review on GitHub is newer than what DevHub saved (or DevHub saved nothing) and no commit came after it, DevHub saves the files you see now with the date of that review, so the marks work from then on. When commits came after it, the line says "3 commits since your review on GitHub, 2 hr. ago" and the file tags stay off, because DevHub never saw the files at that review. GitLab: no change.

### Other places that use the same data

- The Git tab header shows the request of the branch of the active checkout (the request line).
- Local and remote branch rows show the open request of the branch.
- The tab bar shows a badge with the number of requests that wait for your review.
- When that number grows while the panel is closed, DevHub posts a macOS notification ("2 pull requests wait for your review") and a Recent row; a click on either opens the "To review" scope.
- A request that stays in your review queue longer than "Remind me of a review after" (Settings → Notifications, default 4 hours) gets one reminder: "#12 waits for your review for 5 h", a Recent row and, while the panel is closed, a macOS notification; a click opens the request. DevHub counts from the moment it first saw the request in the queue (`gitlab.reviewSince.<project>`). A request that leaves the queue forgets its time and starts again when it comes back.
- Changes of your own open requests between two reads go to the Recent list on Home and, while the panel is closed, to a macOS notification (one switch per kind in Settings → Notifications; a click opens the request): "#12 approved by alex" (new approvers, not you), "Changes requested on #12 by sam" (a new review that asks for changes), "Checks failed on #12" (the checks or pipeline turned to failed), "sam commented on #12" (new comments by someone else, with their authors; your own comments are silent; "2 new comments on #12" when the host gives no authors), "#12 merged" and "#12 closed without a merge". A request that left the open list gets one status read of its branch (the request line read) to learn its final state; a request that is still open (for example beyond the first page) is silent. A new request of yours and the first read after a start or a project switch report nothing. A refresh after your own action in DevHub updates the baseline without a report.

## Actions

An action below shows an operation card in the tray at the bottom of the tab: the steps with their state and time while it runs, and after a failure the failed step, the lines that explain it, Retry (when the action can run again), Copy Error and Full Output. See [Operations](output.md#operations).

### Request actions

The row shows the main actions on hover. The overflow menu and the context menu show the rest. An action is shown only when the request is open and the host allows it for you.

| Action | When it is shown | GitHub (`gh`) | GitLab (`glab`) |
|---|---|---|---|
| Approve | Someone else's request that you have not approved | `gh pr review <n> --approve --repo <repo>` | `glab api --hostname <host> -X POST projects/<project>/merge_requests/<n>/approve` |
| Revoke Approval | You approved it. GitHub: only with write access | `gh api graphql …` (dismisses your review with the message "Approval taken back") | `glab api … -X POST …/merge_requests/<n>/unapprove` |
| Merge… | Ready to merge and you may merge. Asks first, with "Squash" and "Delete source branch" boxes | `gh pr merge <n> --squash\|--merge [--delete-branch] --repo <repo>` | `glab api … -X PUT …/merge_requests/<n>/merge -f squash=<bool> -f should_remove_source_branch=<bool>` |
| Merge When Checks Pass… / Merge When Pipeline Passes… | Checks still run, auto-merge is allowed and not set. Asks first | `gh pr merge <n> … --auto --match-head-commit <sha> --repo <repo>` | `glab api graphql …` (auto-merge mutation with the head SHA) |
| Cancel Auto-Merge | Auto-merge is set | `gh pr merge <n> --disable-auto --repo <repo>` | `glab api … -X POST …/merge_requests/<n>/cancel_merge_when_pipeline_succeeds` |
| Mark as Ready | Draft | `gh pr ready <n> --repo <repo>` | `glab api graphql …` (draft mutation) |
| Mark as Draft | Not a draft | `gh pr ready <n> --undo --repo <repo>` | `glab api graphql …` (draft mutation) |
| Update Branch from `<target>` / Rebase onto `<target>` | Always for an open request. GitHub merges the target into the source on the server. GitLab rebases the source on the server | `gh api --hostname <host> -X PUT repos/<owner>/<name>/pulls/<n>/update-branch` | `glab api … -X PUT …/merge_requests/<n>/rebase` |
| Re-run Failed Checks / Retry Pipeline | The last checks failed | `gh run rerun <id> --failed --repo <repo>` | `glab api … -X POST projects/<project>/pipelines/<id>/retry` |
| Cancel Checks / Cancel Pipeline | The checks run | `gh run cancel <id> --repo <repo>` | `glab api graphql …` (pipeline cancel mutation) |

After each action DevHub logs the result in Recent and reads the list again.

### Branch and copy actions

| Action | What it does | Command |
|---|---|---|
| Build & Run… | Opens the simulator, profile and device ID picker, then builds the source branch | see the Simulators tab |
| Build & Run on Target Now (menu) | Builds the source branch on the target simulator | see the Simulators tab |
| Create Worktree | For a source branch without a worktree | see the Worktrees page |
| Open Worktree in Terminal | For a source branch with a worktree | `open -a <terminal> <path>` |
| Make Active (menu) | Makes the checkout of the source branch (a worktree, or the main checkout while a worktree is active) the active checkout of the header | — |
| Switch to Branch (menu) | Only when the branch exists locally and the main checkout is clean | `git switch <branch>` |
| Watch, Stop Watching (menu) | Watches a request by someone else: DevHub reads the list every minute and reports an approval, a request for changes, failed checks, a new comment and the merge or close as a "Watched" event and a notification. The row shows a "watching" tag. The watch ends when the request is merged or closed | — |
| Unsubscribe on GitHub, Subscribe on GitHub (menu) | Only for an open request by someone else whose state the host sent. Changes your subscription on the host, so the host stops or starts its notifications on the web, by e-mail, on the phone and in the Inbox. GitHub still notifies you when you are mentioned or take part. GitHub: `gh api graphql` `updateSubscription` (needs the `notifications` scope: `gh auth refresh --hostname github.com --scopes notifications`). GitLab: `glab api -X POST projects/<project>/merge_requests/<n>/unsubscribe` or `subscribe` | see the left column |
| Open in browser | Opens the request page | — |
| Open in Window (context menu) | Opens the request in its own window | — |
| Copy Link, Copy Link with Title, Copy Branch Name (menu) | "Link with Title" copies the number, the title and the link | — |
| Config actions (menu) | Actions with the `pullRequests.row` placement. They get `DEVHUB_PR_NUMBER`, `DEVHUB_PR_URL` and `DEVHUB_BRANCH` (the source branch) | see [Placements](../extensions.md#33-placements) |

### Fix with AI

The AI launch button of ADR 025 stands in four places of the details. A click starts the default tool in the worktree of the source branch (DevHub creates the worktree when there is none); the arrow, ⌥-click or "Check First…" opens the launch card, and a right-click shows the menu of the button.

| Touchpoint | Where | What DevHub sends |
|---|---|---|
| `reviewThreads` | "Fix N threads" in the header of the Conversation card, and the Needs attention line when no check failed; three items in the row menu of the list and in "More" of the action row: "Fix 2 Threads with Claude Code" (the default tool first), the other tool, and "Check First…", which opens the launch card next to the row. While the threads of the request are not read yet, the tool items read them first and then start the tool, and "Check First…" reads them and then shows the card | every open thread with its place, text and replies, and the request address |
| `reviewThread` | "Fix this" in the footer of one thread; an icon in a thread inside a diff. Not on a resolved thread | that thread, its `file:line`, the diff lines around the line (up to five before and two after, inside its hunk) and the address of the comment |
| `ciJob` | an icon in the hover actions of a failed job, after log, Retry, artifacts and the browser. Not on a job that passed, runs, may fail, or is busy | the job, its stage or workflow, the failed step and its exit code, the failed tests with their messages and flaky marks, the job address, the log when it was read, the artifact links when they were read |
| `ciChecks` | the Needs attention line when checks failed | the same for the failed jobs, at most five, one log file per job that was read; the failed job links of an old answer when there is no job list |

The buttons show only on an open request. The data of each button is a part of the details model, built from data in memory when the details change; a key press in a text field builds nothing. Every read, prompt and file write of a launch runs off the main actor in the launch code (ADR 025 D10).

### Write with AI and Explain

DevHub runs Claude Code or Copilot CLI once, without a terminal, and puts the answer into DevHub. Each button uses the tool from Settings → AI usage ("Write with AI and Explain use"); the arrow next to it picks the other tool for one run. Each run is an operation card with "<tool> is writing…" and Stop. A failure keeps the card red with the reason from the tool, for example a missing install or a policy of the account.

| Button | Where | What the tool gets | What DevHub does with the answer |
|---|---|---|---|
| Write with AI | New request form | The diff of `<remote>/<target>...<branch>`, the commit subjects of the branch, the current title, the description (used as the template), the branch names, the host word ("pull request" or "merge request") | The first line becomes the title, the rest the description |
| Explain | Details, under the review block | The title, the description and the diff of every changed file of the request. After a review with changed files, the names of those files | Shows the answer under the button with the sections "What it changes", "Risky places", "Changed since my review" (only after a review) and "What to check". "Explain Again" runs it again, "Hide" removes it |
| Write with AI | Commit box of the Git tab | See the [Git page](git.md#changes) | The commit message |

How it runs:

1. DevHub writes the prompt to a file in the temporary folder of the app (`DevHub/AI/prompt-<id>.md`) and removes it after the run.
2. It runs the command of the tool from `ai.textCommands` with `/bin/sh -c` in the main checkout. The PATH gets `~/.local/bin`, `~/.claude/local`, `~/.npm-global/bin`, `/opt/homebrew/bin` and `/usr/local/bin` first.
3. The defaults are `claude -p "$(cat {prompt})" --output-format text --setting-sources project,local --no-session-persistence` and `copilot -p "$(cat {prompt})" -s --no-ask-user --no-color --stream off`. `{prompt}` becomes the quoted path of the prompt file. The `claude` default loads the `CLAUDE.md`, `AGENTS.md`, skills, rules, hooks and approved `.mcp.json` servers of the project, and leaves out your global hooks, plugins, MCP servers, claude.ai connectors and global skills; it saves no session, so the run does not show in the AI tab (ADR 027). "Full context" of the place (commit box, new request, Explain) in Settings → AI usage runs the command without the two flags. A command from `ai.textCommands` is run as written.
4. DevHub removes code fences and terminal colour codes from the answer. Exit code 127 means "not installed". Another failure shows the last 6 lines of the output. When `claude` refuses a flag ("unknown option"), the failure adds a hint to update Claude Code or to turn on "Full context" for the place. DevHub removes the variables of a Claude Code session that started DevHub (`CLAUDECODE`, `CLAUDE_PID`, `CLAUDE_CODE_*` except login and telemetry) from every child process.
5. Explain splits a diff longer than 60,000 characters into parts of whole files (at most 5 parts) and asks the tool once per part, one after another; the card says "Reading part 2 of 3…", and the answer shows each part under "Part N of M". Files after the fifth part are named under "Not explained". A single file longer than the limit is cut, with a note to the tool about the rest; a commit message or a new request is cut the same way. A file whose diff the host did not send is described by its counts only.

The command lands in the Output panel like every other command. The prompt holds the diff, so it goes to the AI service of the chosen tool.

### Details actions

| Action | GitHub | GitLab |
|---|---|---|
| Read details | `gh api graphql --hostname <host> -f query=… -f owner=… -f name=… -F number=<n>` | `glab api graphql --hostname <host> -f query=… -f path=<path> -f iid=<n>` |
| Read files | `gh api --hostname <host> -X GET repos/<owner>/<name>/pulls/<n>/files?per_page=100` | `glab api --hostname <host> projects/<project>/merge_requests/<n>/diffs?per_page=100` |
| Reply in a thread | `gh api graphql …` (reply mutation) | `glab api … -X POST …/merge_requests/<n>/discussions/<id>/notes -f body=<text>` |
| Comment on the request | `gh pr comment <n> --body <text> --repo <repo>` | `glab api … -X POST …/merge_requests/<n>/notes -f body=<text>` |
| Job log | `gh api --hostname <host> --allow-escape-sequences repos/<owner>/<name>/actions/jobs/<id>/logs` | `glab api --hostname <host> projects/<project>/jobs/<id>/trace` |
| Read a file at the last commit (whole file) | `gh api --hostname <host> -H "Accept: application/vnd.github.raw+json" repos/<owner>/<name>/contents/<path>?ref=<head sha>` | `glab api --hostname <host> projects/<project>/repository/files/<path>/raw?ref=<head sha>` |
| Retry one job | `gh api … -X POST repos/<owner>/<name>/actions/jobs/<id>/rerun` | `glab api … -X POST projects/<project>/jobs/<id>/retry` |
| New thread on a diff line | `gh api --hostname <host> -X POST repos/<owner>/<name>/pulls/<n>/comments -f body=… -f commit_id=<head sha> -f path=… -F line=<n> -f side=RIGHT\|LEFT` | `glab api … projects/<project>/merge_requests/<n>` (reads `diff_refs`), then `-X POST …/merge_requests/<n>/discussions` with `position[…]` fields: the three SHAs, both paths, `new_line` and, for a removed or unchanged line, `old_line` |
| Request Changes | `gh pr review <n> --request-changes --body <text> --repo <repo>` | not shown: GitLab has no such review |
| People of the project (once per project, when details open) | `gh api --hostname <host> -X GET repos/<owner>/<name>/assignees?per_page=100` | `glab api --hostname <host> projects/<project>/members/all?per_page=100` (active members) |
| Add or remove a reviewer | `gh pr edit <n> --add-reviewer <login> --remove-reviewer <login> --repo <repo>` | `glab mr update <n> --reviewer=+<login> --reviewer=!<login> --repo <project web address>` |
| Add or remove an assignee | `gh pr edit <n> --add-assignee <login> --remove-assignee <login> --repo <repo>` | `glab mr update <n> --assignee=+<login> --assignee=!<login> --repo <project web address>` |
| Resolve a thread | `gh api graphql …` (resolve mutation) | `glab api graphql …` (resolve mutation) |
| Open a file | Opens the file in the editor from Settings, from the worktree of the source branch or the main checkout. A double-click on a diff line opens that line | `xed --line <n> <file>` and others (see the Git page) |
| Open a file in the browser | Opens the file at the last commit of the request (`<repository>/blob/<sha>/<path>` on GitHub, `<repository>/-/blob/<sha>/<path>` on GitLab), with `#L<n>` from the menu of a diff line | — |
| Inbox (Notifications screen) | `gh api --hostname <host> -X GET notifications?per_page=50`, then `gh api -X GET <latest_comment_url>` for up to 10 mention or comment threads | `glab api --hostname <host> todos?state=pending&per_page=50` |
| Mark an Inbox item as done | `gh api --hostname <host> -X PATCH notifications/threads/<id>` | `glab api --hostname <host> -X POST todos/<id>/mark_as_done` |
| Expand All, Collapse All, Viewed, threads in the diff, find in diffs | Local view state; Viewed is saved on this Mac (see "Changed since your review") | — |

### New request form

The form opens from the Git header, a local branch row, or "New…" in the toolbar. DevHub fills the fields with these values:

| Field | Start value |
|---|---|
| Into (target) | The first of `git.pullRequests.targets` that exists on the remote. Without the field: `dev`, the base branch, `develop`, `main`, `master`. The other remote branches follow, sorted |
| Title | When the branch name has a ticket key: `<key>: <subject of the last commit>`. Without a key: the subject of the last commit |
| Description | The template file when it exists and is not empty. Otherwise `Ticket: <key>` and one line per commit subject, oldest first (`git log --format=%s -n 50 <remote>/<target>..<branch>`) |
| Draft | `git.pullRequests.defaults.draft` |
| Delete source branch after merge, Squash | `git.pullRequests.defaults.*`. GitLab only: GitHub does not take these options when a request is created, so the form hides them |
| Labels | The labels of the project: `gh label list --json name --limit 200 --repo <repo>` or a `glab api graphql` labels query |

Create runs these steps:

1. When the branch has no upstream, or has commits to push, DevHub pushes first: `git push -u <remote> <branch>` or `git push`.
2. GitHub: `gh api --hostname <host> -X POST repos/<owner>/<name>/pulls -f head=<branch> -f base=<target> -f title=… -f body=… -F draft=<bool>`, then `-X POST repos/<owner>/<name>/issues/<n>/labels -f labels[]=…` for the labels.
3. GitLab: `glab api --hostname <host> -X POST projects/<project>/merge_requests -f source_branch=… -f target_branch=… -f title=… -f description=… -f remove_source_branch=<bool> -f squash=<bool> [-f labels=a,b]`. A draft gets the title prefix `Draft: `.
4. DevHub shows the new request in the Pull Requests tab.

The Create button says "Push & Create" when step 1 is needed.

"Write with AI" in the form header fills the title and the description from the diff of the branch (see "Write with AI and Explain"). Its operation card shows in the tray at the bottom of the tab.

"Open in GitHub Instead" (or "Open in GitLab Instead") closes the form and opens the web page that creates the request.

### Reads

| Read | GitHub | GitLab |
|---|---|---|
| The list | `gh api graphql` with a search such as `repo:<path> is:pr author:@me is:open sort:updated-desc`, `git.pullRequests.pageSize` per page (30 by default) | `glab api graphql` over `authoredMergeRequests`, `assignedMergeRequests` or `project.mergeRequests`, `git.pullRequests.pageSize` per page |
| Open requests for branch tags and the review badge | The first page of "All · Open" | The first page of "All · Open" |
| The request line in the Git tab | `gh api graphql` over the pull requests of the branch and the checks of `refs/heads/<branch>` | `glab api … projects/<project>/merge_requests?source_branch=<branch>&state=all&order_by=updated_at&per_page=5` and `…/pipelines?ref=<branch>&per_page=1&order_by=id` |

Refresh rules:

- The list reads again when the tab opens and the last read is older than 60 seconds, and when the scope or state changes. A page that was read before shows at once from memory.
- The open requests read again every 5 minutes (every 2 minutes while the panel is closed, so that the reports of your own requests arrive sooner), and after every request action.
- The request line in the Git tab reads again after 90 seconds per branch.

When the tool is not logged in, the list shows the command `gh auth login --hostname <host>` (or `glab auth login --hostname <host>`) with a Copy Command button.

## CircleCI

Source: `Packages/DevHubKit/Sources/DevHubData/CircleCI/`, `DevHubDomain/Policies/CIPolicy.swift`, `CIWorkflowLink.swift`, `CircleCIStatusMapper.swift`, `FlakyTestPolicy.swift`, `DevHubPresentation/Features/PullRequests/PullRequestDetailStore.swift`, `PipelineJobRowMapper.swift`. Design: [ADR 006](../adr/006-circleci-integration.md).

A GitHub project can run its checks on CircleCI. GitHub then shows one check per workflow (the GitHub App, `<workflow> - <id>`) or one status per job (the OAuth integration, `ci/circleci: <job>`), each with a link that carries the workflow UUID (`…/workflows/<uuid>` or `…/workflow/<uuid>/job/<uuid>`). The GitHub checks stay the source of truth for the state. The `circleci` tool adds the jobs, the logs, the actions and the test results.

### When it is on

1. `ci.kind` in `project.json`: `"circleci"` turns it on, `"none"` turns it off.
2. Without `ci.kind`: on when `.circleci/config.yml` exists in the main checkout.
3. The `circleci` tool must be installed (`brew install circleci`, version 1.0 or newer) and logged in (`circleci auth login`). When it is not, the details show one line with the command and a "Run in Terminal" button, and the CircleCI checks stay links.

### What it shows

1. When the details load, DevHub checks the tool once per project (`circleci version --json`, `circleci setting list --json`), then reads every workflow that a check points at (`circleci workflow get <uuid> --json`) and its job details (`circleci api api/v2/workflow/<uuid>` and `…/job`: the pipeline number, the job numbers and the times). The check rows that point at the workflow are replaced by one group per workflow, named after it and marked "CircleCI": the jobs with their state, failed first; a job that waits for approval says "waiting for approval". Each job shows how long it ran (a running job counts up) and the globe opens its page in CircleCI. A running or waiting workflow is read again every 30 seconds while the details are open; when it ends, the rows change, the failed tests load, Recent says "CircleCI: <workflow> passed" or "failed", and the request is read again. A 429 doubles the next wait once.
2. A failed job has a folded "N failed tests" next to its state (`circleci testresult list <job> --json`, at most 5 jobs per workflow). A click opens the list: the test name (click to copy) and, behind its own chevron, its message. DevHub keeps what is open until the project changes. When at least one test failed, DevHub reads the flaky tests of the project once (`circleci api api/v2/insights/<slug>/flaky-tests`). A failed test that is in that list gets a "flaky · flaked N times" tag, and the job row gets a "flaky" tag, or "N of M flaky" when only some of the failed tests are flaky. The slug comes from `ci.project`, else from the project of the workflow (`project_slug` of `circleci api api/v2/workflow/<uuid>` or of its jobs), else from the CircleCI link of the check (`gh/<owner>/<repo>` or `circleci/<org id>/<project id>`), else from a GitHub remote (`gh/<owner>/<repo>`); without a slug there is no flaky list. DevHub reads both forms of the Insights answer (`flaky-tests` and `flaky_tests`); an answer without the list is an error in Recent. A flaky entry counts only for a failed test of the same job and the same workflow.
3. A failed job says which step failed next to its state: "Run tests failed (exit 65)" (`circleci job get <job> --json`, at most 5 jobs per workflow). The chevron opens the step list (state, name, duration, exit code), then the failed tests. The log button shows the failed steps first with their last 200 lines each, then the other steps with their last 20 lines (`circleci job output list <job> --json`), each step under a `== <step name> (exit <code>)` header.
3a. A finished job that is not an approval has a paperclip. The first click reads the artifacts (`circleci job artifact <job> --json`) and lists them under the job with "Open in Browser"; "Download All" runs `circleci job artifact <job> -o "~/Downloads/DevHub Artifacts/<job name> <job number>"` and then offers "Show in Finder".
4. The group header has "Re-run Failed" and "Re-run All" when the workflow is finished, and "Cancel" (inline confirmation) while it runs or waits. The retry button of a failed job runs the failed jobs of its workflow again. A job that waits for approval has an Approve button with an inline confirmation. After an action DevHub reads the request again; a re-run makes a new workflow, which shows when GitHub reports it.
5. While the workflow is read, the GitHub rows say "Reading the CircleCI workflow…"; when the read fails, they say "CircleCI: <error>" and the failure is in Recent.
6. The stethoscope menu next to "Auto re-run" has "Copy CI Diagnostics" and "Save CI Diagnostics…" (see CI diagnostics below).

### Approvals outside the details

DevHub watches your open requests whose checks still run or wait, every minute while DevHub runs and again after a change of the requests or of their checks: it reads the details and the CircleCI workflows (`circleci workflow get`) and finds the approval jobs on hold. Such a request gets an "on hold · <job>" tag in the list, the Today card gets a line "<job> of #12 waits for your approval" that opens the request, and a notification of the kind "Jobs of my pull requests waiting for approval" comes once per job (remembered per project under `gitlab.ciNotified.<project>` until the request leaves the open list). The Approve button is in the details.

### Previous runs

DevHub keeps every finished CircleCI workflow it reads for a request: the workflow, the state of its jobs and the failed tests with their messages. A re-run makes a new workflow, so the failed run moves under "Previous CircleCI runs N" below the jobs, folded by default. A row shows the workflow name, its state, when DevHub first read it and the number of failed jobs and tests. A click on the chevron lists the failed jobs and their tests; the message of a test opens behind its own chevron. "Forget" removes the saved runs of the request.

The runs are saved per project and request (`gitlab.ciHistory.<project>.<number>`), at most 20 per request, at most 50 tests per job and 4000 characters per message. DevHub saves a run only when it reads it: when the details are open, or when the auto re-run below runs it again.

DevHub also finds flaky tests itself. When it saves a new run of the same commit (the same CircleCI pipeline and the same workflow name) and a job that failed in the earlier run has finished again, DevHub asks CircleCI for the tests that failed before (`circleci testresult list <job> --json --all --filter name=<test>`). A test flaked once only when the new run reports it as passed and not as failed. A job that passed without a result for the test, and a skipped test, prove nothing. The counts are saved per project (`gitlab.verifiedFlakyTests.<project>`: per test, job and workflow the class, the name, the count and the last date, at most 500 tests; the counts that an older DevHub saved under `gitlab.flakyTests.<project>` are not read) and join the flaky list of CircleCI Insights: a failed test row says "flaky · flaked 2 times (DevHub)" when the DevHub count is the higher one. The flaky tag of a job and "Only flaky failures" of the auto re-run use the joined list too. "Forget" of a request leaves the counts; Settings → Pull Requests → "Forget Flaky Tests" removes them.

### Auto re-run

"Auto re-run" on the line of the checks title runs the failed jobs of a CircleCI workflow again each time the workflow fails. The menu sets the most re-runs: 3, 5, 10 or 20, and has the check item "Only flaky failures". The button then shows "Auto re-run 2 of 10"; a click stops it.

With "Only flaky failures" (on by default, saved per project as `gitlab.autoRerunOnlyFlaky.<project>` and copied into the plan when it starts) a failed workflow runs again only when every failed job has failed tests and every failed test is confirmed as flaky for that job and workflow: by the flaky list of CircleCI Insights (read once per project, again after 10 minutes) or by the counts of DevHub. A test that is in neither list is unconfirmed, not known to be stable. Otherwise the plan stops with the reason in Recent and in the notification: "No re-run: unit-tests failed on a test not confirmed as flaky" or "No re-run: build failed without test results"; the failed run stays under "Previous CircleCI runs". With `ci.diagnosticRetry: true` in the project config a plan may run the workflow again one time on unconfirmed tests ("One diagnostic re-run to check unconfirmed tests" in Recent). That re-run counts as one re-run of the plan, the plan remembers it, and the next failure on unconfirmed tests stops the plan. When Insights gives no flaky list for a project, set `ci.diagnosticRetry` or turn the mode off. Off: a re-run after every failure.

1. DevHub checks the request at once and then every minute while DevHub runs (the checks of the request, then `circleci workflow get <uuid> --json` for each CircleCI workflow), also when the panel is closed. The plans are saved per project (`gitlab.autoRerun.<project>`), so they go on after DevHub starts again.
2. A failed workflow is saved under "Previous CircleCI runs", then runs again with `circleci workflow rerun <uuid> --from-failed`. Each re-run of a workflow counts as one try. Recent and a notification say "Re-run 2 of 10: <workflow> of #N".
3. The workflow that ran again waits up to 10 minutes for its new workflow to show in GitHub. After that DevHub stops waiting for it.
4. The plan ends when every workflow passes ("Checks of #N passed"), when a workflow is cancelled ("Auto re-run of #N stopped") or when a workflow fails after the last try ("Auto re-run of #N gave up"). Each end is a line in Recent and a notification of the "Checks of my requests" kind.
5. A running workflow or one that waits for approval keeps the plan waiting. A read error goes to Recent once until it changes.
6. When a workflow ran again (by DevHub, by the "Re-run Failed" button or on CircleCI), the request shows both runs under the same name. DevHub reads only the newest run of each workflow name (by `created_at`; without a date, a finished run gives way to one that still runs). The older failed run does not stop the plan and does not run again.
7. The last end of the plan, or a read error while the plan is on, shows as a short line next to the button: "Stopped: unit-tests failed on 3 tests not confirmed as flaky" in orange, "Checks passed" in green. The hint has the full text. The line goes away when a new plan starts. A stop by "Only flaky failures" also says how to turn the mode off.

### Commands

Every command runs in the main checkout, so the tool resolves the project from `.circleci/info.yml` or the remote `origin`. With `ci.project` or a slug from the check link, `run list` and `run approve` also get `--project <slug>`. The other commands (`workflow`, `job`, `testresult`) take an ID and have no such flag.

| Action | Command |
|---|---|
| Tool state | `circleci version --json`, `circleci setting list --json` |
| Workflow and jobs | `circleci workflow get <uuid> --json` |
| Failed tests of a job | `circleci testresult list <job> --json` |
| Results of named tests in a later run | `circleci testresult list <job> --json --all --filter name=<test>` |
| Flaky tests of the project | `circleci api api/v2/insights/<slug>/flaky-tests` |
| Job log | `circleci job output list <job> --json` |
| Re-run | `circleci workflow rerun <uuid> [--from-failed] --json` |
| Cancel | `circleci workflow cancel <uuid> --force` |
| Approve | `circleci run approve <run> --job <job name> --force --json` |

| Job details | `circleci api api/v2/workflow/<uuid>`, `circleci api api/v2/workflow/<uuid>/job` |
| Steps of a failed job | `circleci job get <job> --json` |
| Artifacts | `circleci job artifact <job> --json`; download: `circleci job artifact <job> -o <folder>` |
| Runs of a branch (Git tab) | `circleci run list --branch <branch> --limit 1 --json`, `circleci workflow list <run> --json` |

The reads are `.read` in the Output panel; re-run, cancel, approve and the artifact download are actions. Every command runs with `CIRCLE_NO_INTERACTIVE=1`, `CIRCLE_NO_UPDATE_CHECK=1`, `CIRCLE_SPINNER_DISABLED=1` and `NO_COLOR=1`. The fixtures of the parsers follow the CLI reference and the source of the CLI (October 2026) and still have to be checked on a live project (ADR 006, ADR 015); the owner provides a test CircleCI account later.

### CI diagnostics

For a bug report about CircleCI: "Copy CI Diagnostics" and "Save CI Diagnostics…" in the stethoscope menu of the checks header, or "CI Diagnostics…" in Settings → Doctor. The text has the DevHub version, the provider, the slug, the `ci` config, the branch and the base, the state of the `circleci` tool, the workflows of the request as DevHub parsed them, the latest runs of the branch and the base branch (from Settings), the recent CI failures of Recent and the last 40 `circleci` commands of the Output panel with cwd, exit code, duration and output (a long output keeps its first 40 and last 40 lines). Before the text leaves DevHub, the organisation and the repository of the remote become `<org>` and `<repo>`, the host `<host>`, the branches of the open requests, the current branch and the base `<branch-N>`, the logins `<user-N>`, the home folder `~`, and every word of `~/.devhub/anonymity-denylist.txt` `<redacted>` (one word per line, `re:` for a regular expression, `#` for a comment; the same file as `Scripts/check-anonymous.sh`). Test names, messages and step names stay as they are: read the file before you share it.

## Config

| Field | Effect | Reference |
|---|---|---|
| `git.remote` | The remote that gives the host and the project path | [`project.json`](../extensions.md#2-projectjson) |
| `git.host.kind` | `github` or `gitlab`. Set it for GitHub Enterprise on a custom host | [`project.json`](../extensions.md#2-projectjson) |
| `git.host.name` | The value of `--hostname` | [`project.json`](../extensions.md#2-projectjson) |
| `git.pullRequests.targets` | The order of the target picker | [`project.json`](../extensions.md#2-projectjson) |
| `git.pullRequests.template` | The template of a new description | [`project.json`](../extensions.md#2-projectjson) |
| `git.pullRequests.staleDays` | Days without an update before the `stale` tag (default 14) | [`project.json`](../extensions.md#2-projectjson) |
| `git.pullRequests.pageSize` | Requests per page of the list and the N of "Load N more" (default 30, from 1 to 100) | [`project.json`](../extensions.md#2-projectjson) |
| `git.pullRequests.hiddenFiles` | Patterns of the files that the details hide until "Show N hidden" (default: none) | [`project.json`](../extensions.md#2-projectjson) |
| `git.pullRequests.defaults.draft`, `.deleteSourceBranch`, `.squash` | The boxes of the new request form. The last two apply only on GitLab | [`project.json`](../extensions.md#2-projectjson) |
| `git.commitPrefix.pattern`, `git.ticketURL` | The ticket chip and the ticket key in a new title | [`project.json`](../extensions.md#2-projectjson) |
| `ai.commands` | The command of each AI tool for "Fix Threads with AI" | [`project.json`](../extensions.md#2-projectjson) |
| `ai.textCommands` | The command of each AI tool for "Write with AI" and "Explain" | [`project.json`](../extensions.md#2-projectjson) |
| `ci.kind`, `ci.project` | CircleCI on or off, and the project slug for `--project` of `run list` and `run approve` and for the flaky test list | [`project.json`](../extensions.md#2-projectjson) |
| Actions with `pullRequests.row` | Items in the row menus | [Placements](../extensions.md#33-placements) |
| `when.host` | Shows an action only for GitHub or only for GitLab | [Actions](../extensions.md#3-actions) |
| `refresh: ["pullRequests"]` | Reads the list, the open requests and the request line again after an action | [Actions](../extensions.md#3-actions) |

## Saved preferences

| Key | What it keeps | Default |
|---|---|---|
| `gitlab.scope` | The scope | Mine |
| `gitlab.filter` | Target branch, labels, author, assignee, reviewer, conflicts, ready to merge | no filter |
| `gitlab.listStyle` | Detailed, Calm or Compact | Detailed |
| `gitlab.listFraction` | The width of the list in the side-by-side layout | 0.42 |
| `gitlab.seenAt.<scope>` | The time of your last visit to each scope (the blue "new" dot) | — |
| `gitlab.watched.<project>` | The requests you watch | none |
| `gitlab.unsubscribed.<project>` | The requests DevHub unsubscribed you from, for "Subscribe Again" | none |
| `gitlab.autoRerun.<project>` | The CircleCI auto re-run plans: request, most re-runs, re-runs done, workflows already run again, the mode | none |
| `gitlab.autoRerunOnlyFlaky.<project>` | The mode of new auto re-run plans: "Only flaky failures" on or off | on |
| `gitlab.ciNotified.<project>` | The CircleCI approval jobs on hold that DevHub already reported | none |
| `gitlab.ciHistory.<project>.<number>` | The earlier CircleCI workflows of a request with their failed tests | none |
| `gitlab.hiddenFiles.<project>` | The file paths you hid in the details (eye-slash button or "Hide Them") | none |
| `gitlab.reviews.<project>` | Your last review of each request: the time and a fingerprint of the diff of each file, and the Viewed marks with their fingerprints (200 requests at most) | none |
| `app.settings` | `ticketURLTemplate`, `editor`, `terminal` | — |

The keys start with `gitlab.` for both hosts. Open files and open threads live in memory until DevHub quits. The "Viewed" marks are saved in `gitlab.reviews.<project>` while "Remember what I reviewed" is on, else they live in memory too.

## Limits

- The details read at most 100 files and 100 threads.
- The open requests come from one page (100 on GitLab, 50 on GitHub). When the project has more, branch tags and the review badge can miss some. DevHub logs this once in Recent.
- "To review" on GitHub reads only requests where your review was requested (`review-requested:@me`), then keeps the ones you have not approved. On GitLab it reads all open requests and keeps the ones by other people that are not drafts and not approved by you.
- Search and filters work only on the loaded rows.
- With every file of a large request open, a key press in the comment box still takes about 25–35 ms of the main thread (54 files of 300 lines, optimized build). The rest is the SwiftUI layout of the open diffs (ADR 021).
- Auto-merge on GitHub was not seen working: the test repository has no branch protection, so the action stays hidden (`docs/STATUS.md`).
- The GitLab flows were not clicked through after the M4 rename. A later fix changed the `glab` calls: GraphQL variables `true` and `false` now go with `-F`. This path was not clicked through either (`docs/STATUS.md`).
