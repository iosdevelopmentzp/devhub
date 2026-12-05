---
name: ui-components
description: "Reference for DevHub's shared SwiftUI blocks in the DevHubUI module (RowContainer, InlineConfirmation, ListState, ListMessage, ListSectionHeader, ScreenToolbar, ToolbarBar, SegmentedTabs, SectionCard, StatusBadge, CountBadge, KeyCap, ProgressRing, FlowSteps, Avatar, CommentBubble, CommentThread, SkeletonRows, EmptyStateView, BackBar, CommandField, AccentButtonStyle, Tag, ModelTag, TagModel, PlainTag, IconTile, IconButton, OverflowMenu, HoverActions, ActionBar, PanelCard, SectionHeader, SearchField, SearchablePicker, NoticeBar, FlowLayout, KeyValueBlock, AILaunchButton, AILaunchMark and more), the tokens Space, Radius, Typo and Motion, Theme and Tint, the formatters, hints and copy on click, the row model and mapper pattern with hover actions and inline confirmation, naming, spacing and colour rules. Load before building or changing any UI."
---

# UI Components

Shared blocks live in `Packages/DevHubKit/Sources/DevHubUI/`, one component per file, hints in `Hint/`, formatters
in `Formatters/`. DevHubUI imports no DevHub module. Every component is `package`, with `package init` and
`package var body`. A view that needs a Domain value gets plain values instead. Check this list before you write a
new element. A new shared block goes into DevHubUI and into this table.

`DevHubUI` belongs to the Foundation phase of the redesign (ADR 022, `docs/ui-redesign-plan.md`). A later screen phase
does not edit it: when a block is missing or wrong, the phase builds a view in its own feature folder and names the gap
in its report.

## Naming

A new type in a feature folder starts with the name of its area: `HomeSummaryHeader`, `GitSectionBar`,
`WorktreeStatusLine`, `PullRequestStatusColumn`. Names such as `StatusLine`, `SectionBar`, `ModelStatusBadge` or
`FilterField` are not allowed in a feature folder: two phases that run at the same time could create the same file.
Only `DevHubUI` holds names without an area.

## Tokens

A view has no number for a font, a gap, a radius or an animation (ADR 022 D3). A block of DevHubUI keeps its own
geometry (a circle side, a badge padding) in `private static` constants.

| Token | Values | Use |
|---|---|---|
| `Space` | `xs` 4, `s` 8, `m` 12, `l` 16, `xl` 24, `gutter` 14, `contentMaxWidth` 880, `readingMaxWidth` 680 | gaps and paddings; `gutter` is the side padding of a screen, a row and a bar |
| `Radius` | `card` 12, `bubble` 12, `row` 8, `control` 7, `small` 6 | cards, comment bubbles, the row highlight, fields and buttons, icon hover |
| `Typo.display` | 20 semibold | title of request details |
| `Typo.title` | 15 semibold | title of a section card or an empty state |
| `Typo.rowTitle` | 13 semibold | row title |
| `Typo.body` | 13, with `.lineSpacing(Typo.bodyLineSpacing)` (3) | description, comments |
| `Typo.label` | 12 | section headers (`.weight(.semibold)`), segment titles, fields |
| `Typo.meta` | 11 | second line, facts, time (grey is the colour, not the token); tags (`.weight(.medium)`) |
| `Typo.micro` | 10 semibold | counts and small icons; never text to read |
| `Typo.mono` | 11 monospaced | paths, hashes, commands |
| `Motion` | `fast` snappy 0.15 s, `fold` snappy 0.18 s, `standard` snappy 0.22 s, `pulse` ease in out 0.9 s | hover and small changes, a section or confirmation that opens, a page that moves in, a live mark |

Text to read is never under 11 pt. The existing rows still use `.callout` and `.caption`; a screen phase moves them to
`Typo`.

## Components

