# UI redesign plan

The plan of ADR 022 (the new UI) and ADR 023 (the branch context). One phase is one feature for `main`: its own branch, tests, documents, one squash commit.

How to use this file: the orchestrator gives one session section 2 ("Rules for every phase") and the brief of one phase from section 3. Together they are the whole task. The session also reads ADR 022, and ADR 023 when the brief names it.

All paths are under `Packages/DevHubKit/` when they start with `Sources/` or `Tests/`. `Features/…` means `Sources/DevHubPresentation/Features/…`.

## 1. Order

| # | Phase | Branch | After | Wiring | Size |
|---|---|---|---|---|---|
| 0 | Recompute in the request window and the bench switches (ADR 021, another session) | `perf/pr-review-recompute` | — | — | — |
| 1 | Foundation | `ui/foundation` | 0 | yes | medium |
| 2 | Shell | `ui/shell` | 1, ADR 024 | no | medium |
| 3 | Branch status source (ADR 023 step 1) | `ui/branch-status` | 1 | yes | medium |
| 4 | Worktrees, AI, Notifications | `ui/worktrees-ai-notifications` | 1 | no | small |
| 5 | Logs and Network | `ui/logs-network` | 1 | no | small |
| 6 | Utils, Tickets, Disk, Settings | `ui/utils-settings` | 1 | no | medium |
| 7 | Work context and the header chip (ADR 023 step 2) | `ui/work-context` | 2, 3, 4 | yes | large |
| 8 | Build source (ADR 023 step 3) | `ui/build-source` | 7 | yes | medium |
| 9 | Home, scripts, custom tabs | `ui/home` | 7 | no | medium |
| 10 | Git | `ui/git` | 7 | no | large |
| 11 | Pull Requests: list and the details page | `ui/pr-list` | 0, 7 | no | medium |
| 12 | Pull Requests: details and the request window | `ui/pr-details` | 0, 7 | no | large |
| 13 | Simulators and the Run bar | `ui/run-bar` | 8 | no | medium |
| 14 | View mode in Git (ADR 023 step 4) | `ui/branch-peek` | 10 | yes | medium |
| 15 | Watch `HEAD`, toast (ADR 023 step 5) | `ui/head-watch` | 8 | yes | small |
| 16 | Launch source, AI tag, menu bar (ADR 023 step 6) | `ui/launch-source` | 4, 5, 6, 13, 15 | yes | small |
| 17 | Diff view on AppKit | `perf/diff-appkit` | 10, 12 | no | large |
| 18 | Clean-up | `ui/cleanup` | 9 to 16 | no | small |

Size counts the files a phase changes, tests included: small is up to 20, medium is 20 to 50, large is more than 50.

### Schedule

| Wave | Phases at the same time |
|---|---|
| 1 | 1 |
| 2 | 2, 3, 4, 5, 6 |
| 3 | 7 (phases 5 and 6 may still run) |
| 4 | 8, 9, 10, 11, 12 |
| 5 | 13, 14 |
| 6 | 15 |
| 7 | 16 |
| 8 | 17, 18 |

Two rules make the waves safe:

1. **No shared files.** Two phases of one wave never edit the same source file. Each brief lists its folders. A file outside the list is not edited.
2. **One wiring phase at a time.** The wiring files join every feature: `Ports`, `UseCases`, `Ports.live(shell:)`, `Ports.mock()`, `PortSpies`, `Ports.spies()`, `MockData`, `PresentationAssembly` and its extensions, `View+Inject.swift`, `StoreHarness`, `AppEvent`, `AppActions`, `DebugLaunch`. Only a phase with "Wiring: yes" edits them, and two such phases never run at the same time. Their order is 1, 3, 7, 8, 14, 15, 16. Phase 15 may come before phase 14 when the Git screen is late.

Why some phases wait:

- Everything waits for phase 1: every screen uses its tokens and blocks.
- Phase 2 waits for the command line (ADR 024, branch `feat/command-line`, another session): it changes the palette and the header first, and phase 2 builds on top of it.
- Phase 7 waits for phase 2 (the chip goes into the new header), for phase 3 (the chip shows the branch status) and for phase 4 (it adds "active" to the new worktree row).
- The headers of Home (9), Git (10), Pull Requests (11, 12) and the Run bar (13) wait for the context model (3, 7, 8), because they show it.
- Phase 14 waits for phase 10: the view mode reuses the new Git rows.
- Phase 17 waits for the request screen (12) and the Git screen (10): both hold the diff view.

## 2. Rules for every phase

### Read first

`AGENTS.md`, `docs/adr/022-ui-redesign.md`, this section, the brief. Then the skills `ui-components`, `testing` and `build-and-run`, and the skills the brief names. A phase of ADR 023 also reads `docs/adr/023-branch-context.md`.

The look of each screen was tried in an experiment on a local branch. The orchestrator gives the session the pictures of that experiment for its screen. They are a sample of the look. The experiment code is not copied: it has no tests and it breaks project rules in places.

### Branch and commits

- `git switch -c <branch>` from the current `main`. Commit on the branch after every finished step.
- Do not squash, do not merge into `main`, do not push. The orchestrator does the squash and the push.
- When `main` moved, bring it into the branch (`git merge main` on the branch) before the last check. The squash removes that merge commit.

### Files

- Edit only the folders of the brief, the tests of those folders, and the documents of the phase.
- `Sources/DevHubUI/` belongs to phase 1. When a later phase needs a shared block that is missing or wrong, it builds a view in its own folder and names the gap in the report. It does not edit `DevHubUI`.
- A new type has the name of its area as a prefix: `HomeSummaryHeader`, `GitSectionBar`, `WorktreeStatusLine`, `PullRequestStatusColumn`. Names such as `StatusLine`, `SectionBar`, `ModelStatusBadge` or `FilterField` are not allowed in a feature folder. In the experiment two parallel packages created the same file in two folders; the prefix makes that impossible.
- `Tests/DevHubPresentationTests/Mappers/ModelPreviewsTests.swift` is shared. Do not edit it. Check the preview of a new model in the suite of its mapper.
- `CheckoutBadgeMapper` and `CheckoutBadgeModel` (in `Features/Worktrees/Models/`) are used by Git and by the Run bar. Only phases 7 and 8 change them.
- Problems seen in the files of another phase go into the report, not into a commit.

### Function

- A screen phase changes the look and the place of things. Every action, menu, hover hint, shortcut, config placement and `DEVHUB_*` switch keeps working. A change of behaviour happens only where the brief says so.
- No change in `DevHubDomain` or `DevHubData` in a phase with "Wiring: no". A row model and its mapper may get new fields.
- No new dependency, executable or host (`.claude/rules/dependencies.md`).
- Project rules stay in force: no comments, one top-level type per file, `package` on what another module uses, colours only through `Theme` and `Tint`, hover never changes a layout, destructive actions confirm inline.
- Sizes only through the tokens of phase 1: `Typo`, `Space`, `Radius`, `Motion`.

### Tests

By the skill `testing`.

- New logic comes with a test. A missing test counts as a failure.
- Views are not tested; their preview is the check. So logic does not stay in a view. Which labels hide at a width, how many columns a grid has, when a section is folded, which actions go into "More": such rules live in a mapper or a policy, and a table test pins them.
- Mapper tests go to `Tests/DevHubPresentationTests/Mappers/<Feature>/`, store tests to `Stores/<Feature>/` over `StoreHarness`, policies and use cases to `Tests/DevHubDomainTests/`, parsers with fixtures to `Tests/DevHubDataTests/`, pure helpers of `DevHubUI` to `Tests/DevHubUITests/`.
- A new port gets a spy in `DevHubTestSupport` and a mock in `DevHubMocks`.
- No `Task.sleep`; `waitUntil` for work that runs later. No assertion on locale or clock text.
- A test that fails because the look changed (a tag became plain text) is rewritten for the new rule, not deleted.

### Smoothness check

By ADR 022 D14. Every phase does it, also a phase that does not touch the request screen.

