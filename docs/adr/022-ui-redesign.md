# ADR 022. UI redesign

Date: 2026-12-05. Status: accepted, not started. The phases and their briefs are in `docs/ui-redesign-plan.md`.

## Context

An audit of every screen (2026-12-04, mock data, panel 720 × 820) found the same problems on most screens:

1. The service bars take almost half of the panel: usage strip 64 pt, header 58, tabs 42, toolbar 60 to 150, operations 62, footer 38. On Pull Requests about 480 pt of 820 are left for the list. On Simulators the list starts at 620 pt.
2. Only the selected tab shows its title. The icons of Git, Pull Requests and Worktrees look almost the same. Every tab moves when the selection changes.
3. There is no type scale: a row title is 12 pt, the second line 10 pt, tags 10 pt. Section headers look like plain text, and there are three header styles.
4. A row has up to 8 coloured tags of the same weight, the Git header has 12 in three rows. The eye does not find the main state.
5. Four things are solid blue: the tab, the sub-tab, the filter segment and the main button. Navigation, filter and action look the same.
6. The search field is far from the list it filters: 4 rows of controls between them on Network, the Home field sits in the middle of the scroll.
7. In a wide window everything stretches: an action tile is 400 pt wide, the Run button is about 1,300 pt away from the script name.
8. Toolbars and action rows have icon buttons without a label (9 in the Git action row).
9. An empty state has a 26 pt bold title next to lists with 10 to 12 pt text.
10. Details open inside the row (Pull Requests, Tickets). They get an indent and a grey background, and the title leaves the screen on scroll.

An experiment on a local branch rebuilt the look of every screen in ten work packages, with no change of function and no tests. The owner looked at it and decided (2026-12-04): the new UI is "fresher and more structured", and it goes into `main`.

Three facts from the experiment shape this ADR:

- The experiment is a sample of the look, not code to copy. It has no tests, it skipped checks, and two parallel packages created the same file (`ModelStatusBadge.swift`) in two folders.
- The new details page of a pull request is not smooth in the experiment.
- The rendering research (2026-12-04) measured the request window: the main cost is that the model of the whole screen is built again on every change (100 to 230 ms of the main thread for one key press on a large request). ADR 021 fixes that first. The second cost is the number of views per diff line; a diff view on AppKit removes it and comes after the redesign of the request screen.

The owner also asked where "I am now" (which checkout and branch each tab shows). That part is ADR 023.

## Decisions

### D1. Process

1. The new UI is built from zero in `main`, by the normal process of the project (`AGENTS.md`, Git): one phase is one feature on its own branch from `main`, with tests, documents and one squash commit.
2. The experiment branch is only a sample of what to build and how it looks. Its code is not copied as is. It stays local and is never pushed.
3. A phase does not change what the app does, unless its brief says so. The phases of ADR 023 change behaviour; the screen phases change the look and the place of things.
4. Smoothness is an acceptance criterion of every phase (D14).
5. A half-done screen is not reachable from the UI: a phase ships a whole screen or nothing.
6. Where the audit gave two variants, the owner saw variant A, and variant A is the decision: tabs stay in a row on top; scripts are a grid of cards; request details are a page; the details are one scroll of section cards; in Git Changes the files are on top and the commit box is at the bottom; the Run bar is a compact card with Options.

### D2. Information hierarchy

Every screen has three levels, from top to bottom:

1. Context (where am I): the header and the tabs. Quiet, no solid colour.
2. List control: one toolbar row directly over the list.
3. Content: rows or cards. This is the only place for state colour.

A row has one title line (13 pt semibold), one line of facts (grey text), one main status, and at most two "needs attention" tags. Every other fact is plain grey text without a capsule.

Only the main action of a screen has the solid accent colour (Commit, Build & Run, Approve, Merge). Navigation and filters are soft.

### D3. Tokens

All sizes come from tokens in `DevHubUI`. A view has no number for a font, a gap, a radius or an animation.

