---
name: panel-window
description: "How DevHub's menu bar item, panel and windows work: AppWindows with an NSStatusItem and an own MenuBarPanel instead of MenuBarExtra, open and close rules, WindowLayout (saved position and size, drag, resize, screen clamping), the main window, the pin button that switches the mode, and pull request windows, the status item image and title (StatusItemState, StatusItemImage, StatusItemTitle), the GlobalHotKey shortcut, Dock icon and login item, light appearance, the hints overlay. Load before changing anything in DevHubPresentation/Shell, WindowLayout, hints or the status item."
---

# Panel Window

Paths are relative to `Packages/DevHubKit/Sources/`. The window code lives in `DevHubPresentation/Shell/` (with
`WindowLayout` and `StatusItemState` in `DevHubPresentation/Shared/`), the hints in `DevHubUI/Hint/`, the hot key in
`DevHubData/Workspace/`.

## Why not `MenuBarExtra`

`MenuBarExtra(.window)` puts its panel back under the icon on every open and every resize, and the user cannot move
it. DevHub draws its own status item and panel. The SwiftUI `App` in `DevHub/DevHubApp.swift` has only an empty
`Settings` scene and `@NSApplicationDelegateAdaptor(AppContainer.self)`: `AppContainer` is the app delegate.

## Start

`AppContainer.init()` (DevHubComposition) builds `PresentationAssembly`. `applicationDidFinishLaunching(_:)` then
starts the shell:

```swift
let windows = AppWindows(assembly: assembly)
let hotKey = GlobalHotKey { windows.toggle() }
settings.onShortcutChange = { hotKey.register($0) }
windows.start()
hotKey.register(settings.values.globalShortcut)
#if DEBUG
DebugLaunch.apply(assembly: assembly, windows: windows)
#endif
```

`applicationShouldHandleReopen(_:hasVisibleWindows:)` (a click on the Dock icon, or `open` on the running app) calls
`windows.show()`.

`AppWindows.start()` sets the status item button, starts the observation of the layout, the status label and the app
activation, sets the activation policy (`SettingsStore.applyDockIcon()`), installs the main menu in window mode,
starts the usage and review polling, loads the config and the mock sets, and closes the panel on
`NSApplication.didResignActiveNotification`. In window mode it shows the main window when `layout.isWindowOpen` is
true (the window was open when DevHub quit).

## Two window modes

`AppSettings.windowMode` (`WindowMode`, Domain) is `.panel` (the default) or `.window`. Settings → General → Window
changes it; `SettingsStore.onWindowModeChange` calls `AppWindows.applyWindowMode(_:)`, which switches at once.

| | Panel mode | Window mode |
|---|---|---|
| Left click on the icon, global shortcut (`toggle()`) | `togglePanel()` | `toggleWindow()`: `hideWindow()` when `WindowPresence` is `.front`, else `showWindow()` |
| Dock click, "Show DevHub" (`show()`) | open the panel | `showWindow()` |
| Dock icon | only with "Show Dock icon" | always (`SettingsStore.showsDockIcon`) |
| Main menu | the SwiftUI default | `MainMenuBuilder` (DevHub with Check for Updates and Settings…, File, Edit, Window), installed again on every `didBecomeActiveNotification` |
| Pin button (`togglePin()`) | `pin`: switch to window mode | `pin.fill`: switch to panel mode |

`MainWindow` is an `NSWindow` with a title bar, `moveToActiveSpace`, the light appearance and the autosave name
`WindowLayout.mainAutosaveName` (the first time it takes the frame of the old pinned window, `WindowLayout.pinnedAutosaveName`). `AppWindows` is its
delegate: `windowShouldClose(_:)` calls `hideWindow()` and returns false, so the close button and ⌘W only hide it.
`hideWindow()` orders the window out, saves `layout.isWindowOpen = false` and calls `NSApp.hide(nil)` when no pull
request window is open, so the focus goes back to the previous app.

