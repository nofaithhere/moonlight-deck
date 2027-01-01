# Moonlight Deck: implementation plan

Companion to `2026-12-30-moonlight-deck-design.md`. Tasks are ordered; each
names the files it touches and how it is verified. Check a box when done.

Environment facts this plan relies on:

- Dev PC: Windows 11, Qt 6.10.0 msvc2022_64 at `C:\Qt\6.10.0`, Visual Studio
  2022, Git Bash. No WSL/Docker. Linux builds happen on GitHub Actions.
- Clone: `C:\Users\jordan.ellingson\Projects\moonlight-qt`, branch `deck`.
- Upstream CI already builds an AppImage on ubuntu-22.04 with no secrets.
- Host is Apollo; box art comes from the host `appasset` endpoint.

## Phase 0: repo, CI, local build

- [x] **0.1 Fork.** Create `nofaithhere/moonlight-deck` on GitHub as a fork of
  `moonlight-stream/moonlight-qt` (web UI "Fork" with a new name, or the API
  with a token). Locally: rename `origin` to `upstream`, add `origin` pointing
  at the fork, push `master` and `deck`.
  Verify: both branches visible on GitHub, Actions tab enabled.

- [x] **0.2 Trim CI.** Edit `.github/workflows/build.yml`: trigger on push to
  `deck` and on `v*` tags; keep only the version step and the
  `build-appimage` call; drop Windows, macOS, Steam Link jobs. Add a
  `release` job that runs on tags and attaches the AppImage to a GitHub
  release. `build-appimage.yml` stays as upstream.
  Verify: a push to `deck` produces a downloadable AppImage artifact.

- [x] **0.3 Install script.** `scripts/deck-install.sh`: fetch the latest
  release AppImage via the GitHub API, save to `~/Applications/Moonlight-Deck.AppImage`,
  `chmod +x`, and print the steps to add it as a non-Steam game (automated
  shortcut editing is a follow-up). Verify on the Deck in Desktop Mode.

- [x] **0.4 Local Windows build.** Run `setup-deps.ps1`, then from a VS 2022
  x64 developer shell: `C:\Qt\6.10.0\msvc2022_64\bin\qmake.exe moonlight-qt.pro`
  and `nmake release`. README asks for Qt 6.11; 6.10 is expected to work and
  this task confirms it. Write the exact commands to `docs/BUILDING-WINDOWS.md`.
  Verify: `Moonlight.exe` launches, shows the PC grid, pairs with Apollo.
  Done: `scripts/build-windows-dev.bat` + `docs/BUILDING-WINDOWS.md`. Qt 6.10.0
  installed via aqtinstall. Launch verified; pairing not yet (no host reachable
  from the dev PC).

## Phase 1: Milestone 1 fixes

- [x] **1.1 Platform detection.** Add to `app/backend/systemproperties.{h,cpp}`
  (already a QML singleton): `isSteamDeck` (DMI product name `Jupiter` or
  `Galileo`, or `SteamDeck` env), `isGamescope` (`GAMESCOPE_WAYLAND_DISPLAY`
  set or `XDG_CURRENT_DESKTOP` == `gamescope`), `isSteamOS` (`/etc/os-release`
  `ID=steamos`). Linux only; false elsewhere. Log the result at startup.
  Verify: log line on the Deck in Game Mode and Desktop Mode; false on Windows.

- [x] **1.2 Input debug logging.** Env `MOONLIGHT_INPUT_DEBUG=1`. In
  `SdlGamepadKeyNavigation::sendKey` log `synthetic key=<Qt::Key> t=<ms>`. In
  the filter from 1.3 log `native key=<Qt::Key> t=<ms> dropped=<bool>`.
  Verify: on the Deck, press B on the app grid and read the log. This decides
  whether the double-Escape theory is right before 1.3 is accepted.

- [x] **1.3 Input dedup filter.** New `app/gui/inputdedupfilter.{h,cpp}`.
  `sendKey` sets a static "inSyntheticSend" flag around `sendEvent` and records
  (key, timestamp) in a small ring. The filter, installed on the root
  `QQuickWindow` after `engine.load` in `app/main.cpp`, drops a KeyPress or
  KeyRelease that is not synthetic and matches a recorded key within 100 ms.
  Verify: debug log shows the second Escape dropped; B pops exactly one view.