| Token type | Values |
|---|---|
| `Space` | step 4 pt: `xs` 4, `s` 8, `m` 12, `l` 16, `xl` 24; `gutter` 14 (the side padding of a screen, as today); `contentMaxWidth` 880; `readingMaxWidth` 680 |
| `Radius` | `card` 12, `control` 7, `small` 6, `bubble` 12 |
| `Motion` | `fast` = snappy 0.15 s, `standard` = snappy 0.22 s |
| `Theme` (new) | `subtle` (primary 4 %), `accentSoft` (accent 10 %), `divider` |

Type scale (`Typo`):

| Token | Size | Use |
|---|---|---|
| `display` | 20 semibold | title of request details |
| `title` | 15 semibold | title of a section card, title of an empty state |
| `rowTitle` | 13 semibold | row title |
| `body` | 13 regular, line spacing +3 | description, comments |
| `meta` | 11 regular, grey | second line, facts, time |
| `micro` | 10 semibold | tags, counts, tab labels |
| `mono` | 11 monospaced | paths, hashes, commands |

Text to read is never under 11 pt. 10 pt is for tags and counts only.

### D4. Rows, cards and detail pages

- Rows on a white background with dividers are for a list of equal things (branches, worktrees, requests, tickets, simulators, events). Hover is a rounded highlight inside the row (radius 8, 6 pt from the edges). The row does not change its size on hover.
- A card is for a summary or a control block (the Git header, the Run bar, a section of request details, the disk card). No card inside a card.
- The details of a row open as a page, not inside the row. In the narrow panel the page takes the place of the list, with a "‹ back" row and Esc. In a wide window the details are a pane on the right (Pull Requests has it already).
- A details page has a header that stays in place (it is outside the scroll view), and under it a row of anchor chips ("Overview · Conversation 2 · Checks · Files 7"). A click scrolls to the section.

### D5. Search

Two searches, two roles, two fixed places:

- Global: the ⌘K palette. The header has a field-like button "Search or run… ⌘K", always in the same place.
- Local filter: always the last element of the toolbar row that stands directly over the list. No other block is between the field and the list. The prompt always starts with "Filter". The field is 220 pt wide and shrinks to 140 pt in a narrow panel. ⌘F and Esc work as today.

When a screen has a control block on top (the Git header, the Run bar, the mock server), the filter is under that block, in the row of the list. On Home the filter is in the header of "Actions & scripts", and the tiles and scripts follow directly.

### D6. Navigation

- Tabs: one row on top. Every tab always shows its icon and its title (the icon over a 10 pt title). All tabs have the same width, so nothing moves on a change. The selected tab has a soft accent plate (`accentSoft`) and accent text; the plate slides to the new tab. When the titles do not fit at the minimum width, all titles hide at once.
- Git, Pull Requests and Worktrees get icons of different shapes.
- Live marks on tabs: the review count on Pull Requests, a dot on Git when the active checkout has local changes (ADR 023), a pulse on Simulators while a build runs, a dot on Logs while a stream runs.
- Three levels look different: tabs (plate), sub-tabs of Utils and the sections of Git (underline), filter segments such as "Mine / To review" (a grey track with a white thumb).
- Usage moves from its own strip into the header as a chip ("35 % · 18 % · 32 %" with a thin bar of the fullest limit). A click opens the details of today. The setting "Show usage strip" hides the chip. This saves 64 pt of height.
- The footer is 28 pt high: status on the left, Output and Quit on the right.
- A tab change fades (0.15 s). The palette appears with a scale from 0.97 to 1 and a fade.

### D7. Shared blocks

New blocks in `DevHubUI`. The phase "Foundation" builds all of them, so that no screen phase needs a shared block of its own.

