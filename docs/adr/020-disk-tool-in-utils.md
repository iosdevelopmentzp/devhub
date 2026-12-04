# ADR 020. Disk tool in Utils

Date: 2026-12-04. Status: accepted, done (see the step log).

## Context

Settings → Disk (ADR 007 D7) listed eight kinds of Xcode folders with one "Delete…" button per line. The owner's wish (2026-12-04): a tool in Utils that frees disk space on the Mac, with a scan, safe practices and a clear screen.

Facts checked on this Mac (2026-12-04):

- The scan of ADR 007 found about 60 GB. The folders it did not read held about 100 GB more: simulator data 49 GB (`dataPathSize` of `xcrun simctl list devices -j`, 11 simulators over 100 MB), the preview simulators 9 GB (`~/Library/Developer/Xcode/UserData/Previews/Simulator Devices`), the shared caches in the DerivedData root 9 GB (`ModuleCache.noindex`, `SourcePackages.noindex`, `SymbolCache.noindex`), the documentation cache 2 GB, the simulator logs 1.4 GB (`~/Library/Logs/CoreSimulator`).
- `xcrun simctl --set previews list` and `--set testing list` read the device sets of the previews and of the parallel test clones (`~/Library/Developer/XCTestDevices`). `simctl` deletes a device of a set only when it is shut down.
- `~/Library/Developer/CoreSimulator/Caches` is empty on Xcode 26: the dyld caches of the runtimes are in `/Library/Developer`, which needs an administrator. DevHub does not touch them.
- A common rule of the guides and of the Apple developer forum: delete DerivedData and caches freely while Xcode does not build; manage simulators through `simctl`, not by deleting their folders; keep an archive that may be needed for the symbols of a shipped build.
- The free space that Finder shows is `volumeAvailableCapacityForImportantUsage` (it counts purgeable space).

## Decisions

### D1. Place

1. The tool is `UtilityID.disk` ("Disk") in Utils, after Tickets. The Disk section of Settings is one row with "Open Disk".
2. The port stays `DiskCleanupRepository`. It gets `status()`: the volume of the home folder and whether Xcode runs (`pgrep -x Xcode`).

### D2. What is scanned

| Area | Kind | Safety | Delete runs |
|---|---|---|---|
| Xcode | DerivedData of deleted projects | leftover | `rm -rf --` |
| Xcode | DerivedData by project (one line each) | regenerated | `rm -rf --` |
| Xcode | Shared build caches: the `*.noindex` folders of the DerivedData root | regenerated | `rm -rf --` |
| Xcode | Documentation cache, Xcode cache | regenerated | `rm -rf --` |
| Xcode | Device support files (one line per version) | regenerated | `rm -rf --` |
| Xcode | Archives (one line per `.xcarchive`, with version and date) | review | `rm -rf --` |
| Simulators | Unavailable simulators | leftover | `xcrun simctl delete unavailable` |
| Simulators | Preview simulators, test simulator clones | regenerated | `xcrun simctl --set <previews\|testing> shutdown all`, then `delete all` |
| Simulators | Simulator logs | leftover | `rm -rf --` |
| Simulators | Simulator data (one line per simulator over 100 MB) | review | `xcrun simctl erase <udid>` |
| Simulators | Simulator runtimes (one line each) | review | `xcrun simctl runtime delete <id>` |
| Package managers | SwiftPM, CocoaPods, Carthage, Homebrew downloads, npm, Yarn, pip, Gradle, Go build | regenerated | `rm -rf --` |

An empty folder gives no line. A booted simulator is listed but cannot be selected or erased.

### D3. Safety

1. Three levels (`DiskCleanupSafety`, chosen by `DiskCleanupPolicy.safety(of:)`): `leftover` (nothing uses the files), `regenerated` (the tool makes or downloads them again), `review` (something is lost that does not come back by itself). The row shows the level as a tag.
2. The first scan selects only the leftovers. "All Safe" selects the leftovers and the regenerated files. Nothing selects a `review` line but the user.
3. `DiskCleanupPolicy.isRemovable` stays the only gate before `rm`. The roots are the DerivedData folder, `~/Library/Developer/Xcode`, `~/Library/Caches`, `~/Library/Logs/CoreSimulator`, `~/.npm` and `~/.gradle`.
4. Simulators are deleted and erased only through `simctl`.
5. While Xcode runs, the screen shows a notice, and every confirmation that touches a folder Xcode writes names the risk. DevHub does not block the delete: only the user knows whether a build runs.
6. Every delete asks first, inside the row or over the bottom bar, with the warnings of each kind. Files do not go to the Trash: the Trash is on the same volume, so nothing would be freed.
7. No new executable: `du`, `rm`, `pgrep` and `xcrun` were allowed already.

### D4. The screen

1. A card on top: the volume name, "free of total", a bar with three parts (other files, can be cleaned, selected), the found total and "Scan Again".
2. A list in three sections (Xcode, Simulators, Package managers) with the section total. A line has a selection box, an icon, the title with the safety tag, one detail line, the size, and on hover "Reveal in Finder" and Delete. A click on the line selects it. A kind with many items is a folded group with its own box (off, on, mixed).
3. A bar at the bottom: Select Recommended, All Safe, None; the count and the size of the selection; "Clean Selected…". The clean runs as one operation card, one item after another. A failed item does not stop the others.
4. A notice after a clean: the deleted size and the count, or the count of the failed deletes.

## Known limits

- The size of a clone on APFS and of a hard link counts in full, so the freed space can be smaller than the size shown.
- `simctl erase`, `simctl --set previews delete all`, `simctl --set testing delete all`, `simctl delete unavailable` and `simctl runtime delete` were checked by tests of the arguments only. No simulator was erased or deleted on this Mac in the session.
- The second device set folder that some Xcode versions leave next to the preview set (its name has `%20` in place of the space) is not read.
- pnpm stores and Cargo registries are not read: a pnpm store holds hard links into projects.

## Step log

| Commit | What it did |
|---|---|
| `ce8cbff` | The Disk tool: `UtilityID.disk`, `DiskCleanupView` with the volume card, the sections, the selection boxes and the bottom bar; `DiskCleanupRepository.status()`; the new kinds, areas, safety levels and presets in `DiskCleanupPolicy`; `SimctlDeviceDataParser`; the folder tables of `DiskFolderScanner`; `SelectionBox` in DevHubUI; the Disk section of Settings is a link. |
