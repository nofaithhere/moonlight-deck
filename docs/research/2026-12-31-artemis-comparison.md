# Artemis vs moonlight-qt: what is worth porting to Moonlight Deck

Date: 2026-12-31. Source surveyed: clone of `MobinYengejehi/Artemis` at
`Projects/Artemis` (branch `moonlight-noir`, last commit 2025-02-03). That repo
is a fork; the canonical project is `ClassicOldSong/moonlight-android` (4.4k
stars, last push 2026-09-09, releases through v20.x). The fork's only additions
are on its `dev` branch: a "Cloudgame service" (token-based launch/resume for a
hosted server), which is not relevant to a home Apollo host.

Apollo side checked against `ClassicOldSong/Apollo` `src/nvhttp.cpp`.

## Summary

Artemis is Android-only, so most of its feature list is phone/tablet UX
(virtual buttons, touch modes, portrait, DeX, foldables). Strip those and the
Apollo-specific pieces are small and protocol-level. Nothing in Artemis
touches the video/audio pipeline in a way we need.

Stock moonlight-qt already works with Apollo. Apollo degrades gracefully when a
client does not send its extensions.

## Apollo protocol extensions Artemis uses

| Feature | How it works | moonlight-qt today | Port cost |
|---|---|---|---|
| Virtual display | `launch?...&virtualDisplay=1`. Apollo also honours a per-client "always use virtual display" flag server-side (`named_cert_p->always_use_virtual_display`), and per-app config. `serverinfo` reports `VirtualDisplayCapable` and `VirtualDisplayDriverReady`. Windows hosts only. | Never sends the flag. User can still get a virtual display by setting it per client or per app in Apollo's web UI. | Low. One query param in `nvhttp.cpp`, one setting, optional "Start with virtual display" context-menu entry. Show `DriverReady=false` as a warning. |
| Permissions | `serverinfo` has `Permission` bitmask (launch, input kinds, clipboard, server cmd, list apps). Apollo returns a fake app named "Permission Denied" when list-apps is denied, and `status_message=Permission denied` on launch. | Ignores it. User sees an opaque launch failure. | Low. Parse the bitmask, show a clear "grant Launch Apps in Apollo" message. |
| Server commands | `serverinfo` lists `ServerCommand` names. Client runs one by id over the control stream: `LiSendExecServerCmd(uint8_t)` added in ClassicOldSong's `moonlight-common-c` fork. | No support. Our `moonlight-common-c` is upstream. | Medium. Needs a small patch to `moonlight-common-c` (new control packet) plus an in-stream menu. Not needed for "launch and play". |
| Clipboard sync | HTTPS `GET/POST /actions/clipboard?type=text`, gated by permissions. | No support. | Low to medium. Deck use is marginal (no local clipboard in Game Mode). Skip. |
| Box art | `appasset` streams the PNG file as-is. No server-side resize. | Already handled client-side (sourceSize decode at device pixel ratio). | Done. |
| Host app list | Same `applist` XML; `IsAppCollectorGame` marks Apollo's auto-collected Steam/Epic entries. | Already used for placeholder detection. | Done. |

## Artemis UX worth copying (not Apollo-specific)

- In-stream overlay menu opened from a gamepad chord: quit app, disconnect,
  send special keys (Esc, Alt+F4, Win, Alt+Enter, Ctrl+V), toggle performance
  HUD, server commands. moonlight-qt has only hotkeys for these. A controller
  friendly overlay is the single biggest gap for a couch client.
- "Quit app directly" option and "resume without confirm" preference.
- Custom bitrate and custom resolution entry fields. moonlight-qt has a
  bitrate slider and a fixed resolution list plus a custom item, so mostly
  covered.
- Video scale mode Fit/Fill/Stretch. moonlight-qt has Fit and Stretch.

## Not applicable to Deck

Virtual on-screen controller and keyboard, touch and mouse modes, portrait
and foldable modes, external monitor mode, Joycon D-pad, Samsung DeX, device
vibration fallback, gamepad debug page, Android soft keyboard switching.

## Recommendation

Status 2026-12-31: items 1 and 2 are implemented (plan Phase 3.1 and 3.2).

Do in Moonlight Deck, in this order, after the current M2 UI work:

1. Permission bitmask parsing and a readable error (small, prevents the most
   common Apollo confusion on a second paired device).
2. `virtualDisplay` launch flag with a per-host toggle in the Home host menu
   and a "Start with virtual display" entry in the game context menu.
3. In-stream gamepad overlay menu (quit, disconnect, special keys, HUD).
4. Server commands, only if (3) exists to host them; requires the common-c
   patch.

Skip clipboard sync.
