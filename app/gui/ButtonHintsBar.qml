import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.3

import MoonlightDeck 1.0

// Bottom strip showing which gamepad button does what on the current view,
// matching Steam's own UI so the controls are discoverable from the couch.
// `hints` is a list of { button: "A", label: "Select" } objects.
Rectangle {
    id: hintsBar

    property var hints: []

    implicitHeight: Theme.hintsBarHeight
    color: Theme.surface

    Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: Theme.surfaceHover
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing * 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing * 2

        Repeater {
            model: hintsBar.hints

            Row {
                spacing: 8

                Rectangle {
                    width: Math.max(26, glyphLabel.implicitWidth + 12)
                    height: 26
                    radius: 13
                    color: Theme.glyphFill
                    anchors.verticalCenter: parent.verticalCenter

                    Label {
                        id: glyphLabel
                        anchors.centerIn: parent
                        text: modelData.button
                        color: Theme.glyphText
                        font.pointSize: Theme.fontLabel
                        font.bold: true
                    }
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.label
                    color: Theme.text
                    font.pointSize: Theme.fontLabel
                }
            }
        }
    }
}