1. Before the first change: run the bench on the commit where the branch starts, for `54x300` and `8x1500`, twice each. Keep the better run. This is the baseline.
2. After the last change: the same runs.
3. Phases 1 to 11 pass when `p95Ms`, `over16ms`, `over50ms`, `maxMs`, the mapper calls, the end memory and the end view count are not worse than the baseline (1 to 2 ms or 2 steps are noise). The 16.7 ms budget of the key and scroll blocks is in the report as numbers only: the request window is over it on `main` (ADR 021) until phases 12 and 17 (ADR 022 D14, owner decision of 2026-12-05). From phase 12 on, the phase passes when also `p95Ms` of `commentKeystroke`, `filterKeystroke` and `sectionToggle` is 16.7 or less and `p50Ms` of `slow40pt` and `fast450pt` is 16.7 or less.
4. The result files stay outside the repository. The numbers go into the report as one table: block, baseline, after.

```sh
APP="$PWD/$(Scripts/build.sh | tail -1)"
DEVHUB_PORTS=mock DEVHUB_OPEN_PANEL=1 DEVHUB_PULL_REQUEST=1842 DEVHUB_PULL_REQUEST_WINDOW=1 \
DEVHUB_REVEAL_FILE='*' DEVHUB_BENCH_PR=54x300 \
DEVHUB_SCROLL_BENCH=/path/outside/the/repository/54x300.json "$APP/Contents/MacOS/DevHub"
```

The app quits by itself when the file is written (about one minute). Do not use the Mac during a run, and run one bench at a time. ADR 021 and the skill `build-and-run` describe the switches and the build kind; when they say something else than this file, they win.

Only the request screen has a bench. A phase that touches a long list (Logs, the Output panel) checks it by hand: the same data and the same steps on `main` and on the branch (scroll, type in the filter, let new lines arrive), and the report says in one line what was seen. The orchestrator copies that line into the smoothness log.

Each brief adds what to check by hand on its own screen.

### Pictures

- Take them headless on the mock ports (`DEVHUB_PORTS=mock DEVHUB_OPEN_PANEL=1 DEVHUB_SNAPSHOT=<png>`), with `Scripts/snapshot.sh` from phase 1.
- A picture run shows the panel for a second and takes the keyboard focus of the owner. Take all pictures in one batch at the end of the work, not after every change.
- Take each screen at the default panel size, at 640 pt wide, and in window mode when the brief asks for it.
- Pictures are not committed. They stay in a folder outside the repository, and the report lists their paths. Look at every picture: nothing is cut, no title is truncated, the filter field is directly over its list.
- A headless picture does not open a menu and does not draw some controls. Check those in a preview or with `Scripts/run.sh`.
- Before the session ends, `pgrep -fl "Contents/MacOS/DevHub"` shows no copy from this repository.

### Documents

- `CHANGELOG.md`: lines under `[Unreleased]`.
- `docs/STATUS.md`: the row of the screen; a numbered decision only for something that ADR 022 and ADR 023 do not say. Take the next free number after `main` was brought into the branch.
- The page of the screen in `docs/features/`, and every skill that the change makes wrong.
- The step log rows of ADR 022 and ADR 023 are written by the orchestrator after the squash.

### Done when

1. `Scripts/build.sh` prints `layers: ok`, `anonymous: ok`, `dependencies: ok` and the app path.
2. `Scripts/test.sh` prints one `Test run with … passed` line.
3. `Scripts/smoke.sh` prints `alive`.
4. The smoothness check passes.
5. The pictures are taken and looked at.
6. The documents are updated, and everything is committed on the branch.

### Report

One message to the orchestrator: `done`, `blocked` or `question`; the branch and its last commit; the bench table; the picture folder; what was left out; what was seen in the files of other phases.

## 3. Briefs

### Phase 1. Foundation

**Branch** `ui/foundation`. **After** phase 0. **Wiring** yes (one debug switch). **Size** medium: about 28 new files of 30 to 200 lines, about 12 changed files, tests.

**Goal.** The tokens and the shared blocks that every screen phase builds on. After this phase the app works as before and every screen looks a little better (type, hover, cards, empty states), but the structure of the screens is still the old one.

**Folders.** `Sources/DevHubUI/`, `Tests/DevHubUITests/`, `.github/skills/ui-components/SKILL.md`, `.github/skills/build-and-run/SKILL.md`, `docs/ARCHITECTURE.md` (the DevHubUI part), new `.gitattributes`, new `Scripts/snapshot.sh`, and the debug launch files for one switch.

**Do.**

1. Tokens, as in ADR 022 D3: `Space`, `Radius`, `Typo`, `Motion`; `Theme.subtle`, `Theme.accentSoft`, `Theme.divider`.
2. New blocks. Everything is `package`, every type has its own file, every block ends with a `#Preview`.

   | Block | Shape |
   |---|---|
   | `contentColumn(maxWidth:)` | a view modifier: limits the width (default `Space.contentMaxWidth`) and centres |
   | `ScreenToolbar` | `leading` and `trailing` slots in one row 44 pt high, an optional `actions` row; the trailing part is at the right edge; the filter field has no layout priority, it shrinks to 140 pt and grows to 220 pt |
   | `SegmentedTabs` | `selection`, `items: [SegmentedTabItem]` (id, title, icon, badge), `style`: `.underline` or `.track`; titles are never cut; a row that does not fit scrolls sideways |
   | `SectionCard` | title, icon, count, optional `isExpanded` binding, `trailing` and `content` slots |
   | `StatusBadge` | text, tint, icon, `isLive`; a second init takes a `TagModel` |
   | `CountBadge`, `KeyCap` | a count in a grey plate; a key plate |
   | `ProgressRing` | fraction, tint, size, an optional icon in the middle |
   | `FlowSteps` | `steps: [FlowStep]`, `style`: `.regular`, `.compact` or `.marks`, `onSelect`. `FlowStep`: id, title, detail, icon, tint, state. `FlowStepState`: `done`, `current`, `attention`, `failed`, `idle`, `unknown`. The lines between the circles do not break. When the width is short, the labels hide and the circles stay |
   | `Avatar` | name and size; the colour comes from a `Tint` list by a stable hash of the name (FNV-1a, not `hashValue`, which changes between runs) |
   | `CommentBubble` | author, time, `isOwn`, `isCompact`, a `trailing` slot, the content; avatar on the left, the bubble under the "author · time" line |
   | `CommentThread` | `isResolved`, `header`, `content` and `footer` slots; a vertical line on the avatar axis |
   | `SkeletonRows` | grey placeholder rows with a soft pulse of opacity |
   | `EmptyStateView` | takes a `ListMessage`: icon 28, title, one line, one button, at one third of the height |
   | `BackBar` | the "‹ title" row of a details page with its action; Esc runs the same action |
   | `CommandField` | prompt, shortcut text, action: the "Search or run… ⌘K" button |
   | `AccentButtonStyle` | the solid main action; `ActionItem` gets `isProminent` and `ActionBarButton` uses the style for it |

3. Existing blocks keep their signatures:
   - `RowContainer`: hover and selection are a rounded rectangle (radius 8) 6 pt from the edges; the row size does not change.
   - `PanelCard`: radius 12, a softer shadow.
   - `SectionHeader`, `ListSectionHeader`: one style, 12 pt semibold, grey, normal case (no `uppercased()`, no kerning), the count in a `CountBadge`.
   - `Tag`: 11 pt medium, padding 7 × 3. `PlainTag`: 11 pt.
   - `ListState`: loading shows `SkeletonRows`; empty and "nothing found" show `EmptyStateView`; no `ContentUnavailableView`.
   - `SearchField`: 28 pt high, radius 7, `Theme.surface`, a `Theme.border` stroke.
   - `StatusDot`: `isLive` (pulse).
   - `IconButton`, `ToolbarBar`: unchanged. `ToolbarBar` stays for the screens that are not rebuilt yet.
4. `.gitattributes` with `CHANGELOG.md merge=union`, so that branches of one wave merge their changelog lines without a conflict.
5. `Scripts/snapshot.sh <out folder> <name> [ENV=VALUE …]`: starts the Debug build on the mock ports with `DEVHUB_OPEN_PANEL=1` and `DEVHUB_SNAPSHOT`, waits for the picture, stops the app by its absolute path. It uses only tools that the other scripts use already.
6. A debug switch `DEVHUB_PANEL_SIZE=<width>x<height>` that sets the panel size for a run, so that a picture at 640 pt is possible. Add it to the switch table of the skill `build-and-run`.

