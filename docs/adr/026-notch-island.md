# ADR 026. Notch island

Date: 2026-12-05. Status: accepted, not started. The owner's answers of 2026-12-05 came through the orchestrator session; they are in "Owner decisions" below. The plan `docs/ui-redesign-plan.md` does not hold the island yet: the section "Changes for the redesign plan" has the rows and the briefs, ready to be copied into it.

A picture of every state is in an HTML file outside the repository. The orchestrator shows it to the owner.

Words in this ADR:

- **Notch**: the black cut-out for the camera at the top edge of a MacBook screen.
- **Island**: a small black area that DevHub draws next to the notch to show what happens in the work right now.
- **Side area**: the part of the menu bar strip directly left or right of the notch.
- **Compact view**: an icon and a short text in a side area.
- **Announce line**: one line of text under the notch that shows for 4 seconds.
- **Expanded view**: a card under the notch with the details and the actions. It opens when the pointer rests on the island.
- **Item**: one thing that the island can show (a build that runs, a session that waits).

## Context

The owner's wish: "It would be nice if the Dynamic Island was used in some way." The owner works with several AI sessions at the same time, builds iOS apps and handles pull requests. The owner's note of 2026-12-05: the island shows what is useful for the work (builds, AI sessions, requests and CI, other useful things). It is not a clipboard tool and not a system utility.

A research note on a local branch looked at one open-source app for the menu bar that has such an island. Its advice was "do not take it": that island is about 40,000 lines, and it uses private functions of the window server. The licence of that app is GPL-3.0, so no code of it can come into this repository. The owner still wants an island. So the task of this ADR is a form that is small and safe.

What the research read in the code of that app, as facts about macOS and not as code to copy:

- Such an island is a normal window without a frame: an `NSPanel`, transparent, without a shadow, with SwiftUI inside.
- The place of the notch comes from public properties of `NSScreen`: `safeAreaInsets`, `auxiliaryTopLeftArea` and `auxiliaryTopRightArea`.
- The private functions do two things only. They keep the window in place while the user moves between desktops, and they keep a glass material bright. Without them the window works; it moves together with the desktop during the change.

What DevHub already has:

- The menu bar icon shows one state (`StatusItemState`: building, failed, checks failed, a job on hold, awake) with a dot and a hover hint. `AppWindows.updateStatusLabel()` reads the stores inside `withObservationTracking` and runs only when a store changes.
- `ActivityLog` holds every event with a kind (`NotificationKind`) and a place to open (`ActivityTarget`). The same events feed the macOS notifications.
- `BuildStore`, `TestRunsStore`, `UpdateStore`, `OpenPullRequestsStore` and `CIWatchStore` hold the live states.
- `FlowSteps` and `Motion` are in `DevHubUI` since redesign phase 1.

## Options

| | Option | What it needs | Result |
|---|---|---|---|
| A | An island with private functions (its own space in the window server, glass that stays bright) | functions that Apple does not document, found at run time | Rejected. A macOS update can remove them without a notice, and DevHub has a rule against such risks |
| B | An island with public AppKit only | one `NSPanel`, `NSScreen`, SwiftUI | **Chosen.** Small, no permission, and when a part fails the island is not shown and the menu bar icon still works |
| C | The menu bar only: the icon, its dot, its title and its hint (phase 16) | nothing new | Stays as the base. It works on every screen. It cannot show steps or actions, and macOS hides menu bar items when the strip is full |
| D | macOS notifications only | nothing new | Stays. A notification shows a finished event, not a state that lasts, and it has no steps |

Options C and D stay. Option B is added on top of them and is never the only place of a signal.

## Decisions

### D1. The window

1. One window: `IslandPanel`, an `NSPanel` with the style `[.borderless, .nonactivatingPanel]`. It never becomes the key window or the main window (`canBecomeKey` and `canBecomeMain` are false), so a click on the island does not take the keyboard from the app the user works in, and it does not make DevHub the active app.
2. Properties: `isOpaque = false`, a clear background, no shadow, `isMovable = false`, `hidesOnDeactivate = false`, `canHide = false`, `isReleasedWhenClosed = false`, `animationBehavior = .none`, `isExcludedFromWindowsMenu = true`. `canHide = false` is needed because the window mode calls `NSApp.hide(nil)`, which hides every window that can hide.
3. Level: `.statusBar`, the same as `MenuBarPanel`. It is above the menu bar. The window never goes one level higher.
4. Collection behaviour: `[.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]`.
5. The window exists on screen only while there is an item to show. With nothing to show it is ordered out. There is no idle picture.
6. The window has two frames: the compact frame (the notch plus the right side area, as high as the menu bar strip) and the open frame (the area of the announce line or of the expanded view). The frame changes without an animation, before the content grows and after the content shrinks. The content animates inside the frame.
7. The island is black with light text, like the notch. Its root view sets the dark scheme (`.colorScheme(.dark)` and `WindowAppearance(name: .darkAqua)`); this does not touch the light panel. The colour is a new token `Theme.island`. No glass, no blur, no material.

### D2. Geometry

Every size comes from `NSScreen` at the moment of the read. No size of a notch is written in the code.

