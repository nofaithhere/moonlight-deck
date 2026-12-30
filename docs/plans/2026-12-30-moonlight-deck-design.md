# Moonlight Deck: design

Date: 2026-12-30
Status: approved

## Goal

A fork of moonlight-qt tuned for Steam Deck and Steam Machine, used with an
Apollo host. The streaming core stays upstream. The GUI layer is reworked.

User-reported problems with the stock Flatpak/AppImage on SteamOS:

- Box art looks low quality.
- The UI is poor for a gamepad on a 7" 1280x800 panel and on a TV.
- Pressing B ("back") sometimes drops the user out to the Steam menu.
- General buginess in Game Mode.

## Decisions

| Question | Decision |
| --- | --- |
| Form factor | Both: Deck handheld (1280x800) and Steam Machine on a TV (up to 4K). |
| Host | Apollo (Sunshine fork). Host already serves good box art. |
| Distribution | Personal, sideloaded AppImage built by GitHub Actions. |
| Approach | Targeted fork in two milestones. Core untouched. |
| Art source | Host `appasset` only. No SteamGridDB or Steam CDN lookups. |

## Findings in the upstream code

- `app/gui/AppView.qml` draws box art in a fixed 200x267 px Image inside a
  230x297 cell. No `sourceSize`, `smooth`, or `mipmap`, so a large host image
  is GPU-downscaled with bilinear filtering. This is the thumbnail problem.
- `app/gui/sdlgamepadkeynavigation.cpp` maps gamepad B to a synthetic
  `Qt::Key_Escape` sent with `QGuiApplication::sendEvent`. `main.qml` handles
  Escape by popping the StackView, and at depth 1 opens the quit dialog.
  Under gamescope, Steam Input can also emit a real keyboard Escape for B.
  Two Escapes per press pops a view and then opens the quit dialog; the next
  press confirms it. There is no deduplication and no option to make B a
  no-op at the root. This is a hypothesis to confirm on device.
- Upstream has no Steam Deck or gamescope awareness apart from a Vulkan
  workaround in `plvk.cpp`. Related open issues: #879 (scaling in Game Mode
  with external display), #1152 (jitter until alt-tab), #1118 (gamepad
  directions in confirmation dialogs), #1007 (quit with controller on Linux).
- Upstream CI (`.github/workflows/build-appimage.yml`) builds an AppImage on
  ubuntu-22.04 with Qt 6 and no secrets. It works unchanged in a fork.

## Architecture

```
moonlight-deck (fork of moonlight-stream/moonlight-qt)
  master  = upstream, never modified
  deck    = all work; rebased onto master to pick up core fixes

Untouched: app/streaming/**, app/backend/** (except small additions),
           moonlight-common-c, CLI, StreamSegue flow.
Changed:   app/gui/**, main.cpp (platform detection, event filter),
           settings keys for new options, CI workflow, install script.
```

### Platform detection

A `PlatformInfo` helper (C++, exposed to QML) reports:

- `isSteamDeck`: DMI product name from `/sys/devices/virtual/dmi/id/product_name`
  is `Jupiter` or `Galileo`, or `SteamDeck` env var is set.
- `isGamescope`: `GAMESCOPE_WAYLAND_DISPLAY` set, or `XDG_CURRENT_DESKTOP`
  is `gamescope`.
- `isSteamOS`: `/etc/os-release` ID is `steamos`.

These select defaults only. Desktop behavior is unchanged when none match.

## Milestone 1: fixes on the existing UI

### 1a. Back button

- `InputDedupFilter` (QObject event filter on the main QQuickWindow). The
  gamepad navigator records each synthetic key with a timestamp. A native key
  event for the same key within 100 ms of a synthetic one is dropped.
- New setting `ui/rootBackAction`: `none` (default when `isSteamDeck` or
  `isGamescope`), `confirm` (upstream behavior), `quit`.
- Env var `MOONLIGHT_INPUT_DEBUG=1` logs every key event with its source
  (native or synthetic), key, and timestamp. Used to confirm the mechanism
  on device before the fix is considered done.
- Fix gamepad navigation in `NavigableMessageDialog` (upstream #1118).

### 1b. Thumbnail rendering

- `Image.sourceSize` set to the cell's size in device pixels so decode is
  scaled once by the image loader.
- `mipmap: true`, `smooth: true`, `asynchronous: true`.
- Cell size derived from window height: about 5 columns at 800p, 7 at 2160p.

### 1c. Sizing

- A `uiScale` property computed from window height drives fonts, padding,
  and hit targets in the existing views. Stopgap until Milestone 2.

## Milestone 2: UI redesign

Keep `StackView` and the `Navigable*` components; they carry gamepad focus.
Replace the visuals.

- **Home.** Single screen. Host switcher as a pill row at the top; remembers
  the last host and auto-selects when one host is online. Hero area shows the
  focused game: blurred, enlarged box art as backdrop, sharp art left, title
  and status (running, HDR) right, Resume/Quit actions when a session is
  active. Focus-driven grid below; focused tile scales up with a glow. No
  hover tooltips, no names under tiles.
- **Button hints bar.** Persistent bottom strip: A Select, B Back, X Options,
  Y Settings.
- **Settings.** Pages (Stream, Video, Audio, Input, UI) with a left rail and
  L1/R1 paging. Same settings keys as upstream.
- **Pairing and errors.** Large, couch-readable dialogs with full gamepad
  navigation. PIN stays on screen until paired.
- **Theme.** Dark, Steam-like palette and type in a QML style singleton.
  Qt Quick Controls Material remains for widgets.

## Build, CI, deploy

- Fork trimmed CI: AppImage job only, on push to `deck` and on tags. Tags
  publish a GitHub release so the Deck can fetch by URL.
- `scripts/deck-install.sh`: run on the Deck. Downloads the latest release
  AppImage to `~/Applications`, marks executable, adds a non-Steam shortcut.
- Local iteration: Windows build with Qt 6 + MSVC, window forced to 1280x800,
  controller attached.

## Testing

- Unit: input dedup timing, platform detection parsing, cell-size math.
- Local: Windows build at 1280x800 and 3840x2160 windows; gamepad navigation
  through every screen; screenshots compared for thumbnail sharpness.
- On device, per build: Game Mode handheld, Game Mode docked to TV, Desktop
  Mode. Back-button fix accepted only when `MOONLIGHT_INPUT_DEBUG` shows the
  duplicate gone, or reveals the real cause.

## Out of scope

- Changes to decoding, frame pacing, audio, or input during a stream.
- Flathub publishing, Decky plugin.
- External artwork sources.
