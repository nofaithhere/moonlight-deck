# Moonlight Deck: on-device test checklist

For the person holding the Steam Deck or sitting at the Steam Machine. No
development PC needed. Budget: about 30 minutes for the full matrix.

Record results in `docs/testing/testing-log.md` (create it on the first run):
date, build tag, device, mode, and one line per check with pass / fail / notes.

## 1. Install (Desktop Mode, once per build)

1. Switch to Desktop Mode. Open Konsole.
2. Install or update the AppImage:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/nofaithhere/moonlight-deck/deck/scripts/deck-install.sh | bash
   ```

   To install a specific tag instead of the latest release, append it:
   `... | bash -s deck-v0.1.0`.
3. First time only: Steam > Games > Add a Non-Steam Game > Browse. Set the
   file type to All Files, pick `~/Applications/Moonlight-Deck.AppImage`, add
   it, and rename the shortcut to Moonlight Deck.
4. Right-click the shortcut > Properties > Launch Options and paste:

   ```
   MOONLIGHT_INPUT_DEBUG=1 %command%
   ```

   This makes the input filter log every Escape it sees. Remove it again once
   the back-button question is settled.
5. Return to Game Mode.

## 2. Where the log is

Moonlight writes `Moonlight-<timestamp>.log` to the temp directory, which on
SteamOS is `/tmp`. After a test session, in Desktop Mode:

```sh
ls -t /tmp/Moonlight-*.log | head -1          # newest log
grep -n "input:" $(ls -t /tmp/Moonlight-*.log | head -1) | tail -50
```

Lines look like `input: native press key=0x1000000 dropped=false`. The key
`0x1000000` is Escape. `synthetic` means it came from the gamepad navigation
layer, `native` means it came from the OS (Steam Input).

Note `/tmp` is cleared on reboot. Copy the log to `~/` if you want to keep it.

## 3. Back-button investigation (the main reason for this pass)

Goal: confirm or refute that pressing B on the home screen sends two Escapes
(one synthetic from the gamepad layer, one native from Steam Input), which is
the theory behind Moonlight dropping back to the Steam menu.

Do this in Game Mode, handheld:

1. Launch Moonlight Deck. Wait for the host pill and the game grid.
2. Open Settings with Y. Press B once. Note whether you land on Home or
   Moonlight closes.
3. On Home, press B once. Note what happens (nothing, a confirm dialog,
   Moonlight quits, or Steam's menu appears).
4. Open a game's options with X, press B once to close the menu.
5. Quit to Desktop Mode and read the log. For each B press above, count the
   `input:` lines with `key=0x1000000`. Two press/release pairs for one B
   press confirms the theory. One pair refutes it.

Then repeat steps 2 and 3 with each value of Settings > Interface >
"Back button on the home screen": "Do nothing (Steam handles exiting)",
"Ask before quitting", "Quit Moonlight". Note which one behaves the way you
want on the Deck.

## 4. Matrix

Run the same checks in each mode. Mark pass / fail / notes per row.

Modes:

- A. Game Mode, handheld (1280x800)
- B. Game Mode, docked to a TV (1080p or 4K)
- C. Desktop Mode, windowed (keyboard and mouse)

Checks:

| # | Check | What to look for |
|---|---|---|
| 1 | Launch and first paint | Home appears within a few seconds, no black screen |
| 2 | Host pill | Host name, green dot when online, focus ring visible |
| 3 | Box art | Sharp, not blurry or upscaled; placeholder tiles readable |
| 4 | Hero panel | Title, HDR pill when applicable, "A to play" hint |
| 5 | Grid navigation | D-pad moves focus, focused tile grows, no skipped tiles |
| 6 | Launch a game | A starts the stream, stream is full screen, no leftover window |
| 7 | Return from stream | Back on Home with the same game focused, no relaunch |
| 8 | Host menu | X on the pill opens it, D-pad moves, A selects, B closes |
| 9 | Game options | X on a tile opens it, items readable, B closes |
| 10 | Settings | Rail highlights the page, L1/R1 change page, first control focused |
| 11 | Dialog nav | In the pairing or quit dialog, D-pad left/right moves between buttons, A activates, B cancels (upstream issue 1118) |
| 12 | Hints bar | Matches the current view, disappears during a stream |
| 13 | Scale | Docked: text and tiles are readable from the couch, layout matches handheld |
| 14 | Back button | See section 3 |

Mode C additionally: right-click menus open, mouse hover does not steal
keyboard focus, window resize keeps the layout sane.

## 5. Apollo extras (if the host runs Apollo on Windows)

These only show when the host reports virtual display support.

| # | Check | What to look for |
|---|---|---|
| 15 | Host menu "Use virtual display" | Toggle persists across a restart |
| 16 | Game options "Launch with virtual display" | Present only when the toggle above is off and the game is not running |
| 17 | Stream with virtual display | Apollo creates a virtual display; the stream matches the Deck resolution |
| 18 | Permission denied | In Apollo's web UI remove the Launch permission for the Deck, try to start a game: the error names the host and says how to fix it. Restore the permission afterwards |

## 6. Report back

Paste the testing-log rows and the relevant `input:` log lines into the chat
or commit them to `docs/testing/testing-log.md`. Anything marked fail should
include the mode letter and what you pressed.