| Component | Example | Use for |
|---|---|---|
| `RowContainer` | `RowContainer(isHighlighted: model.isSelected) { isHovered in … }` | Every list row: padding 14 × 8 (`verticalPadding:`), hit shape. Hover (`Theme.hover`) and highlight are a rounded plate (`Radius.row`) 6 pt from the side edges; the plate is drawn only while it shows and the row keeps its size. Passes `isHovered` to the content |
| `InlineConfirmation` | `InlineConfirmation("Delete worktree?", confirmTitle: "Delete", confirmRole: .destructive, layout: .stacked(warnings: model.deleteWarnings), onCancel: …, onConfirm: …) { Toggle(…) }` | The confirmation block inside a row. `.line` or `.stacked(warnings:)`; optional `details` and `extra` builders; `tint:` (default red) |
| `ListState` | `ListState(failure:isLoading:loadingTitle:empty:noResultsFor:) { list }` | The states of a list in a fixed order: failure, loading, empty, no search results, content. Loading shows the title in grey and `SkeletonRows`; failure, empty and no results show `EmptyStateView` |
| `ListMessage` | `ListMessage("No AI sessions", systemImage: "…", description: "…")`, `ListMessage.failure("Cannot read worktrees", description: error) { retry }`, `ListMessage.noResults(for: query)` | The text of an empty, failure or "no results" state, with an optional button |
| `EmptyStateView` | `EmptyStateView(message: ListMessage(…))` | The compact empty state: icon 28, `Typo.title`, one grey line, one button, at one third of the height. `ListState` uses it; no `ContentUnavailableView` |
| `SkeletonRows` | `SkeletonRows(count: 5)` | Grey placeholder rows for a first load. The pulse is a `phaseAnimator` on the placeholder only; it stops when the view leaves the tree |
| `ListSectionHeader` | `ListSectionHeader("Staged", detail: "2") { Button("Unstage All") {}.buttonStyle(LinkButtonStyle(.accent)) }` | A header inside a list, padding 14: 12 pt semibold grey, normal case, `detail` in a `CountBadge` next to the title, `trailing` on the right |
| `SectionHeader` | `SectionHeader("Today", count: "4") { … }` | The same style on card screens such as Home: 12 pt semibold grey, normal case, the count in a `CountBadge` |
| `ScreenToolbar` | `ScreenToolbar { scope and filters } trailing: { count; SearchField(…).toolbarFilterWidth(); refresh } actions: { buttons }` | The toolbar of a rebuilt screen: one row 44 pt high on `Theme.base`, `leading` on the left, `trailing` at the right edge. The optional `actions` row goes on top, so the filter stays in the row directly over the list. `.toolbarFilterWidth()` gives the filter field 220 pt that shrinks to 140 pt; it has no layout priority. Labels in `leading` get `.fixedSize()` |
| `ToolbarBar` | `ToolbarBar { HStack { … } }` | The old bar on top of a tab: small controls, padding 14 × 8, `Theme.base`. Stays for the screens that are not rebuilt yet |
| `SegmentedTabs`, `SegmentedTabItem` | `SegmentedTabs(selection: $section, items: [SegmentedTabItem(id: .local, title: "Local", systemImage: nil, badge: "3")], style: .underline)` | Sub-tabs (`.underline`: accent text and a 2 pt line) and filter segments (`.track`: grey track, white thumb). Titles never cut; a row that does not fit scrolls sideways. No animation on a change, so the content under the tabs does not animate |
| `SectionCard` | `SectionCard("Checks", systemImage: "checklist", count: "12", isExpanded: $isOpen) { trailing } content: { … }` | A card for one section: `Typo.title`, icon, `CountBadge`, a trailing slot, and a fold when `isExpanded` is given (title click or chevron, `Motion.fold`). For a summary or a control block; never around a long list or diffs, and never inside another card |
| `StatusBadge` | `StatusBadge("Running", tint: .blue, systemImage: "arrow.triangle.2.circlepath", isLive: true)`, `StatusBadge(model: tagModel)` | The one main status of a row: an 11 pt semibold capsule with an icon. `isLive` pulses the icon (`.symbolEffect(.pulse)`) or shows a live `StatusDot`. The `TagModel` init keeps the hint |
| `CountBadge` | `CountBadge(3)`, `CountBadge("3 devices")` | A count in a grey plate (`Typo.micro`, `Theme.divider`) |
| `KeyCap` | `KeyCap("⌘K")` | A key plate |
| `ProgressRing` | `ProgressRing(fraction: 0.6, tint: .orange, size: 16, systemImage: nil)` | The CI ring of a request row (passed of total) |
| `FlowSteps`, `FlowStep`, `FlowStepState` | `FlowSteps(steps: model.path, style: .regular) { stepID in … }` | A chain of steps (ADR 022 D10). `FlowStep`: `id`, `title`, `detail`, `systemImage`, `tint`, `state` (`done`, `current`, `attention`, `failed`, `idle`, `unknown`). `.regular`: circles 26 pt with the labels under them, in equal columns over the full width. `.compact`: circles 18 pt with the labels on the right, one line. `.marks`: 10 pt marks without labels. The lines between the circles do not break. When the width is short, all labels hide and the circles stay; every circle has a hint "title: detail". `FlowStepLook` (the look per state: attention orange, failed red, idle grey dashed, unknown grey dashed with "…") and `FlowStepsFit` (when labels hide) are pure and tested. Without `onSelect` the steps are not buttons. A branch diagram is always `BranchPathView(status:style:)` (`Features/BranchStatus/`, styles `.full`, `.compact`, `.marks`) over `BranchPathMapper`: a screen places it and never builds its own branch steps (ADR 023 D3) |
| `Avatar` | `Avatar(name: "alex", size: 24)` | A circle with initials. The colour comes from `AvatarAppearance.tint(for:)`: an FNV-1a hash of the lowercased name over blue, green, purple, indigo, teal and pink (no status colour), the same in every run. Not `hashValue`: it changes between runs |
| `CommentBubble` | `CommentBubble(author: "alex", time: "2 hr. ago", isOwn: false, isCompact: false) { trailing } content: { Text(…) }` | One comment of the feed (ADR 022 D9): avatar on the left, the "author · time" line, the bubble under it (`Theme.subtle`, own comments `Theme.accentSoft`), `Typo.body`. `CommentBubbleMetrics.avatarSide(isCompact:)` gives the avatar axis |
| `CommentThread` | `CommentThread(isResolved: false) { place chip } content: { bubbles } footer: { reply field, Resolve }` | A thread: a header row, a vertical line on the avatar axis, the footer under the bubbles. A resolved thread folds into one line "✓ Resolved · header · Show" |
| `BackBar` | `BackBar("Pull Requests", action: close) { trailing }` | The "‹ title" row of a details page. Esc runs the same action (`.keyboardShortcut(.cancelAction)`); a focused field still takes Esc first |
| `CommandField` | `CommandField(prompt: "Search or run…", shortcut: "⌘K") { openPalette() }` | The field-like button of the header, 150 to 240 pt wide |
| `AccentButtonStyle` | `.buttonStyle(AccentButtonStyle())`, `ActionItem(…, isProminent: true)` | The solid main action of a screen (Commit, Build & Run, Approve, Merge). Only one per screen. `ActionBarButton` uses it for a prominent `ActionItem` |
| `contentColumn(maxWidth:)` | `.contentColumn()`, `.contentColumn(maxWidth: Space.readingMaxWidth)` | Limits the width (880 by default) and centres the content in a wide window |
| `Tag` | `Tag("clean", tint: .green, systemImage: "checkmark")` | An attention capsule: 11 pt medium, padding 7 × 3. Fixed size, never cut. At most two on a row next to its `StatusBadge` |
| `ModelTag`, `TagModel` | `ModelTag(model: TagModel("3 changed", tint: .orange, hint: "Uncommitted changes"))`, `TagModel.icon("checkmark.circle.fill", tint: .green, hint: "Passed")` | A tag from a row model, with its hint. `isPlain: true` draws a `PlainTag` |
| `PlainTag` | `PlainTag("approved", systemImage: "checkmark.seal")` | A fact: icon and 11 pt text without a capsule |
| `IconTile` | `IconTile(systemImage: model.icon, tint: model.iconTint.color, size: 32)` | The rounded icon square at the start of a row (32) or a card |
| `AILaunchButton`, `AILaunchState`, `AILaunchButtonForm` | `AILaunchButton(label: "Fix 3 errors", shortLabel: "Fix", toolName: "Claude", state: .ready, hint: model.hint, largestForm: .full) { launch() } onOptions: { openCard() }` | The button that starts an AI session (ADR 025 D2). A split capsule on `Theme.aiSoft`: the left part has the mark and the action and runs `onLaunch` (⌥-click runs `onOptions`), the right part has the tool and a chevron and runs `onOptions`. 26 pt high, 22 pt with `.controlSize(.small)` (inside a row). Forms: `.full` (mark, label, tool), `.short` (mark, short label, chevron), `.icon` (the mark in a 24 × 24 button for the hover actions of a row). `AILaunchButtonLayout` shows the largest form up to `largestForm` that fits the free width; `AILaunchButtonFit` is the pure rule. `AILaunchState`: `.ready`; `.preparing(progress:)` (the mark pulses, the label is the progress, no click); `.sessionExists(label:shortLabel:)` (a blue dot and the resume label, the tool part is a chevron only); `.unavailable(reason:)` (grey, the reason is the hint, no click). Hover changes colour only. The right-click menu comes from the caller (`.contextMenu`). Never build another AI button: a screen places `AILaunchPoint(request:largestForm:)` from `Features/AILaunch/` (phase 3a of `docs/ui-redesign-plan.md`), or `AILaunchMenuItems(request:entries:onCheckFirst:)` in a row menu with the entries of `AILaunchStore.buttonModel(for:)`. The `AILaunchRequest` comes from a mapper of the screen (see `AILaunchRequestMapper` for build errors, failed tests, a crash, review threads and a new session) and is rebuilt only when its inputs change |
| `AILaunchMark` | `AILaunchMark(isPulsing: false, isMuted: false)` | The `sparkles` symbol with the gradient from `Tint.indigo` to `Tint.pink`. The gradient is used nowhere else in the app. `isPulsing` runs `.symbolEffect(.pulse)`, which stops when the view leaves the tree; `isMuted` draws it grey |
| `IconButton` | `IconButton(systemImage: "trash", help: "Delete worktree", tint: .red) { … }` | A 24 × 24 icon action with hover background and a hint. `IconButton.side` is 24 |
| `ToggleIconButton` | `ToggleIconButton(systemImage: "text.justify.leading", help: model.fullHint, isOn: model.isFull) { … }` | An `IconButton` for a mode that stays on: accent icon and accent background while `isOn`, dimmed when disabled. The hint says what the next click does |
| `SelectionBox`, `SelectionBoxState` | `SelectionBox(state: model.selection, help: model.selectHint) { … }.disabled(model.canSelect == false)` | A 24 × 24 check box for a row that can be selected with others: `.off`, `.on`, `.mixed` (a group with some rows selected). Dimmed when disabled. Used by the Disk tool |
| `OverflowMenu` | `OverflowMenu { Button("Copy Path", systemImage: "doc.on.doc") { … } }` | The ellipsis menu, same 24 × 24 size, hint "More actions" |
| `HoverActions` | `HoverActions(isVisible: isHovered, count: 3, spacing: 2) { IconButton(…) }` | Hover buttons that keep their width when hidden (an empty frame of `count` buttons) |
| `HoverHitTestGate` | `HoverHitTestGate { VStack(spacing: 0) { lines } }` | Hit testing of a group only while the pointer is over it. Wrap a group of rows or the buttons of a header that a screen shows hundreds of times (diff lines in groups of 24, file headers), so a scroll step does not hit-test them all. Nothing changes in the layout or the look |
| `StableHeight` | `StableHeight { TextField(…).textFieldStyle(.roundedBorder) }` | Keeps the size of a text field box apart from its parent: the content sits in an overlay of a block with its measured height, so a key press does not lay out a long scroll view again. Use it around a field that lives inside a scroll view with hundreds of rows (the comment box, a reply field, a line comment box). The look does not change |
| `ActionBar`, `ActionItem` | `ActionBar(items: [ActionItem("Push", systemImage: "arrow.up", hint: "git push", priority: 6, isDisabled: false) { … }])` | A row of labelled buttons that never cuts a title: the lowest `priority` buttons lose their title first (`ActionBarLayout`, `ActionBarFit`) |
| `PanelCard`, `CardBackground` | `PanelCard { VStack { … } }`, `.background(CardBackground())` | A white card: padding 12, `Radius.card`, hairline border, a soft shadow. `SectionCard` draws the same background |
| `SearchField` | `SearchField(prompt: "Filter worktrees", text: $session.searchText, focus: $isSearchFocused)` | The search field: 28 pt high, `Radius.control`, `Theme.surface`, a `Theme.border` stroke. Esc clears the text, or runs `onExit:` when given (the find bar of a request closes on it). `TabSearchField` (Presentation `Shell/`) wraps it with the prompt of the tab (always "Filter …"), `.toolbarFilterWidth()`, `ProjectSession.searchText` and ⌘F; each tab places `TabSearchField()` in its toolbar next to the list it filters |
| `SearchablePicker` | `SearchablePicker(title: "Scheme", selection: $scheme, items: schemes) { _ in nil }` or `(title:selection:items:label:detail:)` | A picker with a search field in a popover. Arrows and Return select, Esc closes, 200 rows at most. `.trigger { AnyView(…) }` replaces the button label |
| `NoticeBar` | `NoticeBar("Cannot read pull requests: …", actionTitle: "Retry") { … }` | A thin bar with an icon, a text and an optional button over a list that still shows old data |
| `RemovableChip` | `RemovableChip("target: dev", systemImage: "arrow.triangle.branch", removeHint: "Remove this filter") { … }` | An active filter chip with an x |
| `StatusDot` | `StatusDot(color: .green)`, `StatusDot(color: .blue, isLive: true)` | A 7 pt dot. `isLive` pulses its opacity (`Motion.pulse`) only on the dot; use it where few of them show |
| `FlowLayout` | `FlowLayout(spacing: 6) { ModelTag(…) }` | Tags or short facts that wrap instead of being cut. `lineSpacing:` default 6 |
| `KeyValueBlock` | `KeyValueBlock(pairs: [("Version", "1.2")])` | Two columns of facts, used by the script `view` directive |
| `FieldLabel` | `FieldLabel("Device ID")` | A caption label of fixed width 78 in front of a field |
| `LinkButtonStyle` | `.buttonStyle(LinkButtonStyle(.accent, weight: .medium))` | A text button in caption size, `.secondary` or `.accent` |
| `ExpandableText` | `ExpandableText(attributed, lineLimit: 5)` | Long text with "Show all" and "Show less" |
| `ReadOnlyTextView` | `ReadOnlyTextView(text: model.output)` | Long read-only monospaced text in an `NSTextView` (non-contiguous layout, selectable). Appends when the new text continues the old one, replaces it otherwise; follows the end only while the view is scrolled to the end. Used by the command line (thousands of lines) |
| `PlainTextEditor` | `PlainTextEditor(text: $payload)` | A monospaced plain `NSTextView` editor without smart quotes, dashes or spelling correction (JSON, payloads) |
| `SplitHandle` | `SplitHandle(axis: .vertical, onDrag: { … }, onEnd: { … })` | A drag handle between two panes: `.vertical` between left and right (the pull request list), `.horizontal` between top and bottom (the Output panel edge). `onDrag` gets the translation along the drag axis |
| `ToastView` | in `RootView` | Shows `Toaster.text` at the bottom of the tab |
| `FolderPicker` | `FolderPicker.chooseFolder(directory:prompt:message:)`, `chooseFile(…)`, `chooseFiles(directory:prompt:message:extensions:)` (several files of the given extensions, `[URL]`), `saveFile(suggestedName:prompt:message:)` | `NSOpenPanel` or `NSSavePanel` that returns a `URL?` |
| `WindowAppearance`, `HostWindowReader` | `.background(WindowAppearance(name: .aqua))` | Window appearance and window access from the view tree (`panel-window`) |
| `FileImage` | `FileImage(path: attachment.path, maxHeight: 120)` | An image file from disk, fitted, with a hairline border; "Image not found" when the file cannot be read. Used for the test attachments |
| `FileDropView` | `FileDropView(accepts:onTarget:onDrop:onClick:)` added to `statusItem.button` | An AppKit view that takes file drops and passes mouse down to `onClick`; used on the menu bar icon (`panel-window`) |