**Tests.** `DevHubUITests`: the avatar colour and initials through a pure helper (the same name gives the same tint in every run, pinned by fixed expected values; an empty name; a name of one word); the new `Theme` tokens in `ThemeTests`; `ActionBarFit` with a prominent item when its width rule changes; every other pure rule that a block needs (for example which `FlowSteps` labels hide) lives in a small `package` type with a table test.

**Smoothness.** `RowContainer`, `Tag` and hover are inside the request window, so the bench is a real check here. By hand: the pulse of `SkeletonRows` and of a live `StatusDot` uses no implicit animation on a list, and it stops when the view leaves the screen.

**Pictures.** Every screen before the first change and after the last one, at the default size and at 640 pt: `home`, `git` (sections Local, History, Changes), `pullRequests`, the details of request 1842, the request window, `worktrees`, `simulators`, `logs`, `network`, `ai`, `notifications`, `utility.tickets`, `utility.compressVideo`, `utility.disk`, `settings`, a custom tab, the palette, the Output panel. Nothing is cut, and the empty states and section headers have the new style.

**Documents.** The component table of the skill `ui-components` (every new block, the tokens, the naming rule); `docs/ARCHITECTURE.md`; `CHANGELOG.md`.

### Phase 2. Shell

**Branch** `ui/shell`. **After** phase 1 and ADR 024 (the command line) in `main`. **Wiring** no. **Size** medium (about 30 source files).

**Goal.** Fewer service bars, tabs that can be read, a command field that is easy to see, a palette with groups.

**Skills.** `panel-window`. Read ADR 024 before the first change.

**Folders.** `Sources/DevHubPresentation/Shell/` without `AppWindows*.swift`; `Features/Usage/`, `Features/Palette/`, `Features/Operations/`, `Features/Output/`, `Features/Updates/`.

**Do.**

1. `RootView`: no usage strip on top. A tab change fades with `Motion.fast`. The palette appears with a scale from 0.97 to 1 and a fade.
2. `HeaderView`: project menu · a free slot for the context chip of phase 7 · `CommandField("Search or run…", shortcut: "⌘K")` (it stretches, at most 360 pt, and becomes an icon button when the header is narrow) · usage chip · bell · pin · settings. ⌘K works as before.
3. A usage chip (new view in `Features/Usage/Views/`, name with the prefix `Usage`): the limit percentages and a thin bar of the fullest limit. A click opens today's usage details in a popover. The setting "Show usage strip" hides the chip.
4. Tabs (`FeatureTabBar`, `TabButton`): the icon over the title (`Typo.micro`), all tabs the same width, the title always visible. The selected tab has a `Theme.accentSoft` plate and accent text; the plate slides with one `matchedGeometryEffect`. When the titles do not fit at 640 pt, all titles hide at once. Drag, right-click and ⌘1 to ⌘9 work as before.
5. Live marks on tabs: the review count exists; add a pulse on Simulators while a build runs and a dot on Logs while a stream runs. The mark of the Git tab comes in phase 7.
6. Icons of different shapes for Git, Pull Requests and Worktrees (`FeatureRegistry`).
7. `FooterView`: 28 pt high, no "⌘1–9 tabs" text.
8. `TabSearchField`: 220 pt wide, every prompt in `FeatureRegistry` starts with "Filter". The prompts of the Utils tools are in phase 6.
9. Palette: one-line rows (icon · title · grey detail · the group on the right), group headers, a "Recent" group of the last picked items (kept in memory, not saved), matched letters in accent, a key row at the bottom (↩ run · ↑↓ move · esc close · ⌘1–9 tabs).
10. `OperationsStrip`, `OutputPanel`, `UpdatePopover`: tokens only, the same structure.

The command line of ADR 024 is in `main` when this phase starts, and from then on the palette and the header belong to this phase. Build on top of the command line: what it does stays, and its `>` prefix keeps working. Points 2 and 9 change the look and the order of what the palette shows, not what the command line runs.

**Tests.** `TabItemMapper` (the marks for a running build and a running stream); the usage chip mapper (texts, the fullest limit, hidden by the setting); palette groups and their order; the recent list (newest first, no duplicates, a limit); the highlight ranges of a match; the prompts of `FeatureRegistry` start with "Filter".

**Smoothness.** The bench. By hand: switch tabs quickly on a large list (Pull Requests, Git History); the plate animation does not animate the content. The Output panel holds a long list: run a command with a long output (a build on the mock ports), open its entry, scroll and filter, and compare with `main`; the result goes into the report for the smoothness log.

**Pictures.** `home`, `git`, `utility.tickets`, the palette empty (`DEVHUB_PALETTE=`) and with a query (`DEVHUB_PALETTE=build`), the Output panel (`DEVHUB_SHOW_OUTPUT=1`), `DEVHUB_UPDATE_STATE=available`, window mode, and 640 pt. The tabs do not move between `home` and `git`.

**Documents.** `docs/features/palette.md`, `output.md`, `updates.md`; the skill `panel-window`.

### Phase 3. Branch status source

**Branch** `ui/branch-status`. **After** phase 1. **Wiring** yes. **Size** medium (about 40 files). ADR 023 step 1 (D3, D4).

**Goal.** One model, one store and one mapper for the status of a branch. The status is read at app start, not when the Git tab opens. No screen changes its structure in this phase.

**Skills.** `data-layer`, `add-use-case`, `code-host`.

**Folders.** `Sources/DevHubDomain/` (`BranchStatus`, `BranchStatusPolicy`, `Worktree`, `WorktreeRepository`); `Sources/DevHubData/` (`ShellWorktreeRepository`, a new `GitStatusParser`); `Sources/DevHubMocks/`; `Sources/DevHubTestSupport/`; new `Features/BranchStatus/`; in `Features/Git/` only `BranchPullRequestStore.swift` (removed), `CIBranchRunsStore.swift`, and the lines of the Git header views and mappers that read those two stores; `Shell/AppWindows.swift` (the activation refresh only); the wiring files.

**Do.**

1. Domain: `BranchStatus` with its request and checks states (`unknown`, `loading`, `none`, `value`, `failed`), and `BranchStatusPolicy` (ADR 023 D3).
2. `Worktree` gets `aheadOfBase`, `behindBase` and `operation`. Give the stored properties default values and the same defaults in the `package init`, so that code of other phases still compiles.
3. `WorktreeRepository.status(of:settings:)`: `git status --porcelain=v2 --branch` and `git rev-list --left-right --count HEAD...<base>`. The list read uses the same parser in place of `git status --porcelain`; the number of commands does not grow.
4. `BranchStatusStore`: local facts from `WorktreeLookup`, request rows from `OpenRequestsLookup`, its own reads of `status(branch:)` and CI for at most three branches, a 90 second cache with an injected clock. Its reads follow the table in ADR 023 D4, without the `HEAD` watcher (phase 15).
5. `BranchPullRequestStore` is removed. The request line and the CI line of the Git header read `BranchStatusStore`; their look stays. `CIBranchRunsStore` takes the branch as a parameter.
6. `BranchPathMapper.steps(for:style:words:)` with the styles `.full`, `.compact` and `.marks`, and a small `BranchPathView` that puts the result into `FlowSteps`. Phases 7, 9, 10, 13 and 14 place this view; they do not write a mapper of their own.
7. `AppWindows.observeActivation`: refresh the status when the window becomes active.
8. Mock data tells one story: the mock worktree list and the mock git state have the same number of changed files; request 1842 belongs to the branch of the main checkout.

**Tests.** `BranchStatusPolicyTests` (a fresh status wins over the list row; the row is used without an answer; neither gives `unknown`, not `none`; the order of the checks sources). `GitStatusParserTests` with fixtures (branch, detached, no upstream, a gone upstream, ahead and behind, changed, renamed and untracked files). An integration suite over `TemporaryGitRepository` for `status(of:)`. `BranchStatusStoreTests` (a read at start; at most three keys; the cache; a merge on `.pullRequestsChanged` without a host call; a failed host call gives `failed`, not `none`). `BranchPathMapperTests`: one table of states, and each state gives the same tint and word in all three styles; `unknown` is grey with "…". `CIBranchRunsStoreTests` with the branch parameter. A mock test that pins the one story.

**Smoothness.** The bench. The reads at start and on activation run through `ShellRunner`, never on the main actor.

**Pictures.** `git` with the request line and the CI line after a cold start; a preview of `BranchPathView` in the three styles.