| Value | From |
|---|---|
| Has a notch | `safeAreaInsets.top > 0` and both `auxiliaryTopLeftArea` and `auxiliaryTopRightArea` are not nil |
| Notch rectangle | x from `auxiliaryTopLeftArea.maxX` to `auxiliaryTopRightArea.minX`; the height is `safeAreaInsets.top`; the top is the top of `frame` |
| Built-in screen | `CGDisplayIsBuiltin` of the screen number |

Rules, all in one pure type `IslandGeometry`:

1. **Which screen.** The built-in screen with a notch, when it is on. On a Mac without such a screen, or with the lid closed, there is no island. There is one island, never one per screen.
2. **Compact view.** The island uses the right side area only: `[notch][icon · short text]`. The reason is in D3.
3. **Widths.** The icon area is 34 pt. The text area is as wide as its text, at most 64 pt. The text is at most 5 characters.
4. **Announce line.** Under the notch, centred on it, at most 360 pt wide, 30 pt high.
5. **Expanded view.** Under the notch, centred on it, 400 pt wide, as high as its content, at most 240 pt. The frame is moved to stay inside the screen.
6. **When the facts change.** DevHub reads the screen again on `NSApplication.didChangeScreenParametersNotification` (a new resolution, a monitor that comes or goes, a closed lid) and each time the island goes on screen. No timer reads it.

### D3. Nothing important is covered

The side areas are part of the menu bar. On the left are the menus of the front app, on the right are the menu bar items. An island that covers a menu title or an item breaks the rule "do not cover what the user needs".

1. **The right side only.** DevHub can measure the right side with a public call: `CGWindowListCopyWindowInfo` gives the bounds of the menu bar item windows without a permission (the window names need Screen Recording; the bounds do not). The free room is the distance from the notch to the first item. The text area is cut to the free room. With less than 34 pt of room the compact view is not shown, and the island works with the announce line and the expanded view only.
2. **The left side is not used.** It cannot be measured without the Accessibility permission, because the menus belong to another app, and an app with many menus (Xcode has 13) can reach the notch.
3. The measure runs once when the island goes on screen and after a change of the screen facts, off the main actor. When the call gives nothing, the text area is not shown and the icon area stays.
4. The announce line and the expanded view cover the top centre of the front window, like a notification covers the top right corner. The announce line leaves after 4 seconds. The expanded view opens only under the pointer and closes when the pointer leaves.
5. While the DevHub panel or main window is shown, the island announces nothing and does not open by itself. `Notifier.isPanelShown` already holds this fact.

### D4. What the island shows

One item is visible at a time. `IslandPolicy` puts the items in order: first by rank, then the newest first.

| Rank | Meaning | Colour | Stays |
|---|---|---|---|
| 1 | needs your action | orange | until the cause ends, or until the owner hides it |
| 2 | failed | red | until it was seen |
| 3 | runs now | blue | while it runs |
| 4 | finished | green | an announce line of 4 seconds; an AI session that finished stays until it was seen |

"Seen" means: the expanded view was open with this item, or the owner opened its place in DevHub, or the DevHub panel was shown (the rule of `Notifier.hasUnseenFailure` today).

The colours have the meaning of ADR 022 D8.

| Item | Source | Rank | Compact view | Expanded view | Actions | A click opens |
|---|---|---|---|---|---|---|
| Build & Run runs | `BuildStore`, the run step of phase 13 | 3 | hammer, "2/4" | `FlowSteps` Build → Install → Launch → Attach; scheme · target · checkout | Stop | the run bar |
| Build failed | `BuildStore`, not seen | 2 | red hammer, the error count | the failed step in red; the first error with `file:line` | Fix with AI, Show Errors | the run bar |
| Build finished | `ActivityLog`, kind `build` | 4 | — | announce line | — | the run bar |
| Tests run | `TestRunsStore` | 3 | test icon | scheme · simulator · the step | Stop | Worktrees |
| Tests failed | `TestRunsStore`, not seen | 2 | red test icon, the failed count | "3 of 214 failed", the first failed test | Fix with AI, Open | the worktree |
| Tests passed | `ActivityLog`, kind `tests` | 4 | — | announce line | — | the worktree |
| AI session waits for a permission | the live session state (a later feature) | 1 | orange AI mark, the count of waiting sessions | the session name, the checkout, one line about the request | Open Session | the terminal of the session |
| AI session waits for an answer | the same | 1 | the same | the same | Open Session | the terminal of the session |
| AI session finished its turn | the same | 4, until seen | green AI mark, the count | the session name, how long the turn was | Open Session | the terminal of the session |
| Checks of my request failed | `OpenPullRequestsStore.failedOwnRequestIDs`, not seen | 2 | red mark, the request number | the request title, up to two failed job names, the stages as `FlowSteps` when they are in memory | Open Request, Fix with AI | the request |
| A job waits for approval | `CIWatchStore.onHoldJobNames` | 1 | orange pause mark | the job name and the request | Open Request | the request, where Approve is |
| Checks passed, a review came, a request was merged, a review is asked | `ActivityLog`, kinds `requestChecksPassed`, `requestReviews`, `requestClosed`, `reviewRequests` | 4 | — | announce line | — | the request |
| The app crashed on a simulator | `ActivityLog`, kind `crashes` | 2 | red mark | the crash line | Fix with AI, Open | the run bar |
| DevHub update is ready | `UpdateStore` `.available` | 4 | — | announce line, once per update | — | the update card |
| DevHub update runs | `UpdateStore` `.running` | 3 | arrow icon | `FlowSteps` Getting changes → Building → Installing | — | the update card |
| DevHub update failed | `UpdateStore` `.failed` | 2 | red arrow icon | the message | Open | the update card |