Feature views that look shared are not shared blocks: the usage bars (`Features/Usage/`), `ConfigActionBar` and
`ConfigActionMenuItems` (`Features/ConfigActions/`), `LaunchPicker` (`Features/Build/`), `OperationsTray`,
`OperationCard` and `OperationsIndicator` (`Features/Operations/`). They live in DevHubPresentation because they read
stores or Domain types.

A place that runs commands for the user starts an operation (`ActionRunner` or `OperationLog.start`) instead of a busy
title alone. Its card shows in the `OperationsTray` at the bottom of the tab (`RootView` overlay): steps, the failure
digest, Retry, Copy Error, Full Output. Nothing is placed inline, so the content never jumps.

## Theme and Tint

`Theme` (`Theme.swift`) holds the only colour constants:

| Token | Use |
|---|---|
| `Theme.base` | chrome: header, tab bar, toolbars, footer, Home background (near white) |
| `Theme.surface` | lists, cards, fields (white) |
| `Theme.border` | hairline stroke |
| `Theme.hover` | row, tile and button hover |
| `Theme.shadow` | card shadow (`CardBackground` uses it at 60 %, radius 2, y 1) |
| `Theme.subtle` | primary 4 %: a comment bubble, the rest state of `CommandField` |
| `Theme.accentSoft` | accent 10 %: own comment bubbles, the selected tab plate |
| `Theme.divider` | primary 8 %: lines of a thread or a step chain, count plates, the segment track, skeleton rows |
| `Theme.ai`, `Theme.aiSoft` | the indigo of `Tint` and the same at 10 %: the text, divider and plate of `AILaunchButton` (ADR 025). Only the AI launch blocks use them |
| `Theme.syntaxKeyword`, `syntaxType`, `syntaxString`, `syntaxNumber`, `syntaxComment`, `syntaxAttribute`, `syntaxDirective` | the text colours of code in a diff, close to the Xcode light theme. `SyntaxColor` (DevHubUI) maps a kind to its token; `DiffSyntaxMapper` (Presentation) maps the Domain `SyntaxTokenKind` to `SyntaxColor` |