**Documents.** `docs/features/git.md` (Reads), `docs/ARCHITECTURE.md` when a rule changes, the skill `data-layer` for the new parser.

### Phase 4. Worktrees, AI, Notifications

**Branch** `ui/worktrees-ai-notifications`. **After** phase 1. **Wiring** no. **Size** small (about 20 source files).

**Goal.** Three lists get the shared toolbar and the shared row.

**Folders.** `Features/Worktrees/` (not `CheckoutBadgeMapper`, not `CheckoutBadgeModel`), `Features/Tests/`, `Features/AI/`, `Features/Notifications/`.

**Do.**

1. `WorktreesToolbar` on `ScreenToolbar`: count · base · Fetch · Prune · Clean Finished · filter · "New…". When it does not fit in one row at 640 pt, the buttons get a second row and the filter stays in the lower row on the right. The "New…" form is a `SectionCard` under the toolbar.
2. `WorktreeRow`: three lines. Name and one `StatusBadge` (clean, or N changed) · path and hash (`Typo.mono`) · "time · last commit" (`Typo.meta`). At most two attention tags (needs bootstrap, remote branch deleted, merged).
3. `TestRunPanel`: `SectionCard`, failed tests first.
4. `AISessionsToolbar`: `ScreenToolbar`; provider and scope are `SegmentedTabs(.track)`; the filter on the right. `AISessionRow`: tokens.
5. `NotificationsView`: `ScreenToolbar` (Events / Inbox · count · filter · view · Clear). An event row has an icon of the event kind in an `IconTile` (tint from the result) in place of the dot, the title, the detail, and time and place in one column on the right. An inbox row has the `Avatar` of the author.

**Tests.** `WorktreeRowMapper` (one status, at most two attention tags and which ones win, the facts); the mapper of the event icon (kind to icon, result to tint); the order of the test panel (failed first) when it is a new rule.

**Smoothness.** The bench. By hand: scroll Notifications with many events; a row has no shadow and no pulse.

**Pictures.** `worktrees` (at least six rows fit), `ai`, `notifications`, `worktrees` in window mode, all three at 640 pt.

**Documents.** `docs/features/worktrees.md`, `ai.md`, `notifications.md`.

### Phase 5. Logs and Network

**Branch** `ui/logs-network`. **After** phase 1. **Wiring** no. **Size** small (about 16 source files).

**Goal.** Fewer control rows; the filter directly over the list; the mock server apart from the request list.

**Folders.** `Features/Logs/`, `Features/Network/`.

**Do.**

1. Logs: `LogChipsBar` stays the first row. `LogsToolbar` is one row: process · subsystem · Start / Stop · level (a menu in place of four segments) · count · filter · Pause · Copy · Clear. Under about 700 pt the buttons move to a second row. The empty state comes from `ListState`. `LogLineRow`: `Typo.mono` and the level colour.
2. Network, row 1: a strip "Mock server" (`MockServerBar` and `MockSetBar`): device · mode (`SegmentedTabs`, `.track`) · set · Rules · Apply & Relaunch · the server state as text with a `StatusDot`.
3. Network, row 2: `NetworkToolbar` on `ScreenToolbar`: All / Failed / Slow · count · filter · Pause · Clear · "⋯" (Clear App Caches and the config actions).
4. `NetworkRequestRow`: columns of fixed width: method, path and host, status, duration, time.
5. `NetworkRequestDetail`, `MockRulesView`, `MockRuleEditor`, `MockRuleRow`: `SectionCard` and tokens.

**Tests.** The level menu model; the network row mapper (the column texts and tints); the mock server strip mapper (the state text and tint for off, passthrough, mock, failed).

**Smoothness.** The bench. Logs is the screen with the most rows (up to 5,000, rebuilt on every batch today). This phase adds no work per line: no badge, no pulse, no shape per row, and the columns of a network row use fixed frames, not a layout that measures every row. By hand: `DEVHUB_LOG_STREAMS` on the mock ports, scroll while lines arrive, type in the filter, and compare with `main`; the result goes into the report for the smoothness log.

**Pictures.** `logs`, `network`, both at 640 pt, `network` in window mode. No row stands between the filter field and the list.

**Documents.** `docs/features/logs.md`, `network.md`.

### Phase 6. Utils, Tickets, Disk, Settings

**Branch** `ui/utils-settings`. **After** phase 1. **Wiring** no. **Size** medium (about 30 source files).

**Goal.** Sub-tabs do not look like the main tabs, the filter is over the list of each tool, tickets read like requests.

**Folders.** `Features/Utils/`, `Features/DiskCleanup/`, `Features/Settings/`.

**Do.**

1. `UtilsTabBar`: `SegmentedTabs(style: .underline)`; the filter field leaves this row. Right-click and drag of the sub-tabs work as before.
2. The prompts in `UtilityID` start with "Filter".
3. Tickets: `ScreenToolbar` with the scopes (`SegmentedTabs`, `.track`) · count · a green chip of the tool ("jira 1.7.0") · filter · view · refresh. The full tool card shows only on a problem.
4. `TicketRow`: one `StatusBadge` for the status. Priority and due date are attention tags only when the priority is high or the date has passed; else `PlainTag`.
5. Ticket details are a page, not a part of the row: `BackBar` ("‹ Tickets"), Esc, `SectionCard` sections (Description, Links, Time, Comments), comments as `CommentBubble`. The page opens with `withAnimation(Motion.standard)` and a move from the right. `DEVHUB_TICKET` works.
6. Compress Video: the engine card is a chip when all is fine. The row "Videos · count · filter · Clear Finished" is directly over the list.
7. Disk: the volume card stays; the filter moves into the row over the list, next to Select; tokens.
8. Settings: `.contentColumn(maxWidth: Space.readingMaxWidth)`, the shared `SectionHeader` and `PanelCard`, anchor chips of the sections on top that scroll to a section.

**Tests.** `TicketRow` mapper (one status; attention tags only for a high priority or a passed date); the mapper that picks the chip or the full card for a tool state; the anchor list of Settings; the prompts of `UtilityID`; the store rule that opens and closes the ticket page.

**Smoothness.** The bench. By hand: open and close a ticket page ten times; the list keeps its scroll position.

**Pictures.** `utility.compressVideo`, `utility.tickets`, the ticket page (`DEVHUB_TICKET=ABC-123`), `utility.disk`, `settings`, each at 640 pt.

**Documents.** `docs/features/utils.md`, `settings.md`.

### Phase 7. Work context and the header chip

**Branch** `ui/work-context`. **After** phases 2, 3 and 4. **Wiring** yes. **Size** large (60 to 80 files with the tests). ADR 023 step 2 (D1, D5, D6).

**Goal.** One active checkout per project, visible in the header at all times. Home, Git, scripts, the palette and the mark of the Git tab follow it. The choice is saved.

**Skills.** `add-use-case`, `panel-window`, `extensions`.

**Folders.** `Sources/DevHubPresentation/Shared/` (`WorkContext`, `BranchListLookup`, `CheckoutContext`, `PreferenceKeys`, the wiring files); `Shell/` (new `ContextChip*` files, `HeaderView`, `ProjectMenu`, the Git mark in `TabItemMapper`); `Features/Git/` (`GitStore*`, the checkout badge of the header, the "Make Active" action of branch rows); `Features/Home/` (the paths that the project card opens); `Features/ConfigActions/` (the store and the prompt line "Runs in: …"); `Features/Palette/` (command titles, the branch list); in `Features/PullRequests/` only `PullRequestLocalStateMapper`, the label of "New…" and the "Make Active" menu item; in `Features/Worktrees/` the "active" tag and "Make Active"; `Features/Worktrees/Models/CheckoutBadgeMapper`; `StoreHarness` and every store test that passes `git` as the checkout.

**Do.** In two steps, with green tests after each.