| Block | What it is |
|---|---|
| `ScreenToolbar` | the toolbar of a screen: one row 44 pt high; scope and filters on the left; count, filter field and refresh on the right; an optional second row for action buttons, and then the filter field is in the lower row |
| `SegmentedTabs` | sub-tabs (`.underline`) and filter segments (`.track`); titles are never cut; a row that does not fit scrolls sideways |
| `SectionCard` | a card for one section with a title, an icon, a count, a trailing slot, and an optional fold |
| `StatusBadge` | the one main status of a row: a capsule with an icon; can pulse while live; it also takes a `TagModel`, so no feature needs its own wrapper |
| `CountBadge`, `KeyCap` | a count in a grey plate; a key plate ("⌘K") |
| `ProgressRing` | the CI ring of a request row (passed of total) |
| `FlowSteps` | a chain of steps (D10) |
| `Avatar` | a circle with initials; the colour comes from the name by a stable hash |
| `CommentBubble`, `CommentThread` | the conversation feed (D9) |
| `SkeletonRows`, `EmptyStateView` | loading and empty states (D8) |
| `BackBar` | the "‹ back" row of a details page (D4), one look for requests and tickets |
| `CommandField` | the "Search or run… ⌘K" button of the header |
| `AccentButtonStyle` | the solid main action |
| `contentColumn(maxWidth:)` | limits the width and centres the content (D12) |

Existing blocks keep their signatures and get the new look: `RowContainer` (rounded hover), `PanelCard` (radius 12, softer shadow), `SectionHeader` and `ListSectionHeader` (one style: 12 pt semibold, grey, normal case, the count in a grey plate), `Tag` and `PlainTag` (11 pt), `ListState` (skeleton rows and the compact empty state), `SearchField` (28 pt high, radius 7), `StatusDot` (can pulse).

A new helper view inside a feature folder has the feature name as a prefix (`GitSectionBar`, `WorktreeStatusBadge`, `PullRequestStatusColumn`). Two phases that run at the same time can then never create a file with the same name.

### D8. Status, tags, empty and loading states

- Status colours have one meaning everywhere: green is fine; red is an error; orange needs your action; blue is current or running now; purple is merged; grey is neutral.
- A row has one `StatusBadge` and at most two attention tags (`Tag`). Facts are `PlainTag` or grey text.
- "Not read yet" and "none" look different (ADR 023): a value that was not read is grey with "…".
- Empty state: icon 28, title 15 semibold, one line of text, one button, placed at one third of the height.
- Loading: the first load shows grey placeholder rows. A refresh over old data shows a thin progress line under the toolbar, and the list stays in place.
- Notices (crash, config problems) have one style: `NoticeBar`.

### D9. Conversation as a feed

Used in request details, in the threads inside a diff, and in ticket comments.

- Every comment has an avatar, a line "author · time", and a bubble. Own comments have the soft accent background.
- A thread has a header chip with the place (`file:line`, a click shows it in the diff), a vertical line on the avatar axis, and a footer with the reply field and a labelled Resolve button.
- Replies are visible at once when there are three or fewer; else "Show N replies".
- The paragraphs of one comment are 6 pt apart, threads are 16 pt apart, so the end of a comment is clear.
- A resolved thread folds into one line with a check mark.

### D10. Step diagrams

The owner likes the step diagrams, so `FlowSteps` is a main block of the new UI. A diagram is a chain of circles with a state, a title and a short detail; the current step stands out; a click on a step opens the place where that step is done. When the width is short, the labels hide and the circles stay.

Step states: `done`, `current`, `attention`, `failed`, `idle`, and "not read yet" (grey with "…").

| Diagram | Where | Steps |
|---|---|---|
| Branch path | Home summary, Git header, the view mode of Git | Changes → Push → Request → Checks → Review → Merge |
| Branch status, compact | Run bar | Local → remote → Request → CI, for the checkout that is built |
| Branch marks | context chip in the header | the same steps as three or four marks without labels |
| Build & Run progress | Run bar while a run works | Build → Install → Launch → Attach; the failed step is red |
| Pipeline stages | Checks card of request details | the stages in pipeline order; a click scrolls to the jobs of the stage |

All branch diagrams come from one model and one mapper (ADR 023), so the same state has the same colour and the same word everywhere.

A phase may use `FlowSteps` for another process when the steps are real and already known to a store. Candidates: the phases of a self-update (fetch, build, install, reopen), the life of a new worktree (create, bootstrap, ready). They are not required.

### D11. Animations

Allowed, because they are cheap:

- the plate of the selected tab slides (one `matchedGeometryEffect` element);
- a details page moves in from the right, 0.22 s, offset and opacity;
- a section and an inline confirmation open in 0.18 s, as today;
- counts change with `.contentTransition(.numericText())`;
- live icons (CI runs, a build runs) pulse with `.symbolEffect(.pulse)`, only where there are few of them;
- hover changes colour and opacity only.

