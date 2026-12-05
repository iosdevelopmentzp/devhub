# ADR 023. Branch context: one active checkout

Date: 2026-12-05. Status: accepted, not started. The steps are phases 3, 7, 8, 14, 15 and 16 of `docs/ui-redesign-plan.md`.

Words in this ADR:

- **Project**: one repository.
- **Checkout**: a folder with a working copy. It is the main folder of the project (the main checkout) or a linked worktree. A checkout has one branch, or a detached `HEAD`.
- **Active checkout**: the checkout that the app works with now.
- **View mode**: a read-only look at another branch without a switch.

## Context

The owner's question (2026-12-04): during work it is not clear where "I am now". Which branch and which checkout does each tab show? Do the tabs follow each other? And how can the history of another branch be read without a switch?

The app has no single "now". It has three pointers, and two of them are hard to see:

| Pointer | Where it lives | Where it shows |
|---|---|---|
| Project | `ProjectSession.selectedProjectID` | the header, always |
| Checkout of the Git tab | `GitStore.selectedCheckoutPath` (not saved) | a badge in the Git header only |
| Build source | `BuildStore.source`, saved for each simulator | a badge in the Run bar, a tag in Worktrees |

Home always shows the main checkout. Git shows its own checkout. The Run bar shows its own source. So three places can show three branches, and nothing says so.

The same fact is also read from different places at different times:

- "How many files changed": Home reads the worktree list (read when the panel opens), Git reads its own snapshot (read when the Git tab appears).
- "Which request does the branch have": Home and the lists read the open requests (one page, every 5 minutes), Git reads the branch status (`BranchPullRequestStore`, only while the Git header is on screen).
- After a cold start the request and CI of the branch are unknown until the user opens the Git tab.
- "Not read yet" and "none" look the same.

The checkout of the Git tab is in fact a hidden global context. `GitStore` implements the protocol `CheckoutContext`, and twelve stores read it: `BranchPullRequestStore`, `CIBranchRunsStore`, `CommitHistoryStore`, `GitChangesStore`, `GitHiddenFilesStore`, `AITextStore`, `ConfigActionsStore`, `NewPullRequestStore`, `OpenPullRequestsStore`, `PullRequestsStore`, `CIDiagnosticsStore`, `SupportBundleStore`. A script on Home, "Write with AI", the "New…" button of Pull Requests and the palette command "switch" work in the checkout chosen in the Git tab, and no screen says that.

Sixteen scenarios where the context is lost:

| # | Scenario | What the user sees |
|---|---|---|
| 1 | A worktree is chosen in the Git tab, the user opens Home | Home shows another branch (the main checkout), with no label |
| 2 | The same state, the user runs a script on Home | The script runs in the worktree folder; the card over it shows the main checkout |
| 3 | Cold start, Home, then Simulators | No request and no CI for the branch, until Git was opened once |
| 4 | The request of the branch is merged | Home says "no request", Git says "merged" |
| 5 | A file changed in an editor, the window stayed open | Git says "1 changed" after a visit of the tab, Home says "clean" |
| 6 | The branch was switched in a terminal, the DevHub window stayed open | Every tab shows the old branch. Build & Run builds the new one |
| 7 | "Build & Run…" in the row of another branch | An hour later ⌘R still builds that other branch |
| 8 | Another simulator is selected in the Run bar | The build source changes to the one saved for that simulator |
| 9 | A worktree is chosen in the Git tab, the palette runs "switch to main" | The branch changes in the worktree, not in the main folder |
| 10 | Cold start, ⌘K, a search for a branch | The palette has no branches |
| 11 | A worktree is chosen in the Git tab, the user opens Pull Requests | The tag "current" is on the request of the worktree branch; its hint says "in the main checkout" |
| 12 | The Git tab has the mark "has changes" (new in ADR 022) | Read from `GitStore`, it would not say in which checkout, and it would be empty until Git was opened |
| 13 | An app on the simulator was built from a worktree, the user reads Logs | Nothing says which branch that build is |
| 14 | The commits of another branch are needed | Only a switch (with a stash) or a worktree shows them |
| 15 | The app restarts | The Git tab is on the main checkout again |
| 16 | The same state on three diagrams (seen in the experiment) | Three colours and three wordings for "3 behind" |

The experiment (ADR 022) built three branch diagrams with three mappers and three sets of rules. The same state was red "behind 3" on Home, orange "↓3" in Git and "3 behind" in the Run bar. `main` has no such diagram yet, so `main` builds one mapper from the start.