1. Step A, no change of behaviour: `WorkContext` exists and returns the same values as `GitStore.selectedCheckoutPath`. Every store that takes a `CheckoutContext` gets `WorkContext` in `PresentationAssembly` and in `StoreHarness`. The three members about branch lists move to `BranchListLookup`, which `GitStore` implements.
2. Step B, the ownership moves: `WorkContext` holds the active checkout per project under `context.checkout.<project id>` and posts `AppEvent.checkoutChanged`. `GitStore` loses `selectedCheckoutPath` and `selectCheckout`, and reads again on the event. The branch and the clean state of the context come from `BranchStatusStore`.
3. The context chip in the header and its menu (ADR 023 D6): the checkouts with their status, "Switch Branch Here…", "View Another Branch…" (hidden until phase 14), "New Worktree…", open in Finder / Terminal / Xcode. The branch marks come from `BranchPathView` in the style `.marks`. At 640 pt the branch name is cut in the middle.
4. Followers: Home opens and shows the active checkout; a script and a config action run in it and say so in the prompt; the palette lists branches from `WorktreeLookup` after a cold start, and its commands name their target; "switch" runs in the active checkout; the Git tab has a dot when the active checkout has local changes.
5. Lists of the project mark the context: the tag "active" in Pull Requests (with a correct hint) and in Worktrees; "Make Active" in the rows of Worktrees, of branches with a worktree, and of requests.
6. The checkout badge leaves the Git header.
7. One route for a click on a step of the branch path (in `AppActions`): Changes opens the Changes section of Git, Push the Git tab, Request the request, Checks and Review the details of the request. `BranchPathView` calls it, so phases 9, 10 and 13 add no route of their own.
8. When the active worktree is removed, the context returns to the main checkout with a line in Recent.
9. `DEVHUB_GIT_OPS select` keeps working: it sets the context.

**Tests.** `WorkContextTests` (the main checkout by default; saved per project; restored; a project change; a removed worktree; the event). `GitStoreTests` (a read on `.checkoutChanged`). The chip mapper (main or worktree, detached, an operation in progress, the menu rows). `ConfigActionsStoreTests` (`DEVHUB_CHECKOUT_PATH` and `DEVHUB_BRANCH` come from the context, also when Git was never opened). `PullRequestLocalStateMapperTests`. The palette mapper (branches after a cold start, the command titles). `AppActions` switch in the active checkout. `TabItemMapper` (the Git dot before Git was opened).

**Smoothness.** The bench. A change of the context reads Git once, not once per follower: a store test counts the repository calls.

**Pictures.** The header with the main checkout and with a worktree as the context, at 640 and at 720 pt, together with the command field and the usage chip. `home`, `git`, `pullRequests` and `worktrees` with a worktree as the context. The chip menu is checked in a preview and with `Scripts/run.sh`.

**Documents.** `docs/features/git.md`, `home.md`, `palette.md`, `worktrees.md`, `pull-requests.md`; `docs/extensions.md` for the meaning of `DEVHUB_CHECKOUT_PATH` and `DEVHUB_BRANCH`; `docs/ARCHITECTURE.md` (the lookup protocols); a decision in `docs/STATUS.md`.

### Phase 8. Build source

**Branch** `ui/build-source`. **After** phase 7. **Wiring** yes. **Size** medium (about 25 files). ADR 023 step 3 (D7).

**Goal.** Build & Run builds the active checkout by default. A pin on another checkout is a marked exception. A build from a row runs once.

**Skills.** `xcode-toolchain`, `add-use-case`.

**Folders.** `Sources/DevHubDomain/` (`BuildSourceChoice`, `BuildSourceResolver`, the run options); in `Features/Build/` the `BuildStore*` files, `BuildSourceMenu*` and the badge part of `RunBarMapper`, `RunBarModel` and `RunBar`; `Features/Worktrees/Models/CheckoutBadgeMapper` and the "build source" tag of the worktree row; the wiring files.

**Do.**

1. `BuildSourceChoice.context`, the default. `BuildSourceResolver` takes the path of the active checkout.
2. The pin is one value per project. It is saved and comes back after a restart. It leaves the run options of a simulator, so a change of the target simulator never changes the source. An old source saved for a simulator is ignored when it is read and is not carried over: every project starts with `.context`.
3. The badge of the Run bar: grey "Context · <branch>", or orange "Pinned: Worktree · <branch>" with a "Use Context" button. The menu of the badge pins a checkout.
4. `BuildStore.run(branch:)` and `run(worktreeID:)` pass the source of one run and do not call `useSource`. During and after such a run the Run bar says "Built from Worktree · <branch> (not the context)".
5. The Run bar follows `.checkoutChanged` when it is not pinned. A pinned worktree that is removed gives `.context`.
6. A debug switch to pin a source for a picture.

Only the badge changes in the Run bar. The new layout is phase 13.

**Tests.** `BuildSourceResolverTests` (`.context`). `BuildStoreTests` (the default; it follows the context; the pin is saved per project, survives a change of the target and is restored by a new store over the same saved data; an old saved source is ignored; a row run does not change the source and leaves the "built from" note; a removed pin). `CheckoutBadgeMapperTests` (Context, Pinned). The codec of the run options with old data.

**Smoothness.** The bench.

**Pictures.** `simulators` with the context badge and with a pin, at 640 pt too; `worktrees` with a pinned row.

**Documents.** `docs/features/simulators.md`, `worktrees.md`; the skill `xcode-toolchain` where it names the source; a decision in `docs/STATUS.md`.

### Phase 9. Home, scripts, custom tabs

**Branch** `ui/home`. **After** phase 7. **Wiring** no. **Size** medium (about 25 source files).

**Goal.** Actions and scripts are on the first screen, Run is next to the name, the filter is directly over what it filters. Home may use the full width of the window.

**Skills.** `extensions`.

**Folders.** `Features/Home/`, `Features/Scripts/`, `Features/CustomTabs/`, and the views of `Features/ConfigActions/`.

**Do.**

1. `HomeView`: one column in this order: notices (app crash, config problems, as `NoticeBar`) → summary header → Today → Actions & scripts → Recent. Home uses the full width (ADR 022 D12); it does not use `contentColumn`.
2. The summary header replaces the project card: the project name (`Typo.title`), the path of the active checkout (mono, copy on click), `BranchPathView` in the style `.full` for the active checkout, the icons Finder / Xcode / Terminal / host, and Keep awake as a chip (the logic of the Keep awake store stays, its card goes). A click on a step opens the place of that step through the route of phase 7.
3. Today: one-line rows 36 pt high, at most 3 in the panel and 4 in the window, then "Show all".
4. "Actions & scripts": one `SectionHeader` with the tab filter field on the right. The tiles are directly under it, the scripts directly after the tiles.
5. Action tiles: 44 pt high, the icon on the left, the title and the detail on the right. A grid: 3 columns under 600 pt, 4 from 600 pt, and more as the window grows.
6. Scripts: a grid of cards, 2 columns in the panel, 3 from 900 pt, more in a wider window. A card has the icon, the title (up to 2 lines), the tags, the detail, and at the bottom "file · last run" and the Run button. The star and the overflow menu show on hover in the corner. The input prompt and the result open inside the card. Drag for the order, favourites and the context menu work as before.
7. Recent: 3 rows and "Show All".
8. Custom tabs: `ScreenToolbar` (count on the left, filter on the right), the shared inputs row under it, the actions in the same card grid.
9. Input fields of a prompt: the label is over the field, because a card is narrow.

**Tests.** The summary mapper. A pure rule for the column counts of both grids by width. The Today mapper (the limit, "Show all"). The script card mapper (the footer text, the tags).

**Smoothness.** The bench. The grids are `LazyVGrid`. A card does not change its size on hover. By hand: a project with 40 scripts, scroll and type in the filter.

**Pictures.** `home`, `home` at 640 pt, `home` in window mode, a prompt (`DEVHUB_REQUEST_ACTION=<id of an action with inputs>`), two custom tabs (`DEVHUB_TAB=tab.<id>`). On `home` the tiles and the first row of scripts show without a scroll.

**Documents.** `docs/features/home.md`, `custom-tabs.md`.

### Phase 10. Git

**Branch** `ui/git`. **After** phase 7. **Wiring** no. **Size** large (about 35 source files).

**Goal.** The header shows the state of the branch as a path, not as twelve tags. History is not cut. Actions have labels.

**Folders.** `Features/Git/` without `GitStore*.swift`, `CIBranchRunsStore.swift` and the stores of other phases. `DiffView`, `DiffLine` and `SplitDiffRow` keep their behaviour and their speed; only a colour that is set directly moves to `Theme`.

**Do.**

