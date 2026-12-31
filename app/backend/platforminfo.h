#pragma once

// Cheap, cached detection of the environment Moonlight Deck cares about.
// Safe to call before QGuiApplication exists (no Qt GUI dependencies).
namespace PlatformInfo {
    // Valve handheld hardware (Jupiter = LCD Deck, Galileo = OLED Deck),
    // or the SteamDeck environment variable set by Steam.
    bool isSteamDeck();

    // Running inside a gamescope session (Steam Game Mode on Deck or Steam Machine).
    bool isGamescope();

    // /etc/os-release reports ID=steamos.
    bool isSteamOS();

    // True when the UI should behave like a console: gamepad-first, Steam owns
    // the "exit to launcher" action. Currently isSteamDeck() || isGamescope().
    bool isConsoleSession();
}