Rules:

1. The compact view shows the first item. When there are more items, the expanded view lists the others as one-line rows under the first one (at most three; then "+N more"). A click on a row makes it the first.
2. Announce lines wait in a queue: one at a time, 4 seconds each, at most three in the queue. Lines of the same kind that wait are joined ("3 sessions finished").
3. A build that the owner starts is not announced: the compact view is enough. A new item of rank 1 or 2 is announced once.
4. The words follow the host (`CodeHostWords`): "merge request" and "pipeline" on GitLab.
5. Sessions that work and need nothing are not an item. Their count is one grey line at the bottom of the expanded view ("3 sessions working"). With this rule the island is empty most of the time, and it means something when it shows.
6. The island shows nothing that is not about the work in a project: no clipboard, no media, no volume, no system numbers.
7. Any other long operation of `OperationLog` (a fetch, a worktree bootstrap, a script) is not an item in the first form. It can be added later as rank 3 for an operation with Stop that runs longer than 10 seconds.

The AI items need the feature "live state of AI sessions", which another session plans. The island reads nothing itself. It needs this from that feature, as state of an observable store that changes at most once a second: for every live session a stable ID, a name to show, the tool, the state (works, waits for a permission, waits for an answer, finished), the time of the last change, the checkout path, and an action that brings the terminal of the session to the front.

### D5. Interaction

1. **Hover.** When the pointer rests on the island for 0.3 seconds, the expanded view opens. When the pointer leaves, it closes after 0.4 seconds. The delay stops an open by accident while the pointer moves to a menu. The window tracks the pointer only inside its own frame (`NSTrackingArea` or `.onHover`); there is no global event monitor.
2. **Click.** A click on the item (compact, announce line or expanded, outside a button) shows DevHub at the place of the item: `AppWindows.show()` and `AppActions.open(_:)` with the `ActivityTarget` of the item. This is the same path as a click on a macOS notification.
3. **Actions.** The expanded view has at most two buttons and the hide button.
   - Stop: `BuildStore.cancel()` or `TestRunsStore.cancel(worktreeID:)` through new `AppActions.stopBuild()` and `stopTests(worktreeID:)`.
   - Fix with AI: the button of ADR 025 (`AILaunchButton`, the short form) for the touchpoints `buildErrors`, `failedTests`, `crash` and `ciChecks`. A click launches at once with the defaults, through the launch code of phase 3a. The launch card and the tool menu are not shown on the island: a popover does not work from a panel that is never key. The hint says which tool starts and in which checkout.
   - Open Session: the action of the live session feature.
   - Open, Show Errors, Open Request: the click of point 2.
4. **What the island never does.** It does not approve a CI job, merge, or answer a permission request of an AI session. These actions change something outside the Mac or need a confirmation, and DevHub confirms inside its own rows.
5. **Hide and turn off.** The ✕ button of the expanded view hides the item until its state changes. A right click on the island opens a menu: "Hide for 1 Hour", "Turn Off the Island", "Island Settings…". "Turn Off the Island" sets the switch of D7 to off, so the owner can turn the island off at the place where it shows. "Hide for 1 Hour" keeps a time in memory; the island compares it on the next change and starts no timer.
6. Every icon button has a hover hint (`.hint`), as in the panel.

### D6. Responsiveness

The island follows the UI rule of `AGENTS.md`: no heavy work on the main thread.

1. **No timer.** The island changes only when a store changes. `IslandSnapshotReader` reads the stores inside `withObservationTracking`, the way `AppWindows.updateStatusLabel()` does, and builds a small value `IslandSnapshot`. A snapshot that equals the last one is dropped before the store.
2. **Nothing runs when there is nothing to show.** The window is ordered out. With the setting off, or on a Mac without a notch screen, nothing of the island is created at all: no window, no reader.
3. **Two delays only**: the 4 seconds of an announce line and the hover delay. Each is one `Task.sleep(for:clock:)` on an injected clock, and a change cancels it.
4. **No animation that repeats.** No pulse, no spinner, no clock that counts, no `TimelineView`. A running item shows a still icon and its step. The view animates once when it changes: appear, open, close, another item, with `Motion.standard` (0.22 s) and `Motion.fast`.
5. **A build line is not a change.** The snapshot holds the run step, not the progress number, so a build that prints a thousand lines changes the island four times.
6. **The model is built in the store**, not in `body`. `IslandModel` is `Equatable`; the view tree has about fifteen views.
7. **Off the main actor**: the measure of the menu bar items (D3). The read of `NSScreen` is a few properties and stays on the main actor.
8. **The check.** The bench of ADR 022 D14 with the island on and a mock build running is not worse than the baseline. By hand: with the island on and nothing to show, the "Idle Wake Ups" of DevHub in Activity Monitor are the same as with the island off.