1. History at the minimum width: the section row with "This branch / All" and the filter is wider than the panel today, and the whole screen is cut. The sections become `SegmentedTabs(style: .underline)` with counts, in a view named `GitSectionBar`; "This branch / All" and the filter stand on the right of the same row or in the second row of `ScreenToolbar`. Check at 640 pt.
2. Header: row 1 "fetched …" and refresh; row 2 the branch name (`Typo.title`, copy on click) and the hash (mono); row 3 `BranchPathView` in the style `.full`; row 4 one grey facts line (ticket, upstream, "12 behind · 4 ahead of origin/dev", "1 stashed"). The request line and the CI line fold into the steps: their actions (open the request, comments, re-run CI, refresh) are in the menu of the step or in one details line under the chain when a step is selected. The rebase and merge banner stays.
3. Action row: Fetch, Pull, Push and "Rebase on base" always with a label; the rest (Force Push, Update base, Stash, Pop Stash and the other icons of today) in "More ▾"; the `git.pills` buttons stay in the row; the icons Terminal, request and browser stay on the right.
4. Changes: the file list on top, the commit box fixed at the bottom of the tab, over the footer. ⌘↩ works.
5. Rows of branches, commits, the reflog, stashes and file changes: `Typo`, one `StatusBadge` (current, merged, remote deleted), the rest as `PlainTag`. Hover actions and menus as before.

**Tests.** `GitHeaderMapper` (the facts line; which actions have a label and which go into "More"; the pills stay). The section bar mapper (counts). The row mappers (one status). The step action rule (which actions a step offers).

**Smoothness.** The bench: the diff views are the same ones the request window uses. By hand: open a commit with a large diff and a stash; scroll History with 150 commits.

**Pictures.** With `DEVHUB_TAB=git` and `DEVHUB_GIT_SECTION`: Local, Remote, History, Reflog, Changes, Stash; History at 640 pt and in window mode; a branch with a failed pipeline.

**Documents.** `docs/features/git.md`.

### Phase 11. Pull Requests: list and the details page

**Branch** `ui/pr-list`. **After** phases 0 and 7. **Wiring** no. **Size** medium (about 30 source files).

**Goal.** The list reads in one look: the state of CI and of the review stands in one column. The details open as a page.

**Skills.** `code-host`.

**Files.** In `Features/PullRequests/Views/`: `PullRequestsView`, `PullRequestsToolbar`, `PullRequestsFilterMenu`, `PullRequestsFilterBar`, `PullRequestsSubscriptionMenu`, `PullRequestRow`, `PullRequestCompactRow`, `PullRequestFactsLine`, `PullRequestTagsFlow`, `PullRequestMenuItems`, `PullRequestActionBar`, `MergeConfirmation`, `NewPullRequestForm`. In `Models/`: `PullRequestRowModel`, `PullRequestRowMapper`, `PullRequestRowContext`, `PullRequestCalmStyleMapper`, `PullRequestCompactRowModel`, `PullRequestCompactRowMapper`, the `PullRequestFilterChip*` files, `PullRequestsLayout`, the `NewPullRequest*` files. New files start with `PullRequestRow`, `PullRequestsToolbar`, `PullRequestStatus` or `PullRequestsPage`. Every other file of the folder belongs to phase 12. The signatures `PullRequestDetailsView(model:actions:)`, `PullRequestDetailsPane(...)` and `PullRequestActionBar(...)` do not change. Outside the folder: the bench files in `Shell/` (`AppWindows+Bench.swift`, `BenchProbe.swift`).

**Do.**

1. Toolbar on `ScreenToolbar`, one row: scope (`SegmentedTabs`, `.track`) · state (a menu) · "Filter ▾" with a label · count · the tab filter field · refresh · "New…". The list style and the sound move into a "View ▾" menu. At 640 pt nothing is cut: first the menu labels fold into icons with hints, and under about 700 pt the buttons get a second row.
2. Row: the `Avatar` of the author; the title (`Typo.rowTitle`, up to 2 lines); on the right a state column of fixed width: a `ProgressRing` for CI (a red ring with a cross on a failure, a pause when on hold, a pulse while it runs), a review mark (approved, changes requested, needs review), the number of open threads, the age. The column stands at the same place in every row.
3. A grey facts line (`Typo.meta`): number, author, branches, lines, files. A tag line with at most two attention tags; the ticket and the labels are `PlainTag`.
4. "New since the last visit": an accent stripe 3 pt wide at the left edge, in place of the dot.
5. The Calm and Compact styles stay and use the same type scale.
6. The details page: when a request is expanded and the layout is not split, `PullRequestsView` shows a page in place of the list: `BackBar` ("‹" and the host word for the list) and under it `PullRequestDetailsPane` at full width. A click on "back" and Esc close it, with the same call that a click on the expanded row makes today. The page opens with `withAnimation(Motion.standard)` and a move from the right; nothing inside the page animates when the details load. "Back" returns the list to the same scroll position without a rebuild of every row. ⌘F on the page opens the find in the diffs. The split layout of a wide window stays.
7. The main action of a request (Approve, or Merge when Approve is not there) is solid (`ActionItem.isProminent`). The other actions are plain.
8. Hover actions, the context menu, `MergeConfirmation` and the launch picker in the row work as before. `NewPullRequestForm` is a `SectionCard`.
9. The bench learns the panel page: without `DEVHUB_PULL_REQUEST_WINDOW` it measures the details page of the panel, and it adds the blocks `pageOpen` and `pageClose` (ten times each). Add this to the skill `build-and-run`.

**Tests.** `PullRequestRowMapper` (the fields of the state column; at most two attention tags and which ones win; the facts line). The status mapper (the ring fraction and tint for passed, failed, running, on hold, no checks; the review mark). The layout rule (list, page or split by width and expanded request). The toolbar fold rule by width. The store rule that Esc closes the page. `BenchSummary` for the new blocks.

**Smoothness.** The bench on the request window, and the new page bench on `54x300` and `8x1500`: `pageOpen` and `pageClose` have `p95Ms` of 16.7 or less after the first open, and the key and scroll blocks of the page meet the same numbers as the window. This page was not smooth in the experiment; ADR 022 D14 lists what to look at first. Phase 12 changes the content of the page: the phase that is merged second runs the page bench again on the merged code.

**Pictures.** `pullRequests`, at 640 pt, the Calm and the Compact style, the page of request 1842 (`DEVHUB_PULL_REQUEST=1842`), the split layout in window mode. The state column is on one vertical line in all rows.

**Documents.** `docs/features/pull-requests.md`; the skill `code-host` when a host word is added; the skill `build-and-run` (the bench).

### Phase 12. Pull Requests: details and the request window

**Branch** `ui/pr-details`. **After** phases 0 and 7. **Wiring** no. **Size** large (about 45 source files).

**Goal.** The details have clear sections. The conversation reads as a feed: who wrote, where a comment ends, where the next one starts. A key press and a scroll step stay in one frame.

**Skills.** `code-host`. Read ADR 021 before the first change: it defines how the model of this screen is kept and built again. This phase keeps that structure.

**Files.** In `Features/PullRequests/Views/`: `PullRequestDetailsView`, `PullRequestDetailsPane`, `PullRequestWindowView`, `PullRequestDetailActions`, `ReviewThreadRow`, `DiffThreadBubble`, `PullRequestCommentBox`, `LineCommentComposer`, `PipelineJobRow`, `CIHistoryRow`, `FailedTestLine`, `PullRequestFileHeader`, `PullRequestFileRow`, `PullRequestFileSidebar`, `PullRequestFileSidebarRow`, `PinnedFileHeader`, `DiffFindBar`. In `Models/`: the `PullRequestDetails*`, `ReviewThreadRow*`, `DiffThread*`, `PipelineJob*`, `CIHistoryRow*`, `PullRequestFile*`, `PullRequestReview*`, `PullRequestPeople*` and `PullRequestExplain*` files, `PullRequestCommentBoxModel`, `PullRequestNoteModel`, `CommentText`, `LineComposerModel`. New files start with `PullRequestDetails`, `ReviewThread`, `DiffThread` or `Pipeline`. The files of phase 11 and the diff views in `Features/Git/Views/` are not edited. The signatures `PullRequestDetailsView(model:actions:)` and `PullRequestDetailsPane(...)` do not change.

**Do.**