`Tint` (`Tint.swift`) is the colour choice in a row model: `green orange yellow red blue purple indigo teal pink gray
secondary`. `Tint+Color.swift` maps it with `tint.color`. A mapper chooses a `Tint`; the view calls `.color`. A colour
from `.devhub` config goes through `ConfigTintMapper` (Presentation). No hex values outside `Theme`.

Meaning of the tints: green clean, success, booted; orange changes, booting; red missing, failure, destructive; blue
current, target, branch; purple merged, scripts; indigo project; `.secondary` neutral.

Selection: the selected tab of the tab bar is a `Theme.accentSoft` plate with accent text (`FeatureTabButton`); a
selected or highlighted row is a rounded accent plate at 0.08 (`RowContainer` default). Only the main action of a
screen is solid accent (`AccentButtonStyle`); navigation and filters are soft (ADR 022 D2).

Status colours mean the same everywhere (ADR 022 D8): green fine, red error, orange needs your action, blue current or
running, purple merged, grey neutral.

## Formatters

`Formatters/` holds every text format a mapper needs. No `DateFormatter` in a view or a mapper.

| Formatter | Output |
|---|---|
| `date.relativeDescription` (`Date+RelativeDescription`) | "2 hr. ago" |
| `ByteFormat.text(_:)` | "1.2 GB" |
| `CountText.count(_:_:_:)`, `CountText.invariant(_:_:)` | "3 changes", "1 change" |
| `DurationFormat.text(_:)` | "850 ms", "4.2 s", "1 m 12 s" |
| `WorkTime.text(seconds:)` | "1h 30m", "4h", "30m", the logged or estimated time of a ticket |
| `SyncText.text(ahead:behind:)`, `ahead(_:)`, `behind(_:)` | "↑2 ↓1" |
| `LogTimestamp.text(_:)` | "14:05:09.123", the time of a log line |
| `ClockTime.text(_:)` | "14:05:09", the start time of a command |
| `Countdown.text(_:)` | "2h 5m", the time until a usage limit resets |
| `DayLabel.text(for:now:calendar:)` | "Today", "Yesterday", else the short date, for a section header by day |
| `ElapsedTime.text(_:)` | "1:20", "12:05", "1:02:03", the time since an update started |