## Decisions

### D1. Model B: one active checkout per project

Three models were compared: A (one global context, no exceptions), B (a global context with two marked exceptions), C (every tab keeps its own choice and shows it). The owner chose B with all recommendations.

1. The context is the project plus the active checkout. It is saved for each project and comes back after a restart.
2. The branch of the context is the branch of the active checkout. There is no separate choice of a branch. "Switch the branch" means `git switch` in the active checkout. "Switch the checkout" means another folder, with no git command.
3. The context changes in one place: the chip in the header. Rows in Worktrees, Git and Pull Requests have the action "Make Active", which does the same.
4. Tabs are of two kinds:
   - they work with the context: Home, Git, the Run bar, scripts and config actions, the palette, "Write with AI";
   - they are lists of the whole project: Pull Requests, Worktrees, AI, Today. They mark the row that belongs to the context.
5. An exception always has a label and a colour: the orange badge "Pinned" in the Run bar, the coloured banner "Viewing" in Git. There are no other exceptions.
6. An action in a row ("Build & Run…" of a branch or a request) runs once. It changes neither the context nor the pin.
7. "Not read yet" and "none" look different: until the data is read, a diagram step is grey with "…".

### D2. The owner's decisions

| # | Question | Decision |
|---|---|---|
| 1 | Build source | It follows the active checkout by default. A pin on another checkout is a marked exception: an orange "Pinned" badge and a "Use Context" button |
| 2 | A pin for each simulator | Not needed. It was a side effect. The pin is one value per project |
| 3 | Where the view mode lives | In the Git tab only. Home, the Run bar and the header do not change |
| 4 | Place of the context chip | In the header row, next to the project. The header does not get higher |
| 5 | A branch changed outside DevHub | A short message (toast) |
| 6 | Number of changed files | No 30 second timer. It is read when the panel opens, when the window becomes active, after git commands, and when `HEAD` changes |
| 7 | Branch in the menu bar title | A setting, off by default. The hover hint of the icon always has the line |

### D3. One source for the branch status

**Model (Domain).** One value for one branch:

```
BranchStatus
  branch      the name, or nil for a detached HEAD
  checkout    the path and the kind (main, worktree), or nil when the branch has no checkout
  local       head, upstream, isUpstreamGone, ahead, behind,
              changedFiles (nil without a checkout), aheadOfBase, behindBase, operation
  request     unknown | loading | none | value(number, state, draft, conflicts,
              approvals, changes requested) | failed(sign-in or command error)
  checks      unknown | none | value(state, failed count)
  readAt      when the local facts were read, when the request was read
```

`BranchStatusPolicy` (pure) decides which data wins:

- request: a fresh answer of `CodeHostRepository.status(branch:)` wins over the row from the open requests list; without an answer the row is used; with neither the request is `unknown`, not `none`;
- checks: the pipeline of the request, else the pipeline of the branch, else CircleCI.

**Store (Presentation).** `BranchStatusStore` in `Features/BranchStatus/`:

- local facts come from `WorktreeLookup`. `WorktreesStore` reads them for every checkout already, so there is no second read. `Worktree` gets three fields: `aheadOfBase`, `behindBase`, `operation`;
- open request rows come from `OpenRequestsLookup`, with no call to the host;
- it reads `status(branch:)` and CI itself, but only for the branches that matter: the context branch, the branch of a pinned build source, the branch in view mode. Never more than three keys. The cache is 90 seconds, as today;
- it replaces `BranchPullRequestStore`. `CIBranchRunsStore` gets the branch as a parameter and no longer reads `checkout.currentBranch`.

**Mapper.** One `BranchPathMapper.steps(for:style:words:)`:

- `.full`: six steps (Home, the Git header, the view mode);
- `.compact`: four steps (the Run bar);
- `.marks`: three or four marks without labels (the header chip).

One state gives one colour and one word in every style. The Git header, Home and the Run bar take their numbers from `BranchStatusStore`, not from `GitStore.state.snapshot`, so the numbers are the same on every screen.

**Light read of one checkout.** `git status --porcelain=v2 --branch` gives the branch, the commit, the upstream, ahead and behind, and the changed files. `git rev-list --left-right --count HEAD...<base>` gives the distance to the base branch. `WorktreeRepository` gets `status(of:settings:)`. The list read uses the same parser in place of today's `git status --porcelain`, so the number of commands does not grow. The heavy read of `GitStore` (about ten commands) stays only for the lists of the Git tab.