1. The header of the pane: the title (`Typo.display`, up to 2 lines); a line "`Avatar` · author · branches · `StatusBadge`"; the action row. The header is outside the scroll view, so it stays in place.
2. Under the header a row of anchor chips: Overview · Conversation N · Checks · Files N. A click scrolls to the section (`ScrollViewReader`). The chips do not follow the scroll position.
3. The content is one scroll of sections in this order:
   - "Needs attention": one line built from data that exists (failed jobs, review lines, open threads, the CI notice, the review notice). No reason, no section.
   - Description: `ExpandableText`, `Typo.body`, at most `Space.readingMaxWidth` wide. Explain is in the trailing slot of the card header, its result under the description.
   - Review: the lines "Approved by / Changes requested / Waiting for / Assigned to" with avatars; the Reviewers and Assignees menus in the trailing slot.
   - Conversation: the feed of point 4; the comment box at the bottom with the own avatar.
   - Checks: the pipeline tag, the duration, Cancel and Auto re-run in the card header. The stages of the pipeline as `FlowSteps` over the job list, in pipeline order; a click scrolls to the jobs of the stage. All green: the card is folded to "N passed · duration". With a failure: open, failed groups first. The history of earlier runs stays inside.
   - Files: the controls (hidden files, Threads, font size, diff layout, Expand / Collapse All) in the header of the section; the group chips under it; then the files as today.
4. The sections before Files are in a column of at most 760 pt, centred. Files use the full width. The background of the details is `Theme.base`; the grey rounded background and the 26 pt indent of today go.
5. Only the header of Files is a card. The file list and the diffs are not inside a card shape, a border or a shadow (ADR 022 D14).
6. Threads on `CommentThread` and `CommentBubble`: a header chip with the place `file:line` (mono; a click is "Show in diff"), and on hover "open the file" and "open in the browser"; the root comment and the replies as bubbles with avatars; replies visible at once when there are three or fewer, else "Show N replies"; paragraphs 6 pt apart; a footer with a narrow "Reply…" field that opens on a click and a labelled Resolve button; own comments with `isOwn`; 16 pt between threads; a resolved thread folds into one line.
7. Threads inside a diff: the same blocks with `isCompact`; folded, a thread is one line with the avatar, the first line of text and the number of replies.
8. A job row: the status icon, the name (`Typo.rowTitle`), the duration (`Typo.meta`), the tags (flaky, allowed to fail); the actions (log, retry, artifacts, browser) as hover actions directly after the text, not at the window edge.
9. The request window, the file sidebar and its rows: tokens; "N of M viewed" stays.
10. Loading and error states of the details: `SkeletonRows` and `NoticeBar`.
11. Works as before: "Show in diff", `DEVHUB_REVEAL_FILE`, `DEVHUB_FIND`, ⌥⌘F, a comment on a diff line, Request Changes, Resolve, Reply, job logs, Retry.

**Tests.** The details mapper: the items of "Needs attention" and when the section is absent; the fold rule of Checks and its folded text; failed groups first; the counts of the anchor chips. The pipeline stage mapper (the state of a stage from its jobs, the order). The thread mapper (`isOwn`; replies visible up to three; the resolved fold; the place chip). The job row mapper. The existing memo tests of ADR 021 stay green and get cases for every new input of a model part.

**Smoothness.** The full criterion on both sizes, on the request window, and on the panel page when phase 11 is in `main`. A new section adds no mapper call per key press: compare `mapper.commentTyping` and `mapper.filterTyping` with the baseline. When a number is over the budget, find the cause with `sample` before a change of the design.

**Pictures.** All with `DEVHUB_PULL_REQUEST=1842`: the details in the panel; the request window (`DEVHUB_PULL_REQUEST_WINDOW=1`); the window with every file open (`DEVHUB_REVEAL_FILE='*'`); the find (`DEVHUB_FIND=<word>`); side by side (`DEVHUB_DIFF_LAYOUT=sideBySide`); a failed pipeline with the stage diagram; the conversation with two threads of different authors, which must be easy to tell apart.

**Documents.** `docs/features/pull-requests.md`.

### Phase 13. Simulators and the Run bar

**Branch** `ui/run-bar`. **After** phase 8. **Wiring** no. **Size** medium (about 30 source files).

**Goal.** The main button and the target are seen at once, rare settings are folded, the simulator list starts higher. The Run bar shows where the built branch stands and how far the run is.

**Skills.** `xcode-toolchain`.

**Folders.** `Features/Simulators/`, `Features/Build/` (views, mappers and models; in `BuildStore` only a read-only value for the current run step when it is missing), `Features/DeviceIdentity/`, `Features/Crashes/`, `Features/AppData/`.

**Do.**

1. `RunBar` as a compact card of two rows. Row 1: the target (icon, name, version; a click picks the target as today) · the profile (`SegmentedTabs`, `.track`) · Build & Run, solid, with its menu (Build, Build & Attach, Run Last Build, the same actions as today). Row 2, grey: "checkout · scheme · configuration · Fast" and "Options ▸".
2. Options (a new view with the prefix `RunBar`): checkout, scheme, configuration, the Xcode version, Fast, Clean install, the launch identity controls (ID, alias, Saved / New / Own) and the hint about the ID.
3. Next to the source badge of phase 8: `BranchPathView` in the style `.compact` for the checkout that is built (Local, remote, Request, CI).
4. While Build & Run works, a `FlowSteps` chain Build → Install → Launch → Attach shows the current step. After a failure the failed step is red. Attach is a step only when the run attaches.
5. A crash is one notice line with "Details"; the details open under the line; Show Stack, Open Report and Fix with AI stay.
6. `BuildIssuesList`: tokens, errors first.
7. `SimulatorsToolbar` on `ScreenToolbar`, directly over the list: counts · "with apps" · filter · "Remove Apps from All…".
8. A simulator row: a `StatusDot` that is live for a booted simulator, the name (`Typo.rowTitle`), the version (`Typo.meta`), one `StatusBadge` for the profile. The QA panel, the messaging panel, the identity panel and the app data panel: `SectionCard` and tokens.
9. The config actions of `simulators.runBar` and `simulators.row` stay in their places.

**Tests.** The run flow mapper (the step states for every build state; the failed step; with and without Attach). `RunBarMapper` (the summary line, the content of Options). The simulator row mapper. The crash notice mapper.

**Smoothness.** The bench. By hand: during a build the Run bar updates only its own chain; the simulator list does not redraw on every build line.

**Pictures.** `simulators`, at 640 pt, in window mode, during a build on the mock ports, with Options open (a preview when no switch opens it), with a pinned source. The simulator list starts above the middle of the panel.

**Documents.** `docs/features/simulators.md`, `device-identity.md`.

### Phase 14. View mode in Git

**Branch** `ui/branch-peek`. **After** phase 10. **Wiring** yes. **Size** medium (about 30 files). ADR 023 step 4 (D8).

**Goal.** Read the history, the files and the status of another branch without a switch.

**Skills.** `data-layer`.

**Folders.** `Sources/DevHubDomain/` (`GitChangesRepository`, `GitRepository`); `Sources/DevHubData/` (`ShellGitChangesRepository`, `GitLogQuery`, a parser for the branch facts); mocks and spies; in `Features/Git/` the new `BranchPeekStore.swift`, the new `Views/BranchPeek*.swift` and `Models/BranchPeek*.swift`, `GitView` (it shows the usual content or the view mode), and the eye action of the branch row mappers; the "View Another Branch…" item of the chip menu in `Shell/`; one palette command; the "View Branch" item of `PullRequestMenuItems`; a third key in `BranchStatusStore`; the wiring files.

**Do.**

1. The commits of any ref: the last 150 (`git log -n 150 <ref>`), the commits after the base (`git log <base>..<ref>`), and the mark "not pushed" (`git rev-list -n 150 <ref> --not --remotes=<remote>`). For a branch that exists only on the remote the ref is `<remote>/<branch>`.
2. The facts of a branch without a checkout: `git for-each-ref` for the head and the upstream, `git rev-list --left-right --count <ref>...<base>`.
3. `BranchPeekStore` and `BranchPeekView` as in ADR 023 D8: the banner, the status line and `BranchPathView` (`.full`; the Changes step is grey with "—" without a checkout), History in the two forms, the files and the diff of a commit, the request line, the read-only list of changed files when the branch has a worktree.
4. The actions of the view mode: "Build & Run…" (once), "Create Worktree", open the request, and "Make Active ▾" with its three cases. No action that changes the repository.
5. Exit: "Back to …", Esc, a change of the project, or when the viewed branch becomes the context branch.
6. A debug switch that opens the view mode for a picture.