### D7. Settings

Settings → General gets a section "Island".

| Setting | Values | Default |
|---|---|---|
| Show work status at the notch | on, off | on |
| Show | Builds and tests · AI sessions · Requests and CI · DevHub updates (four switches) | all on |
| Announce new events for 4 seconds | on, off | on |

1. The island is on by default. This is the owner's decision of 2026-12-05. The switch in Settings and "Turn Off the Island" in the right-click menu turn it off.
2. On a Mac without a notch screen the section shows one grey line: "This Mac has no screen with a notch. DevHub shows the same states in the menu bar icon."
3. A headless run does not create the island: a launch with `DEVHUB_SNAPSHOT`, `DEVHUB_SCROLL_BENCH` or by `Scripts/smoke.sh` leaves it off unless `DEVHUB_ISLAND` is set. So the pictures and the bench numbers of the other phases do not change.
4. The fields live in `AppSettings` (Domain) with defaults, so old saved settings still decode.

### D8. The menu bar icon and phase 16

The island adds to phase 16. It replaces no part of it.

- The menu bar icon stays the signal that is always there: on every screen, on a Mac without a notch, with the island off, and while the island is hidden. Its dot, its hint and its title do not change.
- Phase 16 adds the line "<project> · <branch> · N changed" to the hint and the optional branch in the title. The island does not show the branch: that is a fact that lasts, not an event.
- The order of the states is the same in both places (building, failed, checks failed, job on hold). `StatusItemState` keeps its own small rule; a test of `IslandPolicy` pins the same order.
- A macOS notification and an announce line can both show for one event. The first form keeps both (owner decision). Whether the island should replace the notification is decided after some days of use.

### D9. Limits and failure

| Case | What happens |
|---|---|
| A Mac without a notch, or the lid is closed | No island. The menu bar icon and the notifications work as before |
| A second monitor | The island stays on the built-in screen. The owner who looks at the other monitor has the menu bar icon and the notifications |
| A full-screen app on the notch screen | The strip next to the notch is black there. The island shows the same way. When the user pulls the menu bar down, the island is over it, as on the desktop |
| A hidden menu bar | The island shows the same way; the strip next to the notch belongs to no window |
| A change between desktops | The window may move with the desktop for half a second. Accepted; no private function is used |
| Stage Manager, Mission Control | The window is `.stationary` and `.ignoresCycle`, so it is not a window of a stage and not a thumbnail. To check in step 0 |
| A new resolution or scale | The frames are computed again from `NSScreen` |
| Apple changes the notch | When the two side areas are missing, the screen counts as "without a notch". When the notch has another size, the frames follow it |
| macOS shows something of its own at the notch | The owner turns the island off. Nothing else depends on it |
| A macOS version | DevHub needs macOS 26.4. Every API here exists since macOS 12 or 14 |
| A failure inside the island | It is logged once to `ActivityLog`, and the island is not shown until the next start |

Permissions: none. The island needs no Accessibility, no Screen Recording, no Input Monitoring and no Automation. An ad-hoc build that is rebuilt loses nothing.

## Layers and files

AppKit stays where it is today: the window code in Presentation `Shell/`. Nothing of the island is in `DevHubData`, and there is no new port, because the island reads only stores that exist.

| Layer | Added or changed |
|---|---|
| Domain | `AppSettings`: `showsIsland`, `islandKinds`, `islandAnnounces`; `IslandKind` in `Models/` |
| UI | `Theme.island` |
| Presentation `Features/Island/` | `IslandStore` (the items, the queue of announce lines, the view state, hide, seen); `Models/`: `IslandSnapshot`, `IslandItem`, `IslandPolicy`, `IslandAnnouncePolicy`, `IslandModel`, `IslandMapper`, `IslandAction`, `IslandScreenFacts`, `IslandGeometry`, `IslandFrames`; `Views/`: `IslandView`, `IslandCompactView`, `IslandAnnounceView`, `IslandExpandedView`, `IslandItemRow`, `IslandShape` |
| Presentation `Shell/Island/` | `IslandPanel` (the `NSPanel`), `IslandPresenter` (owns the panel and the hosting view, sets the frames, orders in and out), `IslandScreenReader` (`NSScreen` to `IslandScreenFacts`), `IslandMenuBarProbe` (the free room on the right), `IslandSnapshotReader` (the stores to `IslandSnapshot`), `AppWindows+Island.swift` |
| Presentation, other | `AppActions.stopBuild()`, `stopTests(worktreeID:)`; `SettingsStore.onIslandChange`; one section view in `Features/Settings/` |
| Wiring | `PresentationAssembly` (one store), `StoreHarness`, `AppActions`, `DebugLaunch` (the switches below). No new `AppEvent`, no new port, no change of `Ports` or `UseCases` |
| Composition | `DEVHUB_ISLAND=<state>` shows one state from the mock data; `DEVHUB_ISLAND_SCREEN=notch\|plain` gives fixed screen facts; `DEVHUB_ISLAND_SNAPSHOT=<png>` writes the island view to a file without a window on screen. A headless run without `DEVHUB_ISLAND` creates no island (D7) |