### D4. When the status is read

| Event | What is read | Cost |
|---|---|---|
| App start, after the config is read | the checkout list; request and CI of the context branch | today's panel open plus 1 host call |
| The panel opens; the window becomes active | the checkout list; the request when older than 90 s | as today |
| `.branchesChanged`, `.worktreeCheckoutPrepared` | the checkout list | as today |
| `HEAD` or `logs/HEAD` of a checkout changed (D9) | the status of that checkout; the request when the branch changed | 2 git commands |
| `.pullRequestsChanged`, `.pullRequestChecksChanged`, the planned read of the open requests | a merge without a call; `status(branch:)` for the branches that matter | 0 to 3 host calls |
| The view mode opens, a source is pinned | that branch | 1 git command and 1 host call |

There is no timer (decision 6).

### D5. `WorkContext`

- `Shared/WorkContext.swift` holds the active checkout of each project (key `context.checkout.<project id>`) and posts `AppEvent.checkoutChanged`.
- `CheckoutContext` stops being a role of `GitStore`. `WorkContext` implements it: the path from its own field, the branch and the clean state from `BranchStatusStore`, the settings from `ConfigStore`, the web address from `CodeHostLookup`.
- Three members about branch lists (`localBranchNames`, `localBranch(named:)`, `pullRequestTargets(for:)`) move to a new protocol `BranchListLookup`, which `GitStore` implements.
- `GitStore` loses `selectedCheckoutPath` and `selectCheckout`. It takes the path from `WorkContext` and reads again on `.checkoutChanged`.
- The branch names for the palette come through `WorktreeLookup` (`ShellWorktreeRepository` reads `for-each-ref refs/heads` already), so the palette lists branches after a cold start.
- When the active worktree is removed, the context goes back to the main checkout with a line in Recent.

### D6. Where the context shows

| Place | What it shows |
|---|---|
| Header | The context chip: `Example App › ⌂ feature/ABC-123-short-title` and the branch marks. A grey house icon for the main checkout, an orange stack icon for a worktree. Detached: `detached @ a1b2c3d`. Rebase or merge: a red mark. At 640 pt the branch name is cut in the middle and the command field becomes a button |
| Chip menu | The checkouts of the project with their status (a click makes one active, an eye icon opens the view mode), "Switch Branch Here…", "View Another Branch…", "New Worktree…", open in Finder / Terminal / Xcode |
| Home | The branch path of the active checkout. Finder, Xcode and Terminal open the active checkout. A worktree has an orange mark at the path |
| Git | The checkout badge leaves the Git header (it is in the app header now). The branch name and the diagram stay. The view mode shows a banner |
| Pull Requests | A list of the project. The tag "active" on the request of the context branch; "worktree" and "local" as today. The "New…" button names the context branch |
| Worktrees | A list of the project. The row of the active checkout stands out and has the tag "active". The action "Make Active". The tag "build source" only for a pin |
| Run bar | A grey badge "Context · feature/ABC-123" or an orange "Pinned: Worktree · feature/ABC-456" with "Use Context" |
| Logs, Network | In the stream chip: "build of feature/ABC-123 @ a1b2c3d · 5 min ago" |
| AI | Sessions of the active checkout get the tag "active"; a filter "This checkout" |
| Scripts and config actions | The prompt and the confirmation have the line "Runs in: ⌂ feature/ABC-123-short-title" |
| Palette | Commands name their target: "Switch main checkout to …", "View history of …", "Make worktree … active" |
| Git tab mark | The dot "has changes" comes from `BranchStatusStore` for the active checkout, and works before Git was opened |
| Menu bar | The hover hint of the icon has the line "Example App · feature/ABC-123 · 3 changed". The branch in the title is a setting, off by default |

### D7. Build source

- `BuildSourceChoice` gets the value `.context`. It is the default. `BuildSourceResolver` gets the path of the active checkout.
- A pin is a choice of another checkout in the menu of the Run bar badge. The badge is then orange with "Pinned", ⌘R builds the pin, and "Use Context" removes it.
- The pin is one value per project. It is saved and comes back after a restart; the orange badge keeps it visible. It is no longer part of the run options of a simulator, so a change of the target simulator never changes the source.
- Old saved sources are not carried over: every project starts with `.context`. An old `.main` was the default and must not come back as an orange pin on the main checkout.
- `BuildStore.run(branch:)` and `run(worktreeID:)` no longer call `useSource`. They pass the source of one run. During and after such a run the Run bar says "Built from Worktree · feature/ABC-456 (not the context)".