Forbidden:

- a row that changes its layout on hover;
- blur, material or shadow on the rows of a long list;
- `matchedGeometryEffect` inside a `LazyVStack`;
- an implicit `.animation` on a whole list;
- an animation of every row when it appears;
- an implicit `.animation(_:value:)` on a container that holds diffs or a long list. A page transition starts with `withAnimation` at the click and moves only the offset and the opacity of the whole page; what loads inside the page later appears without an animation.

### D12. Wide window

- The content of a screen is at most 880 pt wide and centred. Text to read (description, comments) is at most 680 pt wide. Diffs and logs use the full width.
- Home is the exception: it may use the full width of the window. Its grids get more columns as the window grows.
- The panel sizes stay: 720 × 820 by default, minimum 640 × 560. Every screen is checked at 640, at 720 and in a wide window.

### D13. What changes per screen

| Screen | Change |
|---|---|
| Shell | Header: project and context chip (ADR 023) · "Search or run… ⌘K" · usage chip · bell · pin · settings. No usage strip. Tabs as in D6. Footer 28 pt. Palette: groups with headers, "Recent" on top, one-line rows, matched letters in accent, a key row at the bottom |
| Home | A summary header in place of the project card: name, path, the branch path, the icons Finder / Xcode / Terminal / host, Keep awake as a chip. Today: one-line rows, a few, then "Show all". "Actions & scripts": the filter in the block header, compact action tiles, scripts as a grid of cards with Run next to the name; inputs and the result open inside the card. Recent: 3 rows and "Show All". Full width (D12) |
| Custom tabs | `ScreenToolbar`, the shared inputs row, the same card grid as the scripts |
| Pull Requests, list | One toolbar row. Row: author avatar, title, and a state column of fixed width (CI ring, review mark, open threads, age) that stands at the same place in every row; a grey facts line; at most two attention tags. "New since the last visit" is an accent stripe on the left. Details open as a page (D4) |
| Pull Requests, details and window | A header that stays, anchor chips, then section cards in one scroll: Needs attention → Description → Review (people with avatars) → Conversation (D9) → Checks → Files. Checks: the pipeline stages as a diagram; folded to "12 passed · 9 m" when all is green; failed jobs first. Files: the controls are in the card header; diffs use the full width. The main action (Approve or Merge) is solid |
| Git | Header: branch name and hash, the branch path in place of the tag rows, one grey facts line. Action row: Fetch, Pull, Push, Rebase always with a label, the rest in "More ▾", the `git.pills` buttons stay. Sections as underline sub-tabs with counts and the filter in the same row. Changes: files on top, the commit box fixed at the bottom. Rows: one status and grey facts. The History toolbar no longer goes past the panel edge |
| Simulators, Run bar | A compact card. Row 1: target · profile · Build & Run (solid, with its menu). Row 2, grey: checkout · scheme · configuration and "Options ▸" (checkout, scheme, configuration, Xcode, Fast, Clean install, identity). The branch status and the Build & Run progress as diagrams. A crash is one notice line with "Details". The simulator list starts above the middle of the panel |
| Worktrees | One toolbar row. A row of three lines: name and status · path and hash · last commit. At least six rows fit in the panel |
| AI | New segments, one toolbar row |
| Notifications | An icon of the event kind in place of the dot; time and place in one column on the right |
| Logs | Row 1: stream chips. Row 2: process · subsystem · Start · level (a menu) · count · filter · Pause · Copy · Clear |
| Network | Row 1 "Mock server": device · mode · set · Rules · Apply & Relaunch · server state. Row 2, directly over the list: All / Failed / Slow · count · filter · Pause · Clear. Columns of a request row are aligned |
| Utils, Tickets, Disk, video | Sub-tabs with underline. The filter moves to the row over the list of each tool. The tool card (tracker CLI, video engine) is a green chip when all is fine and a full card only on a problem. Ticket details are a page; comments are bubbles |
| Settings | The shared header and card style, width up to 680 pt, anchor chips of the sections on top |