`WindowPresence` (`Shell/`, tested in `WindowPresenceTests`) reads the main window: `.closed`, `.minimized`,
`.otherDesktop`, `.behind` or `.front` (visible on this desktop, DevHub active, the window is main or key; a popover
makes it key-less but it stays main). Only `.front` makes the icon hide the window. `showWindow()` deminiaturizes a
`.minimized` window and orders an `.otherDesktop` window out first, so `moveToActiveSpace` brings it to the current
desktop, then activates DevHub and orders the window front.

## Pieces

| Type | Module, folder | Role |
|---|---|---|
| `AppWindows` | Presentation `Shell/` | `package final class`, `NSWindowDelegate`. Owns the `NSStatusItem`, the `MenuBarPanel`, the `MainWindow` and one window per pull request. `toggle()`, `show()`, `togglePanel()`, `showPanel()`, `togglePin()`, `showWindow()`, `hideWindow()`, `showPullRequestWindow(_:)` |
| `MainWindow`, `MainMenuBuilder` | Presentation `Shell/` | the window and the main menu of window mode |
| `MenuBarPanel` | Presentation `Shell/` | `NSPanel`: `.borderless`, `canBecomeKey` true, `isFloatingPanel`, `level = .statusBar`, `hidesOnDeactivate = false`, `isReleasedWhenClosed = false`, `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]`, `animationBehavior = .none`, `isMovable = false`, clear background, shadow |
| `WindowLayout` | Presentation `Shared/` | `@Observable`: `size`, `panelTopLeft`, `openCount`, `isWindowOpen` (saved as `window.isOpen`); `panelFrame(anchor:anchorScreen:)`, `fit(_:)`, `resize(to:in:)`, `reset()`. Saves `window.size` and `window.panelTopLeft` through `KeyValueStore` |
| `WindowFrame` | Presentation `Shell/` | view modifier: a fixed `frame(width:height:)` from `layout.size` in the panel; a flexible frame with `minimumSize` in the main window that writes its size back to `layout` |
| `RootView` | Presentation `Shell/` | `HeaderView`, `FeatureTabBar`, the selected tab or `NoProjectState`, `OutputPanel` (tabs Output and Command Line, `OutputPanelState.mode`), `FooterView`; the `OperationsTray` and `ToastView` overlay at the bottom of the tab, the palette overlay, `HintOverlay`. The tab content has no minimum height and is clipped (`frame(minHeight: 0, …)`, `.clipped()`), so a tall tab never pushes the header or the footer out. A change of `navigator.selection` fades the new tab in (`Motion.fast`, insertion only); the palette scales from 0.97 and fades. `RootView` keeps the palette's `PaletteRecents` in `@State` |
| `HeaderView` | Presentation `Shell/` | `ProjectMenu` (the project name and a chevron, no tile, at most 200 pt) · `›` · `ContextChip` (the active checkout of `WorkContext`: a grey house or an orange stack, the branch cut in the middle, a red mark during a rebase or merge, then `BranchPathView` in the style `.marks`; at most 300 pt, `layoutPriority(2)`, so the command field turns into the magnifying glass first). Its `Menu` comes from `ContextChipMapper`: the checkouts (a click calls `AppActions.makeActive`), Switch Branch Here… (the palette with "Switch <target> to "), New Worktree… (`Navigator.requestsNewWorktree`), Open in Finder, Open in Terminal, Start Claude Code Here and Start Copilot CLI Here (`AILaunchMenuItems`, touchpoint `session`), Open in Xcode · `CommandField("Search or run…", "⌘K")`, or a magnifying glass `IconButton` when the header is narrow (`ViewThatFits`, the slot has `layoutPriority(1)`) · `UsageChip` (`Features/Usage/`) · bell · pin · settings. ⌘K is a hidden button in the background, so it works in both forms |
| `FeatureTabBar`, `FeatureTabButton`, `FeatureTabStripLayout`, `FeatureTabMarkView` | Presentation `Shell/` | The tab bar: the icon over a `Typo.micro` title, the selected tab with a `Theme.accentSoft` plate and accent text; the plate is one `matchedGeometryEffect` per strip and slides with `Motion.fast`. `FeatureTabStripLayout` gives every tab an equal share and a wider tab its own width (decision 99); a `ViewThatFits` hides every title when the titled strip does not fit. `TabItemMapper.mark(for:sources:words:)` gives the live mark (a blue dot on Git when the active checkout has local changes, from `BranchStatusStore.context`; review count on Pull Requests, a pulse on Simulators while a build runs, a dot on Logs while a stream runs, on AI an orange dot while a session needs you or a blue pulse while one works, from `AIActivityStore`) and `hint(title:shortcutIndex:mark:detail:)` the hint. Each button reads only the store of its own mark. `TabButton` is the old horizontal button that `UtilsTabBar` still uses |
| `FooterView` | Presentation `Shell/` | 28 pt high: build status, operations, update · Command (⌃`), Output (⇧⌘O), Quit, `ResizeGrip` |
| `PanelDragArea`, `WindowDragArea` | Presentation `Shell/` | the header background moves the panel; a double click puts it back under the icon |
| `ResizeGrip` | Presentation `Shell/` | in the footer: a drag changes `layout.size`; a double click sets 720 × 820 |
| `WindowAppearance`, `HostWindowReader` | UI | set the window appearance from the view tree; give a view its `NSWindow` |
| `GlobalHotKey` | Data `Workspace/` | Carbon `RegisterEventHotKey`, no Accessibility needed |

Environment values for the shell: `\.isPinnedWindow` (DevHubUI), `\.togglePin`, `\.openPullRequestWindow` and
`\.panelOpenCount` (DevHubPresentation). `AppWindows.hostingController(isPinned:)` sets the first three on
`RootView().inject(assembly)`; `RootView` sets `\.panelOpenCount`.

## Open and close

- The first `showPanel()` creates the `NSHostingController` and keeps it. Later opens add 1 to `layout.openCount`.
  Every tab view and `RootView` use `.task(id: openCount)` to refresh on each open.
- `showPanel()` sets the frame, calls `NSApp.activate()`, then `makeKeyAndOrderFront`, highlights the status item
  button and installs a global mouse-down monitor (`.leftMouseDown`, `.rightMouseDown`, `.otherMouseDown`).
- The panel closes on a click outside DevHub (the monitor), on `didResignActiveNotification`, and on a second click
  on the status item. `closePanel()` removes the monitor.
- A left click on the status item calls `toggle()`. A right click closes the panel and opens a menu built from
  `StatusMenuMapper.items(projects:selectedID:isKeepAwakeOn:)`: Show DevHub, the project list (only with two or more
  projects; a click selects the project and shows DevHub), Keep Mac Awake, Check for Updates, Settings…, Quit DevHub. The menu is set on
  the status item only for that click (`statusItem.menu = menu; performClick; statusItem.menu = nil`), so a left
  click still reaches `statusItemClicked`.
- A `FileDropView` (DevHubUI) covers the status item button. It takes the left and right mouse down (with
  `acceptsFirstMouse`) and calls `statusItemClicked`, so the clicks work as before. It takes a drop of video files
  (`VideoCompressionPolicy.isVideo`): the button is highlighted while a video is over it, and a drop calls `show()`,
  then `AppActions.compressVideos(_:)`, which opens Utils → Compress Video and adds the files (ADR 009 D6).
- `Notifier.panelShown(_:)` hears every open and close, so notifications show only while the panel and the main
  window are closed. The main window counts as shown only while it is visible, not minimized and DevHub is the
  active app.

## Position and size

- The anchor is the status item button frame in screen coordinates: `x = midX - width / 2`, `y = minY - 4`. A saved
  `panelTopLeft` wins over the anchor. The top-left point uses AppKit screen coordinates (y is the top edge).
- `panelFrame(anchor:anchorScreen:)` picks the screen that contains the point (else the screen of the icon, else
  the main screen), takes `visibleFrame` inset by `screenInset` (12), clamps the size and the point to that area,
  writes a moved point back and returns the frame.
- `AppWindows.observeLayout()` watches `size` and `panelTopLeft` with `withObservationTracking` and starts the
  observation again after each change. When `panelTopLeft` becomes nil (double click on the header), the panel goes back to the icon.
- `resize(to:in:)` limits the size to the room between the top-left corner and the screen edge, so the grip stays on
  the screen. Sizes never go below `WindowLayout.minimumSize` (640 × 560). The default is `defaultSize` (720 × 820).

## Pin

There is no separate pinned window. The pin button in `HeaderView` calls `\.togglePin`, and `togglePin()` flips
`settings.values.windowMode`; `SettingsStore` then sets the Dock icon and calls `applyWindowMode(_:)`, the same path as
Settings → Window. Into window mode: when the panel is visible, `placeMainWindow(over:on:)` gives the main window the
panel frame as its content frame (`frameRect(forContentRect:)`, `constrainFrameRect(_:to:)`), so the title bar sits
above the panel and the content stays in place. Back to panel mode: the main window is ordered out and the panel
opens. `\.isPinnedWindow` is true in the main window: the button shows `pin.fill`, the frame is flexible, no resize
grip.

`showPullRequestWindow(_:)` opens one window per pull request (860 × 720, autosave name
`WindowLayout.pullRequestAutosaveName`) with `PullRequestWindowView`.

## Status item

`AppWindows.updateStatusLabel()` reads the stores inside `withObservationTracking` and sets the button image and
title again after every change.

```swift
let state = StatusItemState.state(isBuilding: …, hasUnseenFailure: …, isCIFailed: …, isCIWaiting: …, isAIWaiting: …, isKeepingAwake: …)
statusItem.button?.image = StatusItemImage.image(for: state)
statusItem.button?.toolTip = StatusItemHint.text(for: state, failedRequests: …, onHold: …, words: …)
statusItem.button?.title = StatusItemTitle.text(
    usage: settings.values.showUsageInMenuBar ? usage.usage?.limits.first?.percentText : nil,
    reviewCount: settings.values.showReviewCountInMenuBar ? assembly.openPullRequests.reviewCount : nil,
    words: assembly.codeHostRemote.words
)
```

| Type | Folder | What it does |
|---|---|---|
| `StatusItemState` | `Shared/` | `.idle`, `.building`, `.failed`, `.ciFailed` (an own open request with failed checks, `OpenPullRequestsStore.failedOwnRequestIDs`), `.ciWaiting` (a job on hold, `CIWatchStore.onHoldJobNames`), `.aiWaiting` (an AI session needs the user, `AIActivityStore.waitingCount`, ADR 028 D6), `.awake`, in this order of priority; `symbolName`, `dotTint` (red for `.failed` and `.ciFailed`, orange for `.ciWaiting` and `.aiWaiting`) and `showsFailureDot`. The CI states follow the setting `showCIStateInMenuBar`, `.aiWaiting` follows `showsWaitingAIInMenuBar` |
| `StatusItemImage` | `Shell/` | a template SF Symbol; with a `dotTint` a drawn copy with a red or orange dot in the corner (not a template) |
| `StatusItemHint` | `Shared/` | the `toolTip` of the status button: which request failed or which job waits for an approval |
| `StatusItemTitle` | `Shell/` | the text after the icon: the usage percent and the review count, joined by ` · `. The count ends with `CodeHostWords.shortRequest`: "PR" on GitHub, "MR" on GitLab |

Tests: `StatusItemStateTests`, `StatusItemHintTests` and `StatusItemTitleTests` in `DevHubPresentationTests`.

## Global shortcut, Dock icon, login item

- `GlobalShortcut` (Domain) has the fixed list `optionCommandD` (⌥⌘D, the default), `controlOptionSpace`,
  `controlOptionD` and `off`. `GlobalShortcut+Carbon.swift` (Data) maps each case to a Carbon key code and modifiers.
- `GlobalHotKey.register(_:)` removes the old key and registers the new one on `GetApplicationEventTarget()`. The C
  handler posts `.devHubHotKeyPressed` on the main queue; the observer calls the `action` closure.
- `SettingsStore.onShortcutChange` fires when the user picks another shortcut in Settings.
- Dock icon: `SettingsStore.applyDockIcon()` calls `NSApp.setActivationPolicy(.regular)` when `showsDockIcon` (window
  mode or "Show Dock icon"), else `.accessory`.
- Login item: `SettingsStore.setLaunchAtLogin(_:)` uses `SMAppService.mainApp`. When the status is
  `.requiresApproval`, it opens `SMAppService.openSystemSettingsLoginItems()`.

## Keys

- ⌘K opens the command palette (`HeaderView`, also the "Search or run…" field), ⌘F focuses the search field of the tab (`TabSearchField`). ⌘1 to ⌘9 select a tab of the tab bar
  (`TabButton`); a right-click on a tab moves it to Utils or back (`TabPlacementMenu`, `Navigator.move`), a drag
  changes the order or drops it into the other bar (`.tabReordering`, `TabDropDelegate`, `Navigator.reorder`,
  `TabLayout.order` saved as `tabs.order`). ⇧⌘O shows the Output tab of the bottom panel (`OutputToggle`), ⌃` its Command Line tab (`CommandLineToggle`, ADR 024). ⌘Q quits (`FooterView`).
- Esc in `SearchField` clears the search (`.onExitCommand`). Esc in the palette closes the palette.

## Appearance

`preferredColorScheme` does not reach an `NSPanel`. `RootView` ends with `.background(WindowAppearance(name: .aqua))`
and `.colorScheme(.light)`; a pull request window sets `window.appearance = NSAppearance(named: .aqua)`. Never set
`NSApp.appearance`: the menu bar text would turn black on a dark menu bar.

## Hints

`HintCenter` (DevHubUI `Hint/`, `@Observable`) holds one `Hint(id:text:frame:)`. `PresentationAssembly` builds it and
`inject` puts it into `\.hintCenter`; `RootView` draws it with `HintOverlay`. A pull request window has its own
center: `makePullRequestWindow` wraps the root in `.hintHost(HintCenter())` (overlay plus environment) before `inject`,
so its hints show in that window and not in the panel. `HintCenter` removes its event monitor in its `deinit`.

- `.hint(_:)` (`HintModifier`) reads its global frame with `onGeometryChange` and starts a task on hover. The delay
  is 1 s, or 60 ms when a hint is visible or was hidden in the last 0.8 s. Hover end or `onDisappear` hides it.
- A local event monitor in `HintCenter` hides the hint on mouse down, key down and scroll.
- `HintOverlay` sits in an `.overlay` of `RootView`. It places `HintBubble` 6 pt below the item (above when there is
  no room), at least 8 pt from the edges, at most 260 pt wide (`CappedWidthLayout`), and shows it after it was
  measured.
- `.hintWhenTruncated(_:)` (`TruncationHintModifier`) shows the full text only when the text is cut.

## Check without a screen

```sh
APP="$(Scripts/build.sh | tail -1)"
DEVHUB_OPEN_PANEL=1 DEVHUB_TAB=git DEVHUB_SNAPSHOT=/tmp/panel.png "$APP/Contents/MacOS/DevHub"
```

`DebugLaunch` (DevHubComposition, Debug builds only) opens the panel 0.5 s after launch and writes the PNG after
`DEVHUB_SNAPSHOT_DELAY` more seconds (default 1). `AppWindows+Debug.swift` holds `debugShowPanel()` and
`debugSnapshot(to:)`. The full list of switches is in `build-and-run`. `screencapture` needs the Screen Recording
permission, so use the snapshot.

## Traps

- Alerts and sheets in the panel are unreliable. Confirm inline (`InlineConfirmation`).
- `.help` tooltips are slow in the panel. Use `.hint`.
- A snapshot does not show the status item, a context menu or a covered panel. `cacheDisplay` does not draw some
  controls (a prominent button can look empty). Check such results with tests or in a real run.
- A rebuilt ad-hoc binary can lose the Accessibility permission. Settings → Doctor shows it.
- Two menu bar icons mean two running copies. `Scripts/run.sh` stops only the copy built from this repository.
- A `Menu` with a custom label shows only its first text. Use a `Button` with a `.popover` for a rich label
  (`ProjectMenu`).
