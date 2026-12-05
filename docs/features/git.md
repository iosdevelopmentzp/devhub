# Git

The Git tab (⌘2) shows the active checkout of the project (the context chip in the header, ADR 023): its branch, the local and remote branches, the history, the reflog, the uncommitted changes and the stash. Every action runs `git` through `ShellRunner`, so each command appears in the Output panel.

Code: `Packages/DevHubKit/Sources/DevHubPresentation/Features/Git/`, `DevHubDomain/Models/GitCommand.swift`, `DevHubDomain/UseCases/`, `DevHubData/Git/`.

In the commands below, `<remote>` is `git.remote` (default `origin`), `<base>` is the base branch ref (for example `origin/main`) and `<baseName>` is its local name (for example `main`).

## What it shows

### Header

1. **Checkout.** The tab has no checkout badge of its own. The context chip in the header shows the active checkout (a grey house for the main checkout, an orange stack for a worktree), and its menu changes it. The actions of the tab run in that checkout. A change of the active checkout reads the repository again.
2. **Row 1.** The last fetch time ("fetched 5 min ago"), or the title of the running command, and a refresh button that reads the repository again.
3. **Row 2.** The branch name (15 pt, click to copy) and the short hash (monospaced, click to copy).
4. **Row 3: the branch path** (`BranchPathView`, style full, at most 880 pt wide): Changes → Push → request → checks → Review → Merge. The numbers come from the branch status (see Reads), so they are the same as on Home and in the header chip. A click on a step opens one details line under the chain; a second click or × closes it. What the line offers is a rule (`GitStepDetailMapper`):
   - Changes: "N changed files" with Show Changes (opens the Changes section) and Stash… (only with changes and no operation in progress).
   - Push: the distance to the upstream ("1 commit to push to origin/…", "Not pushed yet…") with Push (disabled when nothing is to push) and Pull (disabled when nothing is to pull or there is no upstream).
   - The request, Review and Merge steps: the request line. It shows the pull request (GitHub) or merge request (GitLab) of the branch: `#12 open` or `!12 open`, draft, merged or closed, conflicts, merge status, approvals, open threads and the checks or pipeline of the branch, with buttons to open the request, copy the link with the title and ask the host again. When `gh` or `glab` is not logged in, it shows the login command and a Terminal button.
   - The checks step: the CircleCI line when the project uses CircleCI (`ci.kind` or `.circleci/config.yml`), else the request line, which has the pipeline. The CircleCI line shows the latest CircleCI run of the current branch (`circleci run list --branch <branch> --limit 1 --json`, then `circleci workflow list <run> --json`): one tag per workflow with its state, a re-run button on a failed or cancelled workflow (`circleci workflow rerun --from-failed`), a stop button on a running one (`circleci workflow cancel`), the commit subject and the age of the run, a globe that opens the pipelines of the branch in CircleCI, and a refresh button.
   - Without a GitHub or GitLab remote, or on a detached HEAD, the request steps explain that in the line.

   The request and the CircleCI run are read when the tab shows the header, whether a line is open or not. The CircleCI run is read again after 90 seconds, after a CI action here or in a request, and on a branch change. The same store reads the base branch every 5 minutes: when its latest run turns failed, Recent gets "CI of dev failed: <workflows>", a notification of the kind "CI of the base branch" opens this tab, and the Today card shows the line while the run stays failed. A tool that is not installed or not logged in shows the error in the line and stops the base watch until the project changes.
5. **Row 4: one grey facts line.** The ticket (when the branch name matches the ticket pattern; a click opens it or copies the key), the upstream branch (click to copy), the distance to the base branch ("12 behind · 4 ahead of origin/dev", "even with origin/dev") and "N stashed" (a click shows the Stash section). "Changed", "to push", "to pull" and "not pushed" are steps of the path, not facts.
6. **Operation banner.** Shown during a rebase, merge or cherry-pick: "Rebase in progress…" with Terminal, Continue (rebase only) and Abort. When the operation stopped on files with conflicts, the banner also has the AI launch button "Resolve conflicts" (ADR 025, touchpoint `conflicts`): it sends the operation, the branch, the base branch and the list of files with conflicts. No button when no file has conflicts. The header reads the changes of the checkout while an operation is in progress, to know the files.
7. **Action row** (see Actions), then the results of `git.pills` config actions.

### Sections