So there are three ways to build another checkout: once (the row action), pinned (the Run bar menu), or by a change of the context ("Make Active", then ⌘R).

### D8. View mode in the Git tab

- Entry: an eye icon in a branch row (Local and Remote), "View Another Branch…" in the chip, a palette command, "View Branch" in a request.
- The Git tab then shows another screen: a banner "Viewing feature/ABC-456-other · read only", with "Make Active ▾" and "Back to feature/ABC-123"; the status line and the branch path of that branch; History in two forms ("This branch" = the commits after the base branch, "All" = the last 150); the files and the diff of a commit; the request line. When the branch has a worktree, its changed files are listed, read only.
- The view mode has no Fetch, Pull, Push, Rebase, Commit, Stash or Delete, no commit box, and no Reflog, Hidden or Stash section. "Build & Run…" is the only action that changes the disk (it may create a worktree); the branch rows have it today.
- "Make Active ▾": with a worktree, make it active. Without one: "Switch main checkout to this branch" or "Create worktree and make it active".
- Exit: "Back to …", Esc, or a change of the project. The header and the other tabs do not change while the view mode is open.
- It is its own store and its own view (`BranchPeekStore`, `BranchPeekView`). `GitView` shows either the usual content or the view mode. `GitStore` gets no "read only" flag, so no action has to be closed one by one.

### D9. Changes from outside

- A new port `GitWatchRepository` gives a stream of `HEAD` changes for a list of checkouts. The live implementation watches the files `HEAD` and `logs/HEAD` of each checkout with a `DispatchSource`, like `ConfigWatcher`. The git folder of a worktree is written in the file `<worktree>/.git` (`gitdir: …`). The file `index` is not watched: every `git status` changes it.
- On a change `BranchStatusStore` reads the status of that checkout (2 commands), with a delay of 300 ms and "the last one wins" (`RefreshTask`), because a rebase changes `HEAD` many times.
- The chip changes the branch and lights up for a second. When the panel is visible, a toast says "Main checkout is now on feature/ABC-456 (changed outside DevHub)". The Git tab reads its lists again. The text in the commit box stays.
- `AppWindows` refreshes the status when the window becomes active.

### D10. What runs on the simulator

`LaunchRecord` gets `sourceBranch`, `sourceHead` and `sourcePath`. `BuildStore` knows them at build time, so no command is needed. Logs and Network show them in the stream chip.

### D11. What is new in the code

No new tool: only `git`, `gh` and `glab`, which are allowed already.

**Domain**

| New or changed | For |
|---|---|
| `Models/BranchStatus.swift` with its request and checks states | D3 |
| `Policies/BranchStatusPolicy.swift` | D3 |
| `Worktree`: `aheadOfBase`, `behindBase`, `operation` | D3 |
| `WorktreeRepository.status(of:settings:)` | D3, D9 |
| `BuildSourceChoice.context`; `BuildSourceResolver` takes the active checkout path | D7 |
| `GitChangesRepository`: the commits of any ref (`git log -n 150 <ref>`, `git log <base>..<ref>`, "not pushed" from `git rev-list <ref> --not --remotes=<remote>`) | D8 |
| `GitRepository.branchFacts(_:in:)` for a branch without a checkout (`git for-each-ref`, `git rev-list --left-right --count <ref>...<base>`) | D8 |
| Port `GitWatchRepository` | D9 |
| `LaunchRecord`: `sourceBranch`, `sourceHead`, `sourcePath` | D10 |

**Data, Mocks, TestSupport**

| New or changed | For |
|---|---|
| `ShellWorktreeRepository` reads `status --porcelain=v2 --branch` through a `GitStatusParser`; the new status method | D3 |
| `ShellGitChangesRepository`: the history of any ref through `GitLogQuery` | D8 |
| `FileGitWatchRepository` on `DispatchSource` | D9 |
| A mock and a spy for each new method and port | all |
| One story in the mock data: the same number of changed files in the mock worktree list and in the mock git state; request 1842 belongs to the branch of the main checkout | D3 |

**Presentation**