Tests never assert on the exact text of locale or clock formatters, only nil or not empty.

## Hints and truncation

Every icon without visible text explains itself on hover. `IconButton(help:)`, `ToggleIconButton(help:)`,
`OverflowMenu` and `ModelTag` (with `TagModel.hint`) do it already. A window that does not show `RootView` (the
request window) draws its own hints: its root gets `.hintHost(HintCenter())` before `inject`. Anything else gets `.hint("…")`; the modifier reads the frame of its view only while the pointer is on it, so hundreds of hints cost nothing while the content scrolls. Never `.help`: the system tooltip is slow and
unreliable in a menu bar panel. A hint says what happens, plus the git or simctl command when there is one. Timing and
placement: `panel-window`.

Nothing a user acts on may be cut:

- A labelled button gets `.fixedSize()`. A bar with more than three labelled buttons uses `ActionBar`.
- Tags that can grow go into `FlowLayout`.
- Text may truncate (`.lineLimit(1)`, `.truncationMode(.middle)` for names and paths), then it shows the full text on
  hover with `.hintWhenTruncated(text)`.
- In a row the info column takes the free width; the action buttons keep their size.

## Copy and toast

Text a user may paste (path, branch, hash, UDID, command) gets `.copyOnClick(value, label:)`: pointer cursor,
underline on hover, the full text in a hint with "Click to copy". It calls `\.copyToPasteboard`, which `inject` sets to
`Toaster.copy(_:label:)`, so DevHubUI needs no `Toaster`. Copy buttons and menu items call
`toaster.copy(value, label:)` or `copyToPasteboard(value, label)` in their own action. `.copyOnClick` on a menu item
does nothing, so a menu item copies in its own action. `Toaster.copy` writes through `PasteboardWriter`, the only file with `NSPasteboard`.
Not on text inside a row whose own tap selects the row.