Every action, menu, hover hint, shortcut and `DEVHUB_*` switch keeps working.

### D14. Smoothness

The criterion: on a large pull request one key press and one scroll step take no more than about 16 ms of the main thread (one frame at 60 Hz is 16.7 ms).

**How to measure.** With the bench switches that ADR 021 brings into `main` (Debug builds only):

- `DEVHUB_BENCH_PR=<files>x<lines>` gives the mock request a synthetic diff.
- `DEVHUB_SCROLL_BENCH=<json path>` opens every file of the request window, scrolls it in 250 slow steps (40 pt) and 200 fast steps (450 pt), types into the comment box and into the file filter through the real text fields, toggles a CI section ten times, writes the result and quits the app. `DEVHUB_BENCH_SETTLE=<seconds>` changes the wait before the run (default 5).

```sh
APP="$PWD/$(Scripts/build.sh | tail -1)"
DEVHUB_PORTS=mock DEVHUB_OPEN_PANEL=1 DEVHUB_PULL_REQUEST=1842 DEVHUB_PULL_REQUEST_WINDOW=1 \
DEVHUB_REVEAL_FILE='*' DEVHUB_BENCH_PR=54x300 \
DEVHUB_SCROLL_BENCH=/path/outside/the/repository/54x300.json "$APP/Contents/MacOS/DevHub"
```

The result file has one block per action: `slow40pt`, `fast450pt`, `commentKeystroke`, `filterKeystroke`, `sectionToggle`. A block holds `steps`, `meanMs`, `p50Ms`, `p95Ms`, `maxMs`, `over8ms`, `over16ms`, `over50ms`. The `mapper.*` blocks hold the number of mapper calls and the time of one call. The file also holds the memory and the view count at the start and at the end. These names were read from the bench code before ADR 021 was merged. When ADR 021 or the `build-and-run` skill says something else, they win.

Two sizes are measured: `54x300` (many files) and `8x1500` (long files). Each is run twice, and the better run counts. The time is main thread work; GPU work is not in it. The scroll is done by code, not by a trackpad. Nobody uses the Mac during a run, and no other build runs.

The budget holds for an optimized build with the debug switches compiled in; ADR 021 says how to make it. A Debug build is three to five times slower and is good only for a comparison of before and after.

**What a phase must show.**

1. Key presses and clicks: `p95Ms` of `commentKeystroke`, `filterKeystroke` and `sectionToggle` is 16.7 or less, for both sizes.
2. A usual scroll step: `p50Ms` of `slow40pt` and `fast450pt` is 16.7 or less, for both sizes.
3. No regress: `p95Ms`, `over16ms`, `over50ms`, `maxMs`, the mapper calls, the end memory and the end view count are not worse than the baseline. The baseline is the same run on `main` at the commit where the phase branch starts. A difference of 1 to 2 ms, or of 2 steps, is noise.
4. The long steps that happen while the diff of a whole file is built (0.1 to 2.3 s today) are not the fault of a redesign phase, but no phase may make them longer or more frequent. The diff view on AppKit removes them (phase 17).

This reading of "about 16 ms" was confirmed on 2026-12-05: the 95th percentile for a key press, the median for a scroll step, and "not worse than the baseline" for the long steps until phase 17. Phase 17 stays after phase 12.

A phase that does not touch the request screen still runs the bench: the shared blocks (`RowContainer`, `Tag`, hover) are inside the request window. Such a phase shows point 3 against its baseline.

**Until phase 12 (owner decision, 2026-12-05).** After ADR 021 a key press in the request window still takes 36–38 ms of the main thread on `54x300` and 64–66 ms on `8x1500`. The rest is the SwiftUI layout of the open diffs, which only phase 12 (the request screen) and phase 17 (the diff view on AppKit) can change. So phases 1 to 11 pass on point 3 alone: nothing is slower than the baseline. Points 1 and 2 are numbers in their report, not a pass or fail. Phase 11 still meets the budget for its own new page (`pageOpen`, `pageClose`). From phase 12 on, points 1 to 3 hold in full.

Only the request screen has a bench, and no other screen gets one now. A phase that touches a long list (Logs, the Output panel) checks it by hand against `main` and writes what it saw into the smoothness log of the plan.