| New or changed | For |
|---|---|
| `Features/BranchStatus/`: `BranchStatusStore`, `BranchPathMapper`, its models | D3 |
| `BranchPullRequestStore` is removed; `CIBranchRunsStore` takes the branch | D3 |
| `Shared/WorkContext.swift`, `Shared/BranchListLookup.swift`, `AppEvent.checkoutChanged` | D5 |
| `Shell/ContextChip.swift` and its menu; `ProjectMenu` is the first part of the chip | D6 |
| `GitStore` without `selectedCheckoutPath`; `PresentationAssembly` and the store tests pass `WorkContext` where they pass `git` as the checkout today | D5 |
| `BuildStore`: default `.context`, the pin per project, one-run sources | D7 |
| `Features/Git/BranchPeekStore.swift`, `Features/Git/Views/BranchPeekView.swift` | D8 |
| `FeatureTabBar`, `StatusItemHint`, `PullRequestLocalStateMapper`, the palette, `ConfigActionPrompt`: they read the new objects and use the new words | D6 |
| `AppWindows.observeActivation` refreshes the status | D9 |

### D12. Steps

Each step is one feature for `main`. The phase number is the one in `docs/ui-redesign-plan.md`.

| Step | Phase | What | Scenarios it closes | Size |
|---|---|---|---|---|
| 1 | 3 | `BranchStatus`, `BranchStatusPolicy`, `BranchStatusStore`, one `BranchPathMapper`. Read at start and on activation. One story in the mock data | 3, 4, 5, 16 | medium |
| 2 | 7 | `WorkContext` and the header chip. Git, Home, scripts, the palette and the Git tab mark follow it. The context is saved | 1, 2, 9, 10, 11, 12, 15 | large |
| 3 | 8 | Build source: "Context" and "Pinned", one pin per project, a row build runs once | 7, 8 | medium |
| 4 | 14 | View mode: history and status of another branch | 14 | medium |
| 5 | 15 | Watch `HEAD`, the toast | 6 | small |
| 6 | 16 | Launch source in `LaunchRecord` and Logs; the tag and the filter in AI; the menu bar hint and the title setting | 13 | small |

Steps 1 to 3 come before the new headers of Home, Git, the Run bar and Pull Requests (ADR 022), because those headers show the context. Step 4 comes after the Git screen, because it reuses its rows.

## Risks

- **Moving `CheckoutContext`.** Twelve stores change their source. Step 2 first makes `WorkContext` a wrapper that returns the same values as `GitStore.selectedCheckoutPath`, with all tests green, and then moves the ownership.
- **Room in the header.** The chip takes about 260 pt. It must be checked on snapshots at 640 and 720 pt together with the command field and the usage chip.
- **Extra reads.** The `HEAD` watcher fires many times during a rebase. The delay and `RefreshTask` handle it; a test pins that ten changes give one read.
- **Host calls.** One more `gh` or `glab` call at start. Never more than three branches, cache 90 seconds.
- **Lost pins.** A user who had a worktree as the saved source of a simulator starts with "Context". The Run bar shows the source at all times, so the loss is visible.

## Rejected

- **Model A**, one global context with no exceptions. It removes the build of another worktree and gives no way to read another branch.
- **Model C**, three pointers that are always shown. The question "where am I" keeps three answers, and scripts on Home still depend on the Git tab.
- A view mode for the whole app (Home and the Run bar in read-only mode for another branch).
- A separate thin row under the header for the chip (26 pt more height).
- A 30 second timer for the changed files.
- A pin of the build source for each simulator.

## Answered questions

Answered on 2026-12-05 by the orchestrator session, to which the owner gave the technical questions of this plan: the pin is one value per project and survives a restart; the old sources saved for each simulator are not carried over, and every project starts with "Context" (D7).

## Later

"Compare with the context branch" in the view mode (`git diff --stat <a>...<b>`) is not in step 4. It can follow.

## Step log

| Commit | What it did |
|---|---|
| `d5761c4` | Step 1 (redesign phase 3): `BranchStatus`, `BranchStatusPolicy`, `BranchStatusStore` with one lookup for Git, Home and the Run bar, the base distance in the worktree list from one `for-each-ref`, `BranchPathMapper` and `BranchPathView`; `BranchPullRequestStore` removed. Bench: within the run spread of the baseline (two values of 54x300 worse, the same blocks of 8x1500 better; the code does not run in the request window). |
| `2112a85` | Step 2 (redesign phase 7): `WorkContext` with one active checkout per project and `checkoutChanged`, the header chip and its menu, Make Active in the rows, the Home card, palette and actions follow the context. |
| `d9a12f1` | Step 3 (redesign phase 8): the build source follows the work context, a pin per project (`build.source.<project id>`), the Context and Pinned badges, one-run sources from rows, Pin as Build Source in Worktrees. |