**Tests.** An integration suite over `TemporaryGitRepository` (the commits of another ref, the range after the base, "not pushed"). Parser fixtures for the branch facts. `BranchPeekStoreTests` (enter, the two history forms, every exit). The mapper of the view mode (the "Make Active" cases; no changing action in the model). The spies of the new methods.

**Smoothness.** The bench. The history list is lazy; a commit diff uses the same diff view as Git.

**Pictures.** The view mode in the panel, at 640 pt and in window mode, for a branch with a worktree and for one without a checkout.

**Documents.** `docs/features/git.md`, `palette.md`; the skill `data-layer`.

### Phase 15. Watch `HEAD`

**Branch** `ui/head-watch`. **After** phase 8. **Wiring** yes. **Size** small (about 15 files). ADR 023 step 5 (D9).

**Goal.** A branch that changes outside DevHub (a terminal, Xcode, an AI session) shows in DevHub at once.

**Skills.** `data-layer`.

**Folders.** `Sources/DevHubDomain/` (the port `GitWatchRepository`); `Sources/DevHubData/` (`FileGitWatchRepository`); mocks and spies; `Features/BranchStatus/BranchStatusStore.swift`; `Shared/WorkContext.swift`; the highlight of the chip in `Shell/ContextChip*`; the wiring files.

**Do.**

1. `GitWatchRepository`: a stream of `HEAD` changes for a list of checkouts. The live one watches `HEAD` and `logs/HEAD` with a `DispatchSource`, like `ConfigWatcher`. The git folder of a worktree comes from the file `<worktree>/.git`. The file `index` is not watched.
2. `BranchStatusStore` reads the status of the changed checkout after a delay of 300 ms; the last change wins (`RefreshTask`). The delay comes from an injected clock.
3. When the branch of a checkout changed and DevHub did not run the switch: the chip lights up for a second, a toast says "<checkout> is now on <branch> (changed outside DevHub)" when the panel is visible, and `.branchesChanged` makes the Git tab read its lists again. The text of the commit box stays.
4. The watched list follows the worktree list.

**Tests.** `FileGitWatchRepository` over a `TemporaryDirectory` (a write to `HEAD` gives an event; the git folder of a worktree is found; a write to `index` gives none). `BranchStatusStoreTests` (ten quick changes give one read; a new branch gives the toast and the event; the same branch gives no toast; a switch made by DevHub gives no toast). The commit draft survives the event.

**Smoothness.** The bench. A rebase with many `HEAD` writes gives one read.

**Pictures.** The header after an outside switch with the toast (`DEVHUB_GIT_OPS` cannot do it; use `Scripts/run.sh` on a throwaway repository and `git switch` in a terminal).

**Documents.** `docs/features/git.md`; the skill `data-layer`; the gap list of `docs/STATUS.md` (decision 95 names the old problem).

### Phase 16. Launch source, AI tag, menu bar

**Branch** `ui/launch-source`. **After** phases 4, 5, 6, 13 and 15. **Wiring** yes. **Size** small (about 20 files). ADR 023 step 6 (D10, D2 decision 7).

**Goal.** The app says which branch runs on the simulator, which AI sessions belong to the active checkout, and where the project stands in the menu bar hint.

**Skills.** `panel-window`, `xcode-toolchain`.

**Folders.** `Sources/DevHubDomain/Models/LaunchRecord.swift`; `Features/Build/BuildStore*` (it fills the record); the chip mappers of `Features/Logs/` and `Features/Network/`; `Features/AI/` (the tag and the filter); `Shared/StatusItemHint.swift`, `Shell/StatusItemTitle.swift`; `Shared/SettingsStore.swift` and one row in `Features/Settings/`; the wiring files.

**Do.**

1. `LaunchRecord` gets `sourceBranch`, `sourceHead` and `sourcePath`, optional, so that old saved records still decode. `BuildStore` fills them at build time.
2. The stream chip of Logs and the simulator chip of Network show "build of <branch> @ <hash>" and the age.
3. AI: sessions of the active checkout get the tag "active"; a filter "This checkout".
4. The hover hint of the menu bar icon has the line "<project> · <branch> · N changed".
5. A setting "Show the branch in the menu bar title", off by default. When it is on, the title shows the branch, cut in the middle when it is long.

**Tests.** The codec of `LaunchRecord` with old data. `BuildStoreTests` (the record has the source of a context build, of a pinned build and of a row build). The chip mappers (no assertion on the age text). The AI row mapper and the store filter. `StatusItemHint` and `StatusItemTitle` (setting off, setting on, a long name).

**Smoothness.** The bench.

**Pictures.** `logs` with a stream chip; `ai`; `settings` with the new row. The menu bar hint and title are checked with `Scripts/run.sh`.

**Documents.** `docs/features/logs.md`, `network.md`, `ai.md`, `settings.md`; the skill `panel-window`.

### Phase 17. Diff view on AppKit

**Branch** `perf/diff-appkit`. **After** phases 10 and 12. **Wiring** no. **Size** large.

**Goal.** No long step when a large diff comes on screen, less memory, and text of a diff that can be selected and copied.

This phase replaces decisions 79 and 80 of `docs/STATUS.md`, so it starts with its own ADR (the next free number) and the owner's answer to one question: a double click on a diff line opens the file today; in text that can be selected, a double click usually selects a word.

What the rendering research found, as the starting point:

- A spike drew a diff as one AppKit view per part of a file, with ready pictures of 512 pt strips near the visible part. The longest step fell from 306–2,276 ms to 34–55 ms, and the start memory fell 2 to 8 times.
- The spike was slower in a usual fast scroll step (17–22 ms against 6–11 ms), because it drew every strip on the main thread in a simple way. A cache of the Core Text lines and drawing off the main thread should fix that; the spike did not prove it.
- A plain `draw(_:)` view was slower than SwiftUI in every step. The speed comes from the ready strip pictures.

Steps: a pure policy for line heights and hit testing, with tests; the line cache and drawing off the main thread; side by side, the comment button on hover, scroll to a line ("Show in diff", the find), selection and copy, VoiceOver; then the four places that use `DiffView` move to the new view, and `DiffViewportGate`, the 24-line chunks and the 1,500-line limit go.

**Done when**, on both bench sizes: `over50ms` is 0 and `p95Ms` is 16.7 or less for `slow40pt` and `fast450pt`; the key blocks stay in budget; the end memory is lower than before.

### Phase 18. Clean-up

**Branch** `ui/cleanup`. **After** phases 9 to 16. **Wiring** no. **Size** small.

**Goal.** Nothing of the old look is left without a user.

**Do.** Remove the blocks and styles of `DevHubUI` that no screen uses any more (`ToolbarBar` when the last screen left it, old header styles). Make `docs/SPEC.md`, `docs/ARCHITECTURE.md`, `AGENTS.md` (the UI rules) and the skill `ui-components` match the code. Set ADR 022 and ADR 023 to "done". Take one full set of pictures of every screen at the three sizes and compare it with the audit list of ADR 022.

**Tests.** Tests of removed blocks go with them. Everything else stays green.

**Smoothness.** The bench, as the last number of the redesign in the log below.

## 4. Smoothness log

The orchestrator adds one row per phase and bench size after its squash, from the report of the phase. Times are in ms. The last column holds the result of a check by hand for a phase that touches a long list.

| Phase | Commit | Size | Key `p95Ms` (comment / filter) | Scroll `p50Ms` (slow / fast) | Scroll `maxMs` (slow / fast) | `over50ms` (slow / fast) | End memory, MB | By hand |
|---|---|---|---|---|---|---|---|---|

## 5. Put off

Not part of this plan, and a task of its own after the redesign:

- Logs, the Output panel and Git History build their row models again on every update (rendering research, 2026-12-04): Logs filters up to 5,000 lines and makes their models on every batch, an open Output entry lays out its whole text again on every batch, History and Reflog build every commit model in `body`. The fix is to keep the models in the store, and then to try a list with cell reuse for Logs and a text view for a long output. It is not in ADR 021 and not in ADR 022. Until then a redesign phase must not make these screens slower.
- A bench for screens other than the request screen.
- "Compare with the context branch" in the view mode of Git (ADR 023).
