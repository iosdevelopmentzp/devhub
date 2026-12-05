# ADR 021. The review screen without full rebuilds

Date: 2026-12-05. Status: accepted, done (see the step log).

## Context

A render research of the pull request screen (2026-12, on an experiment branch that is not on `main`) measured the request window with a synthetic request of 54 files with 300 changed lines each, and of 8 files with 1500 lines. A key press in the comment box took 117–121 ms of the main thread on 54 × 300 and 227 ms on 8 × 1500. The cause was not the drawing of the diff:

- `PullRequestWindowView.body` and `PullRequestsView` called `PullRequestDetailsMapper.model(...)` in `body`. The mapper built the whole screen: every file, every line of every open diff (line numbers, pairs of changed lines and their changed words, syntax tokens, find marks), every thread with its Markdown, the CI part.
- `body` read about 50 fields of `PullRequestDetailStore` through `review(of:)`. A change of any of them ran `body` again, and the mapper built everything from the start: each letter of the comment draft (`commentDrafts`), each letter of the file filter, a section that opens or closes, a viewed mark, a CI update.
- After the mapper, SwiftUI compared the new row models with the old ones line by line, and laid out the content again.

The task: a key press in a comment at most 16 ms of the main thread on a large request, scroll not worse than before, the look and the behaviour unchanged.

## Decisions

### D1. The analysis of a diff is a Domain value, made once and off the main actor

1. `DiffAnalysis` (Domain) holds what the row mapper needs from a diff and what does not change with the screen state: the line numbers, the changed word ranges of each paired line, the language and the syntax tokens. `DiffAnalysisPolicy.analysis(of:language:)` makes it; `AnalyzedFileDiff` is a file with its analysis.
2. `PullRequestDetailStore` analyses the files it has not analysed yet before it sets `details` and `diffs`: on load, on refresh and when a whole file is read. The work runs in `@concurrent` functions of `PullRequestDetailsMemo`, so the main actor only stores the result.
3. `DiffMapper.model(for:analysis:isColored:)` only builds the rows from the analysis. `DiffMapper.model(for:language:)` stays for the Git tab and builds the analysis inline.

### D2. One memo per request keeps the built models

1. `PullRequestDetailsMemo` (Presentation, `@MainActor`) is owned by `PullRequestDetailStore`, one per request, outside observation, and reaches the mappers through `PullRequestReviewState.memo`. It keeps the analyses, the diff model of each file without find marks, the model with the find marks of the current query, the whole-file expansions, the find matches and the Markdown of thread and description texts (at most 512, then it starts again).
2. A cached value is used only when its inputs are equal: the `GitDiff` of the file, the language, and the find state of that file (the current match counts only in its own file). An equal `GitDiff` with the same storage compares in constant time.
3. The mapper still runs in `body`, but it returns the same arrays. SwiftUI then compares a file row model by the storage of its line array instead of line by line.
4. A project change drops every memo. Two memos are equal only when they are the same object, so `PullRequestReviewState` stays `Equatable`.

### D3. Drafts are the state of their field

1. The comment box and the line comment box keep the text in `@State`. The store gets the text when it is sent, and when the box goes away (`onDisappear`), so a draft stays per request and per line until DevHub quits. The reply field of a thread kept its text in `@State` already.
2. The comment box carries `.id(requestID)`, so the panel does not show the draft of one request in another one.
3. A line comment draft is saved only to the line it was written for (`setLineCommentText(_:path:lineID:of:)`).
4. `canSend` is a function of the text in `PullRequestCommentBoxModel` and `LineComposerModel`, not a stored flag.

### D4. File rows compare their model, not their closures

1. `PullRequestFileRow` and `PullRequestFileSidebarRow` are `Equatable` and are shown with `.equatable()`. They compare the row model, the width flag (file row) or the selection (sidebar row), and the request in `PullRequestDetailActions.request`. The closures are left out; the request is there so a row that moved to another request takes the new closures.
2. The body of `PullRequestFileRow` is a `VStack(alignment: .leading, spacing: 0)`, not a `Section`. A `Section` inside the stack gave the header and the diff as two children with no spacing; wrapped in `EquatableView` it became one view with the default spacing of 8 pt.
3. The file filter text is local state of `PullRequestFileSidebar`. `PullRequestFileSidebarMapper.model(for:)` lists every file once, `filtered(_:query:)` filters the rows.

### D5. A text field does not resize the scroll content on each key press

`StableHeight` (DevHubUI) shows its content in an overlay of a clear block that has the measured height of the content. The size of the parent does not depend on the content until the height changes, so a key press in the comment box, a reply field or a line comment box does not lay out the whole scroll content again. The comment box, the line comment box and the reply field of a thread use it.

### D6. The pane of the request window keeps its plain layout

1. The right pane of the request window (find bar, scroll view, operations strip) has no flexible frame. Two layouts that keep the `HStack` from measuring the pane at zero and at infinite width made a key press cheaper, but made the fast scroll worse, so both were dropped (numbers in "Tried and dropped").
2. The root of the window fills the window (`maxWidth` and `maxHeight` are `.infinity`) and the sidebar fills the height, so their size does not depend on their content.

## Measurements