`IslandStore` holds no store of another feature. It gets `IslandSnapshot` values from the reader in `Shell/`, and it reads `ActivityLog`, `Notifier` and `SettingsStore`, which are shared objects.

Tests: `IslandPolicyTests` (a table of ranks, one first item, hidden, seen, a kind that is off), `IslandAnnouncePolicyTests` (which event gives a line, joined lines, the queue limit), `IslandMapperTests` (every item kind, the steps, the actions, the words of the host; no assertion on clock text), `IslandGeometryTests` (a notch screen, a screen without a notch gives no frames, another scale, the text area cut to the free room, less than 34 pt of room, the expanded frame inside the screen), `IslandStoreTests` over `StoreHarness` with a test clock (a line shows 4 seconds; the hover delay; no line while the panel is shown; a failure stays until seen; hide until the state changes; "Hide for 1 Hour" without a timer; "Turn Off the Island" writes the setting), the codec of `AppSettings` with old data (the island is on). Views have previews.

Size: about 23 source files, about 1,200 lines, and about 8 test files. The island of the open-source app is about 40,000 lines; this one is small because it has one job and no sections of its own.

## Risks

| Risk | What limits it |
|---|---|
| The island covers a menu title or a menu bar item | D3: the right side only, cut to the measured room |
| The island is on by default, so a new user sees a window that they did not ask for | It shows only while an item exists; "Turn Off the Island" is in its own right-click menu; the Settings switch |
| The measure of the menu bar items does not work on some macOS version | The text area is not shown; the icon area stays. Step 0 checks it on macOS 26.4 |
| The window moves during a change between desktops | Accepted. The island is on screen only while an item shows |
| A click on the island takes the keyboard focus | `.nonactivatingPanel`, never key. Step 0 checks a SwiftUI button in such a panel |
| The expanded view opens by accident | The 0.3 s delay; the island is on screen only with an item; the hover can be the only way to open, and a click still works |
| Two signals for one event (island and notification) | D8: both stay in the first form; decided again after some days of use |
| The owner looks at another monitor | The menu bar icon and the notifications stay |
| A screen share shows the names of sessions and requests | The same text is in the notifications today. `sharingType = .none` is checked in step 0; when it still works on macOS 26, the island sets it |
| Another notch tool runs on the same Mac | Two islands at one place. The owner turns one off |
| Extra work on the main thread | D6, with the bench and the idle check |
| The AI items depend on a feature that does not exist yet | The island ships without them first (step 1) and gets them in step 2 |

## Rejected

- Private functions of the window server for an own space, and the private appearance method for glass. The island needs neither: it is black, and a short move during a desktop change is accepted.
- Code or structure of the open-source app. Its licence is GPL-3.0, and its island has sections (media, files, system numbers) that are not about a project.
- An island that always shows something (a clock, the usage, the branch). It would cover the menu bar all day. The menu bar icon and its title do this.
- The compact view under the notch. It would cover the centre of the title bar of the front window, where Xcode shows its own activity.
- The left side area, alone or together with the right one. It cannot be measured without the Accessibility permission. It can come later as a choice in Settings.
- The Accessibility permission to measure the menus. The island must need no permission.
- A global event monitor for the pointer.
- A pulse, a spinner, a clock that counts, or a progress bar that moves with every build line.
- Allow or deny a permission request of an AI session from the island. DevHub would have to type into a terminal.
- Approve a CI job or merge from the island.
- One island per screen, or an island that follows the pointer between screens. One window with one place is the simple form; it can come later.
- A second menu bar item with a text. macOS hides menu bar items when the strip is full, and on a notch screen that happens first.
- Clipboard, media, volume and system numbers on the island.

## Changes for the redesign plan

This ADR does not edit `docs/ui-redesign-plan.md` or ADR 022: the task of this session did not allow it. The text below is written against the plan as it is on `main` after phase 1a, and it can be copied as it is.

**Order table** (section 1 of the plan, and the D15 table of ADR 022 without the branch, wiring and size columns):

| # | Phase | Branch | After | Wiring | Size |
|---|---|---|---|---|---|
| 18 | Clean-up | `ui/cleanup` | 9 to 16a, 19 | no | small |
| 19 | Notch island: window, builds, tests, requests and CI, updates (ADR 026) | `feat/island` | 13, 16, 16a | yes | medium |
| 19a | Notch island: AI sessions (ADR 026) | `feat/island-ai` | 19, the feature "live state of AI sessions" | yes | small |

**Schedule.** Wave 8 becomes "16a, 17; then 19 when 16a is in `main` (phase 17 may still run)". Wave 9 stays phase 18. A new last row: "after the redesign: 19a, when the feature "live state of AI sessions" is in `main`". The island trial is not a phase and is in no wave: it runs once after the bench runs of wave 2, when the orchestrator gives the start.

**Wiring order.** 1, 3, 3a, 7, 8, 14, 15, 16, 19; phase 19a comes after the redesign.

**Why the phases wait.**

