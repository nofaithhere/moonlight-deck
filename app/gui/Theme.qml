pragma Singleton
import QtQuick 2.9

// Moonlight Deck visual constants. One place for colors, spacing and type so
// every view reads the same. Dark, Steam-like palette tuned for a 7" 800p
// panel and for a TV across the room (the whole UI is scaled by QT_SCALE_FACTOR
// on large displays, so sizes here are in 800p logical pixels).
QtObject {
    // Surfaces
    readonly property color background: "#0e141b"      // window background
    readonly property color surface: "#161f2a"         // bars, panels
    readonly property color surfaceRaised: "#1f2a38"   // cards, popups
    readonly property color surfaceHover: "#273445"

    // Accents
    readonly property color accent: "#1a9fff"          // Steam blue
    readonly property color accentDim: "#0f6fb8"
    readonly property color focusRing: "#ffffff"
    readonly property color danger: "#e0542d"
    readonly property color success: "#5ba32b"

    // Text
    readonly property color text: "#e6e9ec"
    readonly property color textMuted: "#8f98a3"
    readonly property color textOnAccent: "#ffffff"

    // Button glyphs (Steam-style: white letter in a dark circle)
    readonly property color glyphFill: "#3d4450"
    readonly property color glyphText: "#ffffff"

    // Geometry
    readonly property int radius: 8
    readonly property int spacing: 12
    readonly property int toolbarHeight: 60
    readonly property int hintsBarHeight: 44

    // Type (points; Material controls use pointSize)
    readonly property real fontBody: 12
    readonly property real fontLabel: 11
    readonly property real fontTitle: 20
    readonly property real fontHero: 28
}