The bench measures the request window today. The phase that builds the details page in the panel extends the bench to that page, because that page is the one that was not smooth in the experiment.

**Put off (owner decision, 2026-12-05).** Building bench apps and running the bench took much of the time of every phase. The owner put the bench runs, the 16.7 ms budget of phase 12 and phase 17 into a performance stage after phase 18, which starts only when the owner confirms it. Until then every phase follows the rules below, and its report says which work runs off the main actor.

**Rules that keep a screen smooth.**

- A big screen does not build its whole model in `body`. The model of a part is kept and built again only when its inputs change (the pattern of ADR 021).
- A draft (comment, reply, filter text) is local state of the field or reaches the store with a delay. A key press does not rebuild a list.
- A row reads only the data it shows. A file row does not depend on the CI state.
- Long lists stay in `LazyVStack`. A card, a background shape, a border or a shadow never wraps a whole long list or a set of diffs: the card is the header, and the list is under it.
- The header of a details page is outside the scroll view.
- The animation rules of D11.

**Known suspects on the details page of the experiment** (seen in its code, not measured): the Files section puts every file and every diff inside one card with a background, a border and a shadow; the page builds the details model in the view; the page container has an implicit animation tied to the open request; the list under the page is built again on "back". The phase starts with the bench and `sample`, not with these guesses.

### D15. Phases

`docs/ui-redesign-plan.md` holds the order, the dependencies and one brief per phase. In short:

| # | Phase | After |
|---|---|---|
| 0 | ADR 021: recompute in the request window, the bench switches (another session) | — |
| 1 | Foundation: tokens and shared blocks in `DevHubUI` | 0 |
| 1a | AI launch block in `DevHubUI` (ADR 025) | 1 |
| 2 | Shell: header, tabs, footer, palette, usage chip | 1, ADR 024 |
| 3 | Branch status source (ADR 023 step 1) | 1 |
| 3a | AI launch core (ADR 025) | 1a, 3 |
| 4 | Worktrees, AI, Notifications | 1 |
| 5 | Logs and Network | 1 |
| 6 | Utils, Tickets, Disk, Settings | 1 |
| 7 | Work context and the header chip (ADR 023 step 2) | 2, 3, 3a, 4 |
| 8 | Build source: Context and Pinned (ADR 023 step 3) | 7 |
| 9 | Home, scripts, custom tabs | 7 |
| 10 | Git | 7 |
| 11 | Pull Requests: list and the details page | 7 |
| 11b | Pull Requests: the Flow and Board views of the list | 11 |
| 12 | Pull Requests: details and the request window | 7 |
| 13 | Simulators and the Run bar | 8 |
| 14 | View mode in Git (ADR 023 step 4) | 10 |
| 15 | Watch `HEAD`, toast (ADR 023 step 5) | 8 |
| 16 | Launch source, AI tag, menu bar (ADR 023 step 6) | 4, 5, 6, 13, 15 |
| 16a | AI launch: later touchpoints and Settings (ADR 025) | 16 |
| 17 | Diff view on AppKit, with its own ADR (performance stage, when the owner confirms) | 18 |
| 18 | Clean-up: old blocks without a user, `docs/SPEC.md` | 9 to 16a, 19 |
| 19 | Notch island (ADR 026) | 13, 16, 16a |
| 19a | Notch island: AI sessions (ADR 026) | 19, live state of AI sessions |

Phases 2 to 6 can run at the same time. Phases 8 to 12 can run at the same time. Phases 13 and 14 can run at the same time. Phases 17 and 18 can run at the same time.

## What does not change

- SwiftUI stays the base of every screen. No web view, no Metal, no third-party library.
- The light scheme, `Theme` and `Tint` as the only source of colour, hover hints, inline confirmation, no alerts and no sheets.
- The panel sizes and the two window modes.
- The module layers and the row model and mapper pattern.
- The config schema of `.devhub/`. Placements (`git.pills`, `simulators.runBar`, `pullRequests.row` and the others) stay where they are.

## Rejected