The sections are underline tabs with counts (`GitSectionBar`): Local, Remote, History, Reflog, Changes, Hidden, and Stash when the stash is not empty. A row that does not fit scrolls sideways. The choice is saved. Under the tabs one toolbar row holds, on the left, the scope of the section ("This branch / All" in History, "All / Mine" in Local and Remote) or a short hint, and on the right the filter field.

| Section | What it lists |
|---|---|
| Local N | Local branches in up to four groups: "Pinned" (your pinned branches, at the top), "Checked out" (current branch first, then branches in other worktrees), "Active", "Merged · safe to delete" (merged into the base branch, or the remote branch was deleted). The merged group is collapsed by default. A row has three lines: the name with one status badge (`current`, `merged` or `remote deleted`); a grey facts line (`main checkout`, `worktree`, `N changed there`, `remote deleted` when the status is `merged`, `local only`, `↑N`, `↓N`, your labels, the open request with its pipeline, approval and threads, the ticket); "visited … · committed … by …" and the last commit subject. Your note is under it. The header search also finds a branch by its labels and note |
| Remote N | Branches of `<remote>`, newest commit first. The name; a facts line with `local` when a local copy exists, the open request and the ticket; the date, the author and the subject |
| History | Scope "All": the last 150 commits of HEAD. Scope "This branch": the commits in `<base>..HEAD`. Each row shows the hash, the refs (HEAD, branches, tags) as grey text, the subject, the status badge `not pushed`, the fact `merge`, the author and the date |
| Reflog | The last 200 moves of HEAD. The action (`checkout`, `commit`, `reset`, …) is the status badge |
| Changes N | The files in groups (Conflicts, Staged, Changes, New files), and under them the commit box, fixed at the bottom of the tab |
| Hidden N | Tracked files whose changes git does not show: the `skip-worktree` or `assume-unchanged` flag of `git update-index`. See "Hidden files" below |
| Stash N | Only when the stash is not empty. Each entry shows the message, `stash@{n}`, the branch and the date. A click lists the files of the stash, untracked ones with `?`; a click on a file shows its diff |

#### Mine

Local and Remote have the view "Mine" next to "All" (owner request, decision 117 in `docs/STATUS.md`). It lists only your branches, as one list without groups, newest change first. A menu next to it sorts by Last Change (the date of the last commit, the default), Last Visit (Local only) or Name.

- A branch is yours when every commit after its merge base with the base branch has one of your author emails. Merge commits do not count. A branch without own commits (equal to the base branch) is not yours. The rule is `BranchOwnershipPolicy`.
- Your emails: `git config user.email` of the checkout, the emails of your code host account (GitHub: the public email and the two no-reply addresses `<id>+<login>@users.noreply.github.com` and `<login>@users.noreply.github.com`, from `gh api user`; GitLab: `email`, `commit_email` and `public_email` from `glab api user`), and `git.authorEmails`. The hover hint of "Mine" lists them. A failed host read is a red line in Recent; the other emails still count.
- First pass: the author email of the tip of each branch, from the same `git for-each-ref` that lists the branches. A branch whose tip is by someone else is hidden at once. The other branches are checked in one batch off the main actor (`git log --format=%ae%x09%P <tip> ^<base>` per branch), and each answer is kept until the tip of the branch or the base moves. A branch whose check is not done yet shows with a small spinner, not hidden and not shown as yours.
- When no email is known, the list says so and names the places to set one.
- The choice of All or Mine is saved per project.

A click on a commit or a reflog row lists its files. A click on a file shows its diff. A click on a changed file shows its diff. Inside a changed pair of lines the words that differ get a stronger background. A `.swift` file shows its code in the colours of Xcode (ADR 019; Settings → General turns it off). A diff shows at most 4,000 lines.

The search field in the toolbar filters the rows of the current section: branch name and subject, commit subject, hash, author and refs, file path, stash message.

## Actions