## Row model and mapper

A row draws one model. The mapper chooses every text, icon, tint, hint and enabled flag. The view chooses only
constant styling.

```swift
struct AISessionRowModel: Identifiable, Equatable {
    let id: AISession.ID
    var title: String
    var icon: String
    var iconTint: Tint
    var providerTag: TagModel
    var statusTags: [TagModel]
    var canResume: Bool
    var resumeHint: String

    static let preview = AISessionRowModel(…)
}

enum AISessionRowMapper {
    static func model(for item: AISession) -> AISessionRowModel {
        AISessionRowModel(
            id: item.id,
            title: item.title,
            icon: icon(for: item.provider),
            iconTint: item.folderExists ? .orange : .secondary,
            providerTag: TagModel(title(for: item.provider), tint: .secondary),
            statusTags: item.folderExists ? [] : [TagModel("folder missing", tint: .red, systemImage: "folder.badge.questionmark")],
            …
        )
    }
}
```

Files: `Features/<Name>/Models/<Row>Model.swift` and `<Row>Mapper.swift`. Tests: `<Row>MapperTests` in
`DevHubPresentationTests/Mappers/<Name>/` and one line in `ModelPreviewsTests`.

## Row pattern

From `WorktreeRow`, shortened:

```swift
var body: some View {
    RowContainer(isHighlighted: model.isHighlighted) { isHovered in
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .top, spacing: Space.s + 2) {
                IconTile(systemImage: model.icon, tint: model.iconTint.color, size: 32)
                    .hint(model.iconHint)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: Space.s - 2) {
                        Text(model.title)
                            .font(Typo.rowTitle)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        StatusBadge(model: model.status)
                        ForEach(model.attentionTags, id: \.self) { ModelTag(model: $0) }
                    }
                    HStack(spacing: Space.s - 2) {
                        Text(model.displayPath)
                            .font(Typo.mono)
                            .foregroundStyle(.secondary)
                            .copyOnClick(model.path, label: model.pathCopyLabel)
                        ForEach(model.facts, id: \.self) { ModelTag(model: $0, isPlain: true) }
                    }
                }
                Spacer(minLength: Space.xs)
                HStack(spacing: 2) {
                    IconButton(systemImage: "folder", help: "Open in Finder") { appActions.openInFinder(path: model.path) }
                    IconButton(systemImage: "trash", help: "Delete worktree", tint: model.deleteTint.color) { onRequestDelete() }
                        .disabled(model.canDelete == false)
                }
                .opacity(isHovered && isConfirmingDelete == false ? 1 : 0)
            }
            if isConfirmingDelete {
                deleteConfirmation
            }
        }
    }
    .contextMenu { contextMenu }
}
```