- Merge the experiment branch. It has no tests, it skipped checks, and it changed about 260 source files in one line of work that nobody can review.
- A vertical tab bar on the left in window mode. It saves height but needs two layouts of the shell.
- Tabs inside request details (Overview / Conversation / Checks / Files). "Show in diff", `DEVHUB_REVEAL_FILE` and the find would have to switch the tab.
- Keep the details inside the row with a card frame. The title still leaves the screen on scroll.
- The Run bar fixed at the bottom of the tab.
- A web view for the request screen (rendering research): a separate process, a bridge for every action, and untrusted text in HTML.

## Answered questions

Answered on 2026-12-05 by the orchestrator session, to which the owner gave the technical questions of this plan.

1. The reading of the smoothness criterion in D14 stays, and so does the order of phases 12 and 17.
2. No bench for other lists now. A phase that touches a long list checks it by hand (D14).
3. The rendering research also lists Logs, the Output panel and Git History: their row models are built again on every update. This is a task of its own after the redesign. It is not part of ADR 021 and not part of this ADR. The redesign phases must only not make these screens slower.
4. The command line (ADR 024) is merged into `main` before phase 2. After that the palette and the header belong to phase 2: it builds on top of the command line and keeps its `>` prefix.

## Step log

| Commit | What it did |
|---|---|
| `46cd36e` | Phase 1, Foundation: the tokens `Space`, `Radius`, `Typo`, `Motion` and the new `Theme` colours, the new shared blocks of `DevHubUI` (`ScreenToolbar`, `SegmentedTabs`, `SectionCard`, `StatusBadge`, `FlowSteps`, `Avatar`, `CommentBubble`, `CommentThread`, `SkeletonRows`, `EmptyStateView`, `BackBar`, `CommandField`, `AccentButtonStyle` and more), the new look of the existing blocks, `Scripts/snapshot.sh`, `DEVHUB_PANEL_SIZE`, `.gitattributes`. Bench: not slower than the baseline. |
| `fbe68e4` | Phase 1a: the AI launch button block of ADR 025 in `DevHubUI`. |
| `a88b1b7` | Phase 4: Worktrees, AI and Notifications on the blocks of phase 1 (one status badge per worktree row, hover buttons as an overlay, the test result panel, AI sessions, notification rows). Bench: not slower than the baseline. |
| `d5761c4` | Phase 3: the branch status source of ADR 023 step 1. |
| `8df32f6` | Phase 2: the header with the command field and the usage chip, tabs with marks on a moving plate, the 28 pt footer, the palette with groups and recent commands; decision 99. Bench put off. |
| `2a82083` | Phase 6: Utils sub-tabs and one tool catalog, Tickets with a details page, Compress Video and Disk rows, Settings as cards with anchor chips; decision 103. Bench put off. |
| `3b6a515` | Phase 5: Logs and Network on the blocks of phase 1; the Logs toolbar folds into two rows instead of widening the screen. Bench put off. |
| `6e309ff` | Phase 3a: the AI launch core of ADR 025. |
| `2112a85` | Phase 7: the work context and the header chip of ADR 023 step 2. |
| `036e57a` | Phase 12: PR details in the panel and the request window: the fixed header, anchor chips, Needs attention, section cards, threads on the shared comment blocks, folded checks, the AI touchpoints for threads and failed jobs. Bench put off. |
| `d9a12f1` | Phase 8: the build source of ADR 023 step 3 in the Run bar and the Worktrees rows. Bench put off. |
| `2b7a118` | Phase 9: the new Home (notice bar, project card with the branch flow, Today, action tiles with columns from a minimum width, script cards with forms) and custom tabs on the same cards. Bench put off. |
| `3e2a563` | Phase 11: the PR list toolbar in one row, rows with at most two attention tags, the state column with loaded, loading and failed cells, the details page with a back bar. Bench put off. |
| `829cf13` | Fixes after phases 11 and 12: the Needs attention line stacks below a 660 pt column, one find bar for the page and the pane, exact hints of the list styles. |
| `3ebfb83` | Phase 10: the Git header with the branch flow and a details line per step, labelled actions, the conflict banner with the AI launch, underline sections, Changes with the commit box at the bottom, and the Mine view of branches. Bench put off. |