- Phase 19 waits for phase 13, because the run step and the run flow mapper of the Run bar are made there and the island shows the same chain.
- It waits for phase 16, because phase 16 changes `SettingsStore`, the menu bar files and the wiring files, and two wiring phases never run at the same time.
- It waits for phase 16a, because both add a section to the Settings screen. It edits no diff view, so it runs next to phase 17.
- Phase 18 (clean-up) waits for phase 19: both touch `Theme.swift` and the wiring files.

**No shared files.** Phase 19 owns the new folders `Features/Island/` and `Shell/Island/` and the token `Theme.island`. The menu bar icon (`StatusItemState`, `StatusItemImage`, `StatusItemHint`, `StatusItemTitle`) stays with phase 16; the island changes none of it.

### Brief of phase 19. Notch island

**Branch** `feat/island`. **After** phases 13, 16 and 16a, and the island trial. **Wiring** yes. **Size** medium (about 23 new source files, about 8 changed files, about 8 test files).

**Goal.** While something of the work needs the owner or runs, a small black area at the right of the notch shows it: an icon and a short text. A hover opens the details with the step chain and the actions. A click opens DevHub at the place. With nothing to show there is no window and no work. The island is on by default; the owner turns it off in Settings or in the right-click menu of the island.

**Skills.** `panel-window`. Read this ADR in full, with the answers of the island trial, and ADR 022 D8, D10, D11 and D14.

**Folders.** New: `Features/Island/` and `Shell/Island/`. Changed: `Shell/AppWindows.swift` (the start, the reaction to the setting), `Shared/SettingsStore.swift`, `Sources/DevHubDomain/Models/AppSettings.swift` and the new model `IslandKind`, one new section view in `Features/Settings/` and its line in the Settings screen, `Sources/DevHubUI/Theme.swift` (the token `Theme.island` only), the wiring files (`PresentationAssembly`, `StoreHarness`, `AppActions`, `DebugLaunch`). Nothing in `DevHubData`. Nothing of the menu bar icon.

**Do.**

1. `IslandScreenFacts` and `IslandGeometry` (D2, D3) as pure code, with their tests first: the notch rectangle, the compact frame at the right of the notch, the text area cut to the free room, the announce line, the expanded frame inside the screen, no frames on a screen without a notch.
2. `IslandPanel` and `IslandPresenter` (D1). The presenter exists only while the setting is on and the Mac has a notch screen. The window is ordered out while there is no item.
3. `IslandScreenReader` (`NSScreen` to facts; read again on `didChangeScreenParametersNotification`) and `IslandMenuBarProbe` (the free room at the right of the notch, off the main actor). When the trial said that the probe does not work, the island shows the icon area only.
4. `IslandSnapshot`, `IslandSnapshotReader`, `IslandPolicy`, `IslandAnnouncePolicy` and `IslandStore` (D4, D6). The reader works like `AppWindows.updateStatusLabel()`: `withObservationTracking`, no timer. The snapshot holds the run step, not the progress number. The store takes an injected clock for the 4 seconds of an announce line and for the hover delay.
5. `IslandMapper` and `IslandModel`: icon, `Tint`, the short text (at most 5 characters), the title, the detail, the `FlowStep` list, the actions. The build chain comes from the run flow mapper of phase 13, the update chain from `UpdatePhase`. The words follow `CodeHostWords`.
6. The views: the compact view, the announce line and the expanded view as three states of one `IslandView`, in the dark scheme, with `Motion.standard` and `Motion.fast` on a change only. Check `FlowSteps` on the black background in a preview; a wrong colour there goes into the report, and `DevHubUI` is not edited for it.
7. The click and the actions (D5): `AppWindows.show()` and `AppActions.open(_:)` with the `ActivityTarget` of the item; `AppActions.stopBuild()` and `stopTests(worktreeID:)` (new); Open; "Fix with AI" as `AILaunchButton` in the short form. No launch card and no tool menu on the island.
8. The right-click menu: "Hide for 1 Hour" (a time in memory, compared on the next change, no timer), "Turn Off the Island" (writes the setting), "Island Settings…". The ✕ button hides one item until its state changes.
9. The Settings section "Island" (D7).
10. The debug switches `DEVHUB_ISLAND=<state>`, `DEVHUB_ISLAND_SCREEN=notch|plain` and `DEVHUB_ISLAND_SNAPSHOT=<png>`. A headless run (`DEVHUB_SNAPSHOT`, `DEVHUB_SCROLL_BENCH`, `Scripts/smoke.sh`) creates no island unless `DEVHUB_ISLAND` is set.

**Do not.** No private API and no `dlsym`. No global event monitor. No timer and no animation that repeats (no pulse, no spinner, no clock that counts). No new port, executable or host. No AI session items (phase 19a). No approve, merge or answer to an AI permission request from the island. No left side area and no island on a screen without a notch.

**Tests.** The list in "Layers and files", and `AppActionsTests` for the two stop methods. `IslandPolicyTests` also pins that the order of building, failed, checks failed and job on hold is the order of `StatusItemState`.

**Smoothness.** The bench of ADR 022 D14 with `DEVHUB_ISLAND=build` on the mock ports against the baseline without the island. By hand: with the island on and nothing to show, the "Idle Wake Ups" of DevHub in Activity Monitor are the same as with the island off; a mock build changes the island only when the run step changes.