How: an optimized build (`-configuration Release` with `-DDEBUG` for the bench switches), the mock ports, the request window with a scroll view of 1014 pt visible height, every file open (`DEVHUB_REVEAL_FILE='*'`) or every file folded, unified diffs. `DEVHUB_SCROLL_BENCH` sums the busy time of the main run loop for each step (`RunLoopMeter`): slow scroll 250 steps of 40 pt every 34 ms, fast scroll 200 steps of 450 pt every 50 ms, 20 letters in the comment box and 7 in the file filter with 400 ms between them, 10 toggles of the CI history. "Longest part" is the longest run loop pass inside the step: a toggle has a 0.18 s animation, so its sum holds several frames. The "before" build is commit `fc41e65` (the bench switches on top of `main`) with the bench files of the "after" build. Both builds ran in turns on the same Mac: three runs each with the files open, two with the files folded. A range goes from the lowest to the highest median of the runs; the longest steps and the counts are per run.

All files open:

| Measure | 54 × 300 before | 54 × 300 after | 8 × 1500 before | 8 × 1500 after |
|---|---|---|---|---|
| Comment key press, sum | 117–119 ms | 36–38 ms | 148–151 ms | 64–66 ms |
| Comment key press, longest part | 116–119 ms | 33–35 ms | 148–150 ms | 61 ms |
| File filter key press, sum | 100–102 ms | 29–30 ms | 101–102 ms | 37–42 ms |
| Section toggle, sum | 202–207 ms | 177–184 ms | 332–341 ms | 307–324 ms |
| Section toggle, longest part | 106–118 ms | 71–77 ms | 126–164 ms | 107–131 ms |
| Mapper calls for 20 letters, 7 filter letters, 10 toggles | 21, 9, 10 | 0, 0, 10 | 21, 9, 10 | 0, 0, 10 |
| Time of one mapper call | 36–45 ms | 1.1–1.2 ms | 21–32 ms | 0.4 ms |
| Slow scroll: median step, 95th percentile, longest | 7.3–7.8, 11.4–12.5, 70–75 ms | 7.7–7.9, 12.0–12.1, 70–73 ms | 9.4–11.2, 13.4–14.2, 30–38 ms | 9.5–10.4, 13.3–13.5, 32–35 ms |
| Fast scroll: median step, longest | 5.0–5.1, 206–213 ms | 5.2, 176–219 ms | 13.3–13.5, 956–993 ms | 13.2–13.6, 973–1017 ms |
| Fast scroll: steps over 16 ms in each run of 200 | 3, 4, 12 | 1, 4, 11 | 10, 11, 12 | 6, 8, 9 |
| Memory after the bench | 491–493 MB | 476–477 MB | 877–881 MB | 868–869 MB |

Files folded:

| Measure | 54 × 300 before | 54 × 300 after | 8 × 1500 before | 8 × 1500 after |
|---|---|---|---|---|
| Comment key press, sum | 70–72 ms | 27–28 ms | 42–45 ms | 19 ms |
| File filter key press, sum | 53–58 ms | 22–24 ms | 28–29 ms | 17 ms |

The 95th percentile of the fast scroll is left out of the table: with 200 steps it jumps from about 11 ms to about 40 ms as soon as ten steps are slow, in both builds. The count of steps over 16 ms shows the same thing without the jump. The research measured 227 ms for a key press on 8 × 1500 with an earlier form of the bench; the "before" numbers here come from the same bench as the "after" numbers.

## Tried and dropped

- `.frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)` on the right pane: a comment key press 29–30 ms instead of 36–37 on 54 × 300 and 40–42 ms instead of 64–66 on 8 × 1500, the longest part of a toggle 58–64 ms instead of 68–73. The fast scroll had 8–14 steps over 16 ms in a run of 200, against 3–9 before and 1–10 without the frame (six runs each, in turns). Only the width or only the height part of the frame gave no gain.
- The sidebar in an overlay over a leading padding of the pane, with no `HStack`: a comment key press 27–30 ms, a file filter key press 17–18 ms. The fast scroll had 10–20 steps over 16 ms in a run, like the flexible frame.
- A custom `Layout` that reports a fixed size to stop a resize from going up: it did not change the cost of a key press.
- A plain button in place of the native check box of the file header: no change.
- A delay of about 150 ms on the file filter (the research plan): not done. The filter no longer touches the diffs (D4.3).

## Known limits

- The goal of 16 ms per key press is not met. A comment key press costs 36–38 ms on 54 × 300 and 64–66 ms on 8 × 1500 with every file open, 27–28 ms and 19 ms with the files folded. The mapper no longer runs for it; the rest is the SwiftUI layout of the window. The result of the flexible frame (D6) points at the `HStack` of the window: it measures the pane again at zero and at infinite width, and that lays out the open diffs again. Next steps: find why the flexible frame adds slow steps to the fast scroll, or step 2 of the research (a diff drawn by AppKit), which makes the layout of the diffs cheap.
- A section toggle still costs 177–184 ms in sum on 54 × 300, most of it in the 0.18 s animation; its longest part fell from 106–118 ms to 71–77 ms.
- A letter in the find field still marks the matches of every open diff again. It was not measured.
- The analysis runs before the details show, so a large request shows its files a moment later than before (the work moved, it did not grow). The first diff of a file that the store did not analyse (a file read in another way) is analysed on the main actor, once.
- The Debug build that `Scripts/run.sh` makes is slower in every number.

## Step log

The work is one squash commit on `main`. Its row lands in the next commit, as in ADR 001.

| Commit | What it did |
|---|---|
| `bb400df` | The review screen without full rebuilds: `DiffAnalysisPolicy` and `PullRequestDetailsMemo` (diffs analysed once, off the main actor, models kept per request), drafts and the file filter as view state, equatable file and sidebar rows, `StableHeight` in DevHubUI, the bench switches `DEVHUB_BENCH_PR` and `DEVHUB_SCROLL_BENCH` (Debug only). |