Rules:

- Hover actions stay in the tree and change `opacity`, or sit in `HoverActions`. The row never changes its layout on
  hover.
- The same actions are in `.contextMenu`, plus copy items and `ConfigActionMenuItems(items:onRun:)` for `.devhub`
  actions.
- A row reads `Toaster` and `AppActions` at most. Everything else comes as a model or a closure.
- Dividers between rows: `Divider().padding(.leading, 56)`.
- `@State` in a row only for confirmation or editing input. Hover comes from `RowContainer`.

## Inline confirmation

No `.alert`, no `.confirmationDialog`, no sheet. The row grows by a block. The screen owns the state and animates it:

```swift
@State private var confirmingDeleteID: Worktree.ID?

.animation(.snappy(duration: 0.18), value: confirmingDeleteID)
```

The row shows `InlineConfirmation` while `isConfirmingDelete` is true. The title names the consequence; warnings list
what will be lost.

## Screen skeleton

A rebuilt screen uses `ScreenToolbar` with the filter as the last element of the row over the list; a screen that is
not rebuilt yet keeps `ToolbarBar`:

```swift
VStack(spacing: 0) {
    ToolbarBar { … }
    Divider()
    ListState(…) {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) { sections and rows }
        }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
}
.background(Theme.surface)
.task(id: openCount) { await store.refresh() }
```