- [x] **1.4 Root back action.** `StreamingPreferences`: enum `RootBackAction
  { RBA_NONE, RBA_CONFIRM, RBA_QUIT }`, property `rootBackAction`, key
  `rootbackaction`. Default: `RBA_NONE` when `isSteamDeck || isGamescope`,
  else `RBA_CONFIRM`. `main.qml` Escape and Back handlers at depth 1 switch
  on it. `SettingsView.qml` UI section gets a combo box.
  Verify: at the PC grid, B does nothing on the Deck by default; the setting
  changes the behavior; desktop behavior unchanged.

- [x] **1.5 Placeholder detection moves to C++.** `AppView.qml` detects
  placeholder art by comparing `Image.sourceSize` to known dimensions, which
  breaks once we set `sourceSize` for scaled decoding. Move it: in
  `BoxArtManager` read the cached file's size with `QImageReader::size()` and
  expose `boxartIsPlaceholder` from `AppModel`. Verify: an app with no art
  still shows the running/resume badge offset correctly.

- [x] **1.6 Thumbnail rendering.** `AppView.qml` Image: `sourceSize` bound to
  the cell art size times `Screen.devicePixelRatio`, `mipmap: true`,
  `smooth: true`, `asynchronous: true`; remove the `onSourceSizeChanged`
  resize hack. Verify: side-by-side screenshots at 1280x800 before and after;
  edges and text in box art are crisp.
  Note: cell sizes stay fixed in logical pixels; 1.7's scale factor handles
  larger displays, and 230 px cells already give five columns at 1280 wide.
  Screenshot comparison still pending (needs a reachable Apollo host).

- [x] **1.7 UI scale for TV.** In `app/main.cpp`, before `QGuiApplication`:
  if `QT_SCALE_FACTOR` is unset and the platform is gamescope or Steam Deck,
  read the primary display height with SDL and set `QT_SCALE_FACTOR` to
  `clamp(height / 800, 1.0, 2.7)`. The stream window is SDL, so it is not
  affected. Adjust `AppView` cell width so five columns fit a 1280 logical
  width. Verify: Deck handheld unchanged at 1.0; docked 4K shows the same
  layout at readable size.

