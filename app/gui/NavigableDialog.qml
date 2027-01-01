import QtQuick 2.0
import QtQuick.Controls 2.5
import QtQuick.Controls.Material 2.2

import MoonlightDeck 1.0

Dialog {
    modal: true
    anchors.centerIn: Overlay.overlay
    padding: Theme.spacing * 2

    // Raised surface from the theme; Material derives the dialog and button
    // box colors from this so they match.
    Material.background: Theme.surfaceRaised
    Material.elevation: 12

    // Dim the view behind the dialog so it reads as modal from the couch
    Overlay.modal: Rectangle {
        color: "#99000000"
    }

    onClosed: {
        // We must force focus back to the last item. If we don't,
        // gamepad and keyboard navigation will break after a
        // dialog appears.
        stackView.forceActiveFocus()
    }
}