**Pictures.** With `DEVHUB_ISLAND_SNAPSHOT`, so no window takes the focus: every item of the table in D4 in the compact view and in the expanded view, and one announce line. `settings` with the new section. One look at the real window with `Scripts/run.sh` at the end of the work: the place at the notch, the hover, the click, the right-click menu, a full-screen app.

**Documents.** A new page `docs/features/island.md`; `docs/features/settings.md`; the skills `panel-window` (the island window and its rules) and `build-and-run` (the switches); `docs/ARCHITECTURE.md` (the folder `Shell/Island/`); `docs/STATUS.md`; `CHANGELOG.md`.

### Brief of phase 19a. Notch island: AI sessions

**Branch** `feat/island-ai`. **After** phase 19 and the feature "live state of AI sessions" (its own plan). **Wiring** yes. **Size** small (about 12 files).

**Goal.** The island shows an AI session that waits for a permission or for an answer, and a session that finished its turn.

**Skills.** `panel-window`. Read D4 and D5 of this ADR.

**Folders.** `Features/Island/` (the snapshot, the policy, the mapper, their models), `Shell/Island/IslandSnapshotReader.swift`, the wiring files (`AppActions` when the action that brings the terminal to the front is not there yet, `DebugLaunch` for the new states).

**Do.**

1. The snapshot gets the live sessions from the store of the session feature: ID, name, tool, state, the time of the last change, the checkout path. The island reads no file itself.
2. The items: "waits for a permission" and "waits for an answer" (rank 1, until the cause ends), "finished its turn" (rank 4, stays until seen). The compact view shows the AI mark and the count of sessions in that state.
3. The action "Open Session" brings the terminal of the session to the front, with the action of the session feature.
4. Sessions that work and need nothing are not an item. Their count is one grey line at the bottom of the expanded view.
5. The kind "AI sessions" of the Settings section turns these items off.
6. `DEVHUB_ISLAND=aiWaits` and `aiDone` for the pictures.

**Tests.** The policy (the rank of each session state; several waiting sessions give one item with a count; a finished session leaves after it was seen; the kind switch). The mapper (the texts and the action of each state). The store (a session that goes from "waits" to "works" removes the item without an announce line).

**Smoothness.** The bench. By hand: five mock sessions that change state once a second change the island at most once a second.

**Pictures.** The two states in the compact view and in the expanded view, and the grey count line.

**Documents.** `docs/features/island.md`, `docs/features/ai.md`.

### Brief of the island trial (step 0)

**Branch** `experiment/island-trial` from `main`. Not merged, not pushed. **After** the bench runs of wave 2, when the orchestrator gives the start. **Wiring** no. **Size** small (two or three files).

**Goal.** Answer the eight facts of "Steps and time" on the owner's Mac, each with a yes or a no, before phase 19 is built on them.

**Rules.** This is throwaway code: the rules of the plan about tests, pictures, documents and the bench do not apply. The project rules about private API, permissions, dependencies and anonymity do apply. The trial opens a real window at the notch, so it runs only when no bench and no picture run of another session is active, and the owner is at the Mac.

**Do.**

1. A Debug-only switch `DEVHUB_ISLAND_TRIAL=1` that shows one `NSPanel` with the properties of D1 at the right of the notch, with a fixed icon and text, a black card under the notch on hover, and one SwiftUI button that writes a line to the log.
2. The frame comes from `NSScreen.safeAreaInsets`, `auxiliaryTopLeftArea` and `auxiliaryTopRightArea`.
3. One call of `CGWindowListCopyWindowInfo` that logs the free room between the notch and the first menu bar item.
4. Check by hand, with the owner: the panel is over the menu bar and stays in its place; the button works on the first click and the front app keeps the keyboard; the hover works under the notch; no permission dialog shows; a full-screen app; a change between desktops, Mission Control and Stage Manager; the window mode hides DevHub and the panel stays; a screen share with `sharingType = .none`.

**Report.** One message: the eight answers with one line each about what was seen, the branch and its last commit. A "no" on fact 1, 2 or 5 stops phase 19 until the owner decides.

## Results of the island trial (2026-12-05)

Branch `experiment/island-trial` (local, not merged), macOS 26.4, the laptop screen and an external 3440 × 1440 display without a notch. Every fact of "Steps and time" is a yes, so nothing stops phase 19.

| # | Fact | Result |
|---|---|---|
| 1 | A panel at `.statusBar` draws over the menu bar and AppKit does not move it | yes (frame 219 × 32 at level 25) |
| 2 | A SwiftUI button in a panel that is never key works on the first click, the front app keeps the keyboard | yes (the hosting view returns `acceptsFirstMouse` true) |
| 3 | Hover works under the notch | yes (`NSTrackingArea` with `.activeAlways`) |
| 4 | `CGWindowListCopyWindowInfo` gives the menu bar item bounds without a dialog | yes (all items belong to Control Center on macOS 26, no names; 3 ms) |
| 5 | The panel shows over a full-screen app and over the pulled-down menu bar | yes |
| 6 | Desktops, Mission Control, Stage Manager | yes: it stays in place, is not a thumbnail and not part of a stage |
| 7 | The panel stays after `NSApp.hide(nil)` | yes (`canHide` false) |
| 8 | `sharingType = .none` keeps it out of a screen share | yes, in a screenshot and in the owner's screen share |