Card screens (Home) use a `ScrollView` with a `VStack` of cards and `SectionHeader`s on `Theme.base`, at the full
width (ADR 022 D12). The action tiles and the script cards are `LazyVGrid`s with flexible columns; the count comes from
`ConfigActionGridColumns` (`Features/ConfigActions/Models/`) over the width that `onGeometryChange` measures once per
resize. A script card is `ScriptCard` (`Features/Scripts/Views/`), also used by the custom tabs.

## Spacing and type

| Thing | Value |
|---|---|
| Horizontal padding of a screen, row or bar | `Space.gutter` (14) |
| Row vertical padding | 8 (`RowContainer` default), 7 for dense rows |
| Divider inset | 56 |
| Card padding | `Space.m` (12) |
| Corner radius | `Radius.card` cards, `Radius.row` row plate and inline confirmation, `Radius.control` fields and tab buttons, `Radius.small` icon button hover |
| Row title | `Typo.rowTitle`; old rows `.callout.weight(.semibold)` until their screen phase |
| Secondary line | `Typo.meta`, `.secondary`; paths, file names, hashes and commands `Typo.mono` |
| Tag text | `Typo.meta.weight(.medium)`; counts `Typo.micro` |
| Content width in a wide window | `.contentColumn()` (880), text to read `Space.readingMaxWidth` (680); diffs and logs use the full width |

The panel is 720 × 820 by default and at least 640 × 560. Layouts stretch: no fixed widths for rows or screens.

## Animations

ADR 022 D11. Allowed: hover changes colour and opacity only; a section or an inline confirmation opens with
`Motion.fold`; a details page moves in with `withAnimation(Motion.standard)` at the click (offset and opacity of the
whole page); counts use `.contentTransition(.numericText())`; a few live icons pulse (`StatusBadge(isLive:)`,
`StatusDot(isLive:)`). Not allowed: a row that changes its layout on hover; blur, material or a shadow on the rows of a
long list; `matchedGeometryEffect` inside a `LazyVStack`; an implicit `.animation` on a whole list or on a container
that holds diffs; an animation of every row when it appears.

## Colour scheme

The light scheme is forced on every window: `RootView` ends with `.background(WindowAppearance(name: .aqua))` and
`.colorScheme(.light)`. Never set `NSApp.appearance`.

## Previews

Every screen file ends with:

```swift
#Preview {
    WorktreesView()
        .previewEnvironment()
}
```

Every row file ends with `#Preview { WorktreeRow(model: .preview, …).previewEnvironment() }`. `previewEnvironment()`
injects `PresentationAssembly.preview()` (mocks, `InMemoryKeyValueStore`, `MockData`) and a 720 × 820 frame. A
DevHubUI component preview needs no environment: `\.hintCenter` is optional and `\.copyToPasteboard` has a no-op
default.