- [ ] **1.8 Dialog gamepad nav (upstream #1118).** Reproduce on the Deck with
  `NavigableMessageDialog`. If D-pad left/right does not move between Yes/No,
  fix focus handling in the delegate. If it works, close the task with a note.

- [ ] **1.9 Tag deck-v0.1.0.** (Tags are `deck-v*`: the fork inherits upstream `v*` tags.) CI builds the release; install on the Deck via 0.3.
  Run the on-device matrix: Game Mode handheld, Game Mode docked, Desktop
  Mode. Record results in `docs/testing/testing-log.md`.
  Tag and release done 2026-12-31. The on-device matrix is still open; the
  step-by-step script is `docs/testing/deck-on-device-checklist.md`.

## Phase 2: Milestone 2 UI redesign

- [x] **2.1 Theme singleton.** `app/gui/Theme.qml` (QML singleton registered in
  `qml.qrc` with a `qmldir`): colors, spacing, radii, font sizes. Apply to
  `main.qml` background and toolbar first.
  Verify: app renders with the new palette, nothing else changes.

- [x] **2.2 Button hints bar.** `app/gui/ButtonHintsBar.qml` as the
  `ApplicationWindow.footer`. Shows A/B/X/Y glyphs with labels; each view sets
  a `hints` property it reads. Hidden when no gamepad is connected.
  Verify: labels update when switching views.

- [x] **2.3 Host pill row.** `app/gui/HostSwitcher.qml` driven by
  `ComputerModel`. Remembers the last host in a new preference
  `lasthostuuid`; auto-selects when exactly one host is online. Add-host and
  pairing flows move into a menu on the row (long-press X or the toolbar).
  Verify: start the app, the last host's games appear without a click.

- [x] **2.4 Hero area.** `app/gui/HeroPanel.qml`: blurred enlarged box art
  backdrop (`MultiEffect` blur), sharp art, title, HDR and running badges,
  Resume and Quit buttons bound to the current app. Reads the focused index
  from the grid.
  Verify: focus moves update the hero within a frame; Resume/Quit work.

- [x] **2.5 Focus-driven grid.** New `app/gui/GameGrid.qml` replacing the
  delegate visuals in `AppView.qml`: focused tile scales 1.08x with a glow,
  no tooltips, no names under tiles. Keep `NavigableItemDelegate` and the
  context menu. Verify: D-pad and stick navigation at 60 fps on the Deck.

- [x] **2.6 Home view.** `app/gui/HomeView.qml` composes 2.3, 2.4, 2.5 and
  becomes `initialView`. `PcView` remains reachable for first-run with no
  hosts. Verify: one screen from launch to stream for a paired host.
  Done 2026-12-31 (first pass). Verified locally with an unpaired host only;
  the paired/grid/hero path still needs a paired Apollo host to confirm.

- [x] **2.7 Settings pages.** Split `SettingsView.qml` into
  `settings/{Stream,Video,Audio,Input,UI}Page.qml` with a left rail and
  L1/R1 paging (map shoulder buttons to PageUp/PageDown in
  `sdlgamepadkeynavigation.cpp`). Same preference bindings.
  Verify: every setting still reads and writes the same key.
  Done 2026-12-31. Deviation: kept one file. The controls reference each
  other by id (FPS list depends on resolution, Advanced reads the bitrate
  slider), so the seven upstream GroupBoxes became pages of a `StackLayout`
  inside `SettingsView.qml` with an inline `SettingsPage` component and a
  rail. Bindings untouched. Three combo boxes skipped their init when
  `visible` was false; they now test `hasDesktopEnvironment` instead, since
  non-current pages are hidden. Verified on Windows: rail, PageDown paging,
  focus lands on the first control of each page.

- [x] **2.8 Dialogs.** Restyle `NavigableDialog` and `NavigableMessageDialog`
  via Theme: larger text, min width, PIN shown large and persistent in the
  pairing dialog. Verify: readable from a couch at 4K; gamepad nav intact.
  Done 2026-12-31 (first pass): themed surface, dimmed overlay, 280-480 px
  text column, `bigText` property used by both pairing dialogs for the PIN.
  Couch readability and gamepad nav still need the on-device pass (2.9).

- [ ] **2.9 Tag deck-v0.2.0.** Repeat the on-device matrix; update testing log.

## Phase 3: Apollo extensions

Background in `docs/research/2026-12-31-artemis-comparison.md`. Everything
here degrades to stock behaviour on Sunshine and GFE hosts.

- [x] **3.1 Permission bitmask.** `NvComputer` parses `Permission` from
  serverinfo (only trusted once paired, since Apollo sends 0 over HTTP) and
  exposes `hasPermission()`. `Session::validateLaunch` refuses up front with a
  message naming the host and the fix; a 403 from `launch`/`resume` maps to
  the same message. `ComputerModel` exposes `permissionHint`, shown by Home
  in place of the empty grid when List (or Launch and View) is missing.
  `NvHTTP::getAppList` drops Apollo's fake "Permission Denied" app.
  Done 2026-12-31. Verified on Windows against the paired Apollo host that
  serverinfo parsing works (virtual display items appear); the denied path
  needs a permission change in Apollo's web UI, see checklist item 18.

- [x] **3.2 Virtual display.** `virtualDisplay=1` launch parameter, sent only
  when the host reports `VirtualDisplayCapable`. Per-host toggle
  `useVirtualDisplay` persisted with the host ("Use virtual display" in the
  Home host menu and the Manage PCs menu) and a one-shot "Launch with virtual
  display" entry in the game options menu (Home and App views). Launch
  warning when `VirtualDisplayDriverReady` is false.
  Done 2026-12-31. Verified: both menu entries render, the toggle persists
  across restarts (registry value), stream launch with the flag is untested.

- [ ] **3.3 In-stream gamepad overlay menu.** Quit, disconnect, special keys,
  performance HUD. Touches `app/streaming`, needs explicit approval first.

- [ ] **3.4 Server commands.** Only after 3.3 exists to host them; requires a
  `moonlight-common-c` patch (`LiSendExecServerCmd`).

## Follow-ups (not scheduled)

- Automate adding the non-Steam shortcut in `deck-install.sh`.
- Rebase `deck` onto upstream `master` after each upstream release.
- Look at upstream #879 and #1152 once the UI work is done.