The capsule on the external display was visible at the top centre, covered no menu (the app menus ended near x 360 of 3440, the first status item was 772 pt to the right), and the hover card, the keyboard and a full-screen app were fine. The owner checked steps 2, 3, 5, 6 and 8 by hand.

The free room right of the notch on the owner's laptop is 23 pt, less than the 34 pt of D3, so there only the announce line and the card show; the owner accepts this, because they work on the external display most of the time. `safeAreaInsets.top` is 32 while the menu bar strip is 33 pt on that laptop.

**What phase 19 changes because of the trial:**

1. **A screen without a notch gets a capsule** centred in its menu bar strip. Height: `frame.maxY - visibleFrame.maxY` (30 pt on the external display), or `NSStatusBar.system.thickness` while the menu bar is hidden. Width: icon 34 + text up to 64 + 14. Centre: `screen.frame.midX`; the card opens centred under it. Before it shows, `CGWindowListCopyWindowInfo` must find no status item (layer 25) under the capsule; else the capsule moves left of the first item, or there is no compact view. The app menus on the left cannot be measured; on a narrow screen (1440 pt or less) the capsule may cover a long app menu, so phase 19 adds a rule for that width.
2. **Which display:** one island, on the display with the active menu bar (owner decision). Settings → Island → "Show on": Active display (default), Notch display only, Off.
3. **Following the active display without a timer and without Accessibility:** listen to `NSWorkspace.didActivateApplicationNotification`, `NSWorkspace.activeSpaceDidChangeNotification` and `NSApplication.didChangeScreenParametersNotification`; on each, take `NSScreen.main`, and while DevHub is not active fall back to the screen under `NSEvent.mouseLocation`. Not proven yet: the window list has one "Menubar" window per screen with the same alpha, so it cannot tell the active one, and during the trial `NSScreen.main` was the external display, which was also `screens[0]`. Phase 19 checks first, with the owner, that `NSScreen.main` follows a click on the other display while DevHub is in the background.
4. **One panel that moves between screens**, not one panel per screen.
5. Keep from the trial: `acceptsFirstMouse` true on the hosting view, `NSTrackingArea` with `.activeAlways`, `sharingType = .none`.

## Steps and time

Time means the work time of one AI session, with builds and tests.

| Step | What | Time |
|---|---|---|
| 0 | The trial on a local branch that is not merged: a black panel at the notch with fixed text. It answers the open facts on the owner's Mac (the list below). The owner looks at it once | 45 to 60 minutes |
| 1 | Phase 19: the window, the geometry, the measure of the right side, the items for builds, tests, requests, CI, crashes and updates, the settings, the tests, the documents | 3 to 4 hours |
| 2 | Phase 19a: the AI items, after the live session feature | 1 to 1.5 hours |
| 3 | After some days of use: the notification question, other long operations as items | about 1 hour |

What step 0 must answer, each with a yes or a no:

1. A panel at the level `.statusBar` with the frame inside the menu bar strip draws over the menu bar on macOS 26.4, and AppKit does not move it.
2. A SwiftUI button in a panel that is never key works on the first click, and the front app keeps the keyboard.
3. The hover works while the pointer is under the notch itself.
4. `CGWindowListCopyWindowInfo` gives the bounds of the menu bar items of other apps without a permission dialog.
5. The panel shows over a full-screen app on the notch screen.
6. What the panel does during a change between desktops, in Mission Control and with Stage Manager on.
7. `NSApp.hide(nil)` leaves the panel on screen with `canHide = false`.
8. `sharingType = .none` keeps the panel out of a screen share.

A "no" on point 1, 2 or 5 goes back to the owner before phase 19. A "no" on point 4 means the icon area only. The other points change a detail, not the plan. The answers are written into this ADR as a new section, in a commit on `main`; the trial code stays on its branch.

## Owner decisions

The owner answered the questions of this ADR on 2026-12-05.

| # | Question | Decision |
|---|---|---|
| 1 | Is the island off by default? | No. The island is **on** by default. The advice was "off"; the owner chose "on". The switch in Settings stays |
| 2 | One side or both? | The right side only. The owner also wants to turn the island off from its own menu: the right-click menu keeps "Turn Off the Island" and "Hide for 1 Hour" |
| 3 | The announce line under the notch for 4 seconds? | Yes, with a switch |
| 4 | A session that finished: until seen, or 4 seconds only? | Until seen |
| 5 | Show the count of working sessions all the time? | No |
| 6 | A screen without a notch: nothing or the capsule? | Nothing at first; changed after the island trial: a capsule centred in the menu bar of a screen without a notch, and the island shows on the display with the active menu bar (Settings: Active display, Notch display only, Off) |
| 7 | Step 0 now? | Yes, after the bench runs of wave 2. The orchestrator gives the start |
| 8 | Keep the macOS notification when the island shows the event? | Yes, keep both at first |

## Step log

| Commit | What it did |
|---|---|