An action below shows an operation card in the tray at the bottom of the tab: the steps with their state and time while it runs, and after a failure the failed step, the lines that explain it, Retry, Copy Error and Full Output. See [Operations](output.md#operations).

### Header action row

Fetch, Pull, Push and Rebase always have a label. The rest is in "More ▾". The `git.pills` buttons stay in the row; when the row is too narrow they go to a second row and fold into icons. The icons Terminal, new request and open on web stay on the right.

| Action | Where | What it does | Command |
|---|---|---|---|
| Fetch | row | Downloads new commits and branches | `git fetch --prune <remote>` |
| Pull | row | Fast-forwards the current branch. Disabled without an upstream | `git pull --ff-only` |
| Push | row | Sends the commits. Without an upstream it publishes the branch | `git push` or `git push -u <remote> <branch>` |
| Rebase on `<baseName>`… | row | Asks first. Fetches the base, then rebases with autostash | `git fetch <remote> <baseName>`, then `git rebase --autostash <base>` |
| Force Push… | More | Asks first (inline confirmation) | `git push --force-with-lease -u <remote> <branch>` |
| Update `<baseName>` | More | Fast-forwards the local base branch without a switch (see "Update" below). When there is no local base branch, it creates it | `git fetch <remote> <baseName>:<baseName>` |
| Stash… | More | Shown when there are changes. Asks for an optional message | `git stash push --include-untracked [-m <message>]` |
| Pop Stash | More | Shown when there are no changes and the stash is not empty | `git stash pop` |
| Terminal (icon) | right | Opens the terminal app from Settings in the checkout | `open -a <terminal> <path>` |
| New request (icon) | right | Opens the new request form under the header (see the Pull Requests page) | — |
| Open on web (icon) | right | Opens the branch page | GitHub `<web>/tree/<branch>`, GitLab `<web>/-/tree/<branch>` |

Operation banner:

| Button | Command |
|---|---|
| Continue | `GIT_EDITOR=true git rebase --continue` |
| Abort | `git <operation> --abort` (`rebase`, `merge` or `cherry-pick`) |
| Terminal | `open -a <terminal> <path>` |

### Local branch row

Hover buttons, the same items in the context menu (right-click):

| Action | What it does | Command |
|---|---|---|
| Pin (star) / Pin to Top, Unpin (menu) | Moves the branch into the "Pinned" group at the top, or back | — |
| Add Labels & Note…, Edit Labels & Note… (menu) | Opens a form under the row: tick labels used before, type new ones separated by commas, and write a note. A click on the note opens the form too | — |
| Switch | Switches the checkout to the branch | `git switch <branch>` |
| Stash & Switch | Shown instead when the checkout has changes. Stashes the changes, switches and restores the changes. "Switch Anyway" switches without a stash | `git stash push --include-untracked -m "DevHub: switch to <branch>"`, `git switch <branch>`, `git stash pop` |
| Update (fast-forward) | Only for a branch with a live upstream. The current branch: `git pull --ff-only`. A branch in another worktree: `git pull --ff-only` in that worktree. Any other branch: a fetch into it without a switch | `git fetch <remote> <upstream name>:<branch>` (the upstream name without the remote) |
| Build & Run… | Opens a picker for the simulator, profile and device ID, then builds the branch (in its worktree, or a new one) | see the Simulators tab |
| Build & Run on Target Now (menu) | Builds the branch on the target simulator | see the Simulators tab |
| Create Worktree | Creates a worktree for the branch (see the Worktrees page) | `git worktree add …` |
| Open Worktree in Terminal (menu) | For a branch in a worktree | `open -a <terminal> <path>` |
| Make Active (menu) | Makes the worktree of the branch the active checkout of the header. Disabled for the branch of the active checkout | — |
| New request / Show request | Without an open request: opens the new request form under the row. Disabled when the branch is not on the remote. With an open request: shows its number and a button that opens it in the browser | — |
| Copy Name, Open on Web, Open request, Copy Link with Title (menu) | Copy and browser actions | — |
| Config actions (menu) | Actions with the `git.branchRow` placement. Inputs open under the row | see [Placements](../extensions.md#33-placements) |
| Delete… | Asks first. A "Force (-D)" box appears for a branch that is not merged | `git branch -d <branch>` or `git branch -D <branch>` |

When a stash pop after a switch fails, the changes stay in the stash and a red Recent row says so. When the switch itself fails, DevHub runs `git stash pop` to restore the changes.

"Delete all…" in the header of the merged group deletes every merged or remote-deleted branch that is not current, not checked out, not the base branch, not pinned and not in `git.protectedBranches`. It asks first. Its hint names the branches that stay: the base branch and `git.protectedBranches`. A box "Force-delete branches whose remote was deleted (-D)" uses `-D` for the remote-deleted ones. Each branch runs `git branch -d <branch>` (or `-D`). The result shows how many branches git refused.

### Remote branch row

| Action | What it does | Command |
|---|---|---|
| Check Out | Switches to the local copy, or creates a tracking branch | `git switch <local>` or `git switch --track -c <local> <remote>/<branch>` |
| Build & Run on Target | Builds the branch on the target simulator | see the Simulators tab |
| Create Worktree | Creates a worktree for the local name of the branch. Disabled when a checkout of the branch exists | `git worktree add …` (see the Worktrees page) |
| Open on Web | Opens the branch page | — |
| Show request, Open request, Copy Link with Title (menu) | When the branch has an open request | — |
| New request (menu) | Opens the web page that creates a request for the branch into the base branch | — |
| Copy Name (menu) | Copies the local name | — |

### History and Reflog rows

| Action | Command |
|---|---|
| Show Files (click) | `git show --first-parent --name-status -z --format= <hash>`; the "In …" line above the files lists the branches that contain the commit: `git branch -a --contains <hash> --format=%(refname)` |
| File diff (click on a file) | `git show --first-parent --no-color --format= <hash> -- <path>` |
| Copy Hash, Copy Subject, Copy Selector (menu) | — |
| Open commit on the web (History menu) | GitHub `<web>/commit/<hash>`, GitLab `<web>/-/commit/<hash>` |

### Changes

| Action | What it does | Command |
|---|---|---|
| Stage | Adds the file to the next commit (also marks a conflict as solved) | `git add -- <path>` |
| Unstage | Keeps the change, leaves it out of the next commit | `git restore --staged -- <path>` |
| Stage All | On the Changes group, and on New files when there are no unstaged changes | `git add -A` |
| Unstage All | On the Staged group | `git reset -q` |
| Discard… / Delete… | Asks first. New file: deletes it. Unstaged or conflicted file: restores it. Staged file: restores the index and the file | `git clean -f -- <path>`, `git restore -- <path>`, `git restore --staged --worktree -- <path>` |
| Open in Editor | Opens the file in the editor from Settings | Xcode `xed <path>`, VS Code `code --goto <path>`, Cursor `cursor --goto <path>`, Zed `zed <path>`, else `open -a <editor> <path>` |
| Show in Finder, Copy Path (hover and menu) | Shows the file selected in Finder (the folder for a deleted file); copies the path in the repository | — |
| Open with Default App, Copy Full Path, Copy File Name, Copy Diff (menu) | Copy Diff shows while the diff of the file is open and copies its text. A deleted file has no Open in Editor and no Open with Default App | — |
| Commit (⌘↩) | Commits the staged files. "Amend" replaces the last commit | `git commit -m <message> [--amend]` |
| Commit & Push | Commits, then pushes like the Push button | `git commit -m <message>`, then `git push` or `git push -u <remote> <branch>` |
| Write with AI | Writes the commit message from the staged diff, the branch name and the last 15 commit subjects, and puts it into the box. The button uses the tool from Settings → AI usage; its arrow picks the other one. It runs as an operation card in the tray at the bottom of the tab, with Stop | `git diff --cached --no-color --no-ext-diff`, `git log --format=%s -n 50 HEAD~15..HEAD`, then the command of the tool from `ai.textCommands` |

The commit box starts with the ticket prefix of the branch (for example `ABC-123: `). Commit is disabled while there are conflicts, while the message is empty, or when nothing is staged and Amend is off. "Write with AI" fails with "There are no changes to describe." when nothing is staged.

### Hidden files

A file with the `skip-worktree` or `assume-unchanged` flag does not appear in `git status`, so Changes does not list it. The Hidden section lists these files of the current checkout. The count in the section control is read when the Git tab opens.

Each row shows a letter (`M` changed on disk, `D` deleted on disk, `=` same as in git), the file name, a purple tag per flag (its hint explains the flag) and the folder. A click shows the hidden diff: the index version of the file against the file on disk.

| Action | What it does | Command |
|---|---|---|
| List | Reads the flags and the index object of every tracked file, then hashes the files on disk to find the changed ones | `git ls-files -v -s -z`, `git hash-object -- <paths>` |
| Hidden diff (click) | Copies the index version into a temporary folder and compares it with the file | `git checkout-index --ignore-skip-worktree-bits --prefix=<temp>/ -- <path>`, `git diff --no-index --no-color --no-ext-diff -- <temp>/<path> <path>` (`/dev/null` for a deleted file) |
| Hide a File… → skip-worktree or assume-unchanged | Picks one or more files of the checkout and sets the flag. A file outside the checkout is skipped with a line in Recent | `git update-index --skip-worktree -- <path>` or `--assume-unchanged` |
| Hide Changes from Git (menu of a changed file in Changes) | Only for an unstaged modified file | `git update-index --skip-worktree -- <path>` |
| Track Again (eye, menu) | Clears both flags. The changes of the file show in Changes again | `git update-index --no-skip-worktree --no-assume-unchanged -- <path>` |
| Stash Changes and Track Again (menu) | Clears the flags first (`git stash` does not see a hidden file), then stashes only this file with the message "Hidden changes of <path>" | the command above, then `git stash push -m <message> -- <path>` |
| Discard Changes and Track Again… (menu, asks first) | Clears the flags, then restores the file | the command above, then `git restore -- <path>` |
| Open in Editor, Show in Finder, Copy Path, Copy Full Path, Copy Diff (hover and menu) | — | — |

`skip-worktree` is for a local version you keep (a local config): git keeps it, and a pull or a switch stops when the file changed upstream. `assume-unchanged` is a speed hint: git may drop it on a reset, a pull or a switch.

### Stash rows

| Action | Command |
|---|---|
| Show Files (click) | `git show --first-parent --name-status -z --format= <hash>` for the tracked changes, then `git show --name-status -z --format= <hash>^3` for the untracked files (skipped when the stash has none) |
| File diff (click on a file) | `git show --first-parent --no-color --format= <hash> -- <path>`; an untracked file: `git show --no-color --format= <hash>^3 -- <path>` |
| Apply | `git stash apply stash@{n}` |
| Pop | `git stash pop stash@{n}` |
| Create Branch from Stash… (menu) | A name field opens under the row. Creates the branch from the commit the stash was made on, applies the stash there and drops it | `git stash branch <name> stash@{n}` |
| Copy Hash, Copy Message (menu) | — |
| Drop… (asks first) | `git stash drop stash@{n}` |

### Reads

Each refresh reads the checkout with these commands:

- `git status --porcelain=v2 --branch`
- `git rev-list --left-right --count HEAD...<base>`
- `git for-each-ref refs/heads …` and `git for-each-ref refs/remotes/<remote> --sort=-committerdate …`, with the tip hash and the author email of each branch for "Mine"
- for "Mine" only: `git config user.email`, then `git log --format=%ae%x09%P <tip> ^<base>` for each branch whose tip is yours and that has no kept answer
- `git branch --merged <base> --format=%(refname:short)`
- `git reflog show --format=%gs%x09%ct -n 3000 HEAD` (the "visited" times)
- `git log -n 150 --decorate=full …` and `git rev-list -n 150 HEAD --not --remotes=<remote>`
- `git stash list --format=%gd%x09%H%x09%ct%x09%gs`, `git remote get-url <remote>`
- `git status --porcelain=v1 -z --untracked-files=all` for the Changes section
- `git ls-files -v -s -z` and `git hash-object -- <paths>` for the Hidden section

When the panel opens on the Git tab, DevHub reads the repository. When "Auto fetch" in Settings is above 0 minutes and the last fetch is older, it also runs Fetch.

#### Branch status

One store, `BranchStatusStore`, holds the status of a branch for every screen: the local facts, the request and the checks (ADR 023, D3 and D4). It does not wait for the Git tab.

| When | What is read |
|---|---|
| App start, after the config is read | the checkout list; the request of the branch of the active checkout (`gh` or `glab`, one call); its CircleCI run when the project uses CircleCI |
| The window becomes active (the panel opens from another app, or the main window comes to the front) | the checkout list (the panel reads it when it opens); the request when the last answer is older than 90 seconds |
| The checkout list changed, or another checkout became active | the request of the new branch, when it has no answer from the last 90 seconds |
| A request changed (`pullRequestsChanged`) | nothing new from the host: the open request list wins over an answer that is older than the change; the request when the answer is older than 90 seconds |
| Refresh of the request line | the request, always |

- Local facts come from the checkout list of the Worktrees tab: changed files, upstream, ahead and behind, the distance to the base branch, and a rebase, merge or cherry-pick in progress. The list reads the distance with the same `git for-each-ref` call that reads the upstream (`%(ahead-behind:<base>)`, git 2.41 or newer; with an older git or without the base branch ref the distance is unknown and the call runs again without it). The operation comes from the marker files in the git folder of the checkout, with no command.
- The store keeps the answers of at most three branches. "Not read yet" and "none" are different states: a branch with no answer and no row in the open request list is unknown, not "no request".
- The checks of a branch come from the pipeline of its open request, else the pipeline of the branch from the answer, else its latest CircleCI run.
- `WorktreeRepository.status(of:settings:)` reads one checkout with two commands: `git status --porcelain=v2 --branch` and `git rev-list --left-right --count HEAD...<base>` (without `git.baseBranch`: `<remote>/HEAD`, else `<remote>/main`). Later phases use it when `HEAD` changes.
- `BranchPathView` shows the status as a step diagram in three styles: full (Changes, Push, request, checks, Review, Merge), compact (Local, Remote, request, CI) and marks. One state has one colour and one word in all three styles; a step that is not read yet is grey with "…". The header chip shows the marks of the active checkout. Outside the Git tab a click on a step goes through one route (`AppActions.openBranchStep`): Changes opens the Changes section, Push the Git tab, the request, checks, review and merge steps the request (the list when the branch has none). In the Git header a click opens the details line of the step instead.
- The Git tab has a dot when the active checkout has local changes. It comes from the checkout list, so it shows before the tab was opened.

## Config

| Field | Effect | Reference |
|---|---|---|
| `git.remote` | The remote of fetch, push, the remote branch list, the web links and the base branch | [`project.json`](../extensions.md#2-projectjson) |
| `git.baseBranch` | The base branch. Default `<remote>/HEAD`, else `<remote>/main` | [`project.json`](../extensions.md#2-projectjson) |
| `git.protectedBranches` | Branches that "Delete all…" never deletes | [`project.json`](../extensions.md#2-projectjson) |
| `git.authorEmails` | More author emails that count as yours in "Mine" | [`project.json`](../extensions.md#2-projectjson) |
| `git.commitPrefix.pattern`, `git.commitPrefix.format` | The ticket chip and the start of the commit message | [`project.json`](../extensions.md#2-projectjson) |
| `git.ticketURL` | The link of the ticket chip. Without a link the chip copies the key | [`project.json`](../extensions.md#2-projectjson) |
| `git.host.kind`, `git.host.name` | Which tool (`gh` or `glab`) reads the request line. `git.host.kind` also chooses the GitHub or GitLab path of the branch, commit and new request links | [`project.json`](../extensions.md#2-projectjson) |
| `git.pullRequests.*` | The new request form (see the Pull Requests page) | [`project.json`](../extensions.md#2-projectjson) |
| `ai.textCommands` | The command of each AI tool for "Write with AI" | [`project.json`](../extensions.md#2-projectjson) |
| Actions with `git.pills` | Buttons in the header action bar | [Placements](../extensions.md#33-placements) |
| Actions with `git.branchRow` | Items in the context menu of a local branch row | [Placements](../extensions.md#33-placements) |

## Saved preferences

| Key | What it keeps | Default |
|---|---|---|
| `git.section` | The selected section | Local |
| `git.mergedCollapsed` | Whether the merged group is collapsed | collapsed |
| `git.branchMarks.<project id>` | Pins, labels and notes of local branches, per project. Nothing goes to git or the code host | — |
| `git.historyScope` | "This branch" or "All" in History | All |
| `git.branchScope.<project id>` | "All" or "Mine" in Local and Remote, per project | All |
| `app.settings` | `autoFetchMinutes`, `ticketURLTemplate` (the fallback ticket link), `editor`, `terminal` | — |

The active checkout is saved for each project (`context.checkout.<project id>`, see `docs/features/home.md`) and comes back after a restart.

## Limits

- History shows at most 150 commits, Reflog 200 entries, a diff 4,000 lines.
- Continue exists only for a rebase. A merge or cherry-pick in progress shows only Abort and Terminal.
- Push on a branch with an upstream runs plain `git push`. Git then uses its own push settings, not `git.remote`.
- Commit & Push after Amend runs a normal push. When the old commit is already on the remote, the push fails and you need Force Push.
- There is no merge, cherry-pick, tag or blame action.
- The context menus of rows were checked by tests only: a headless snapshot does not open a menu (`docs/STATUS.md`).
- "Mine" knows only the emails above. A commit made with another email (an old laptop, a bot) makes the branch "not yours" until that email is in `git.authorEmails`.
- The details line of a step and the "More" menu do not show in a headless snapshot; their content is pinned by tests.
