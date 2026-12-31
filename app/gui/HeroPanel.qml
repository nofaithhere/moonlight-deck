import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Window 2.2

import MoonlightDeck 1.0

// Large header that reflects whatever the grid has focused: box art, title and
// status, plus Resume/Quit when that game is running. Falls back to host status
// when there is no game to show. Buttons are mouse-only so gamepad focus stays
// in the grid (A resumes, X opens options), as in the stock app view.
Item {
    id: hero

    property bool hasApp: false
    property string title: ""
    property url boxart
    property bool isPlaceholder: true
    property bool running: false
    property bool hdr: false

    property string hostName: ""
    property string hostStatusText: ""
    property string hintText: ""

    signal resumeRequested()
    signal quitRequested()

    implicitHeight: 196

    // Blurred-looking backdrop without any effects module: decode the art at a
    // tiny size and let smooth upscaling do the rest. Works on Qt 6.2+.
    Image {
        id: backdrop
        anchors.fill: parent
        visible: hero.hasApp && !hero.isPlaceholder
        source: visible ? hero.boxart : ""
        sourceSize.width: 24
        sourceSize.height: 32
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: 0.35
        asynchronous: true
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(14/255, 20/255, 27/255, 0.15) }
            GradientStop { position: 1.0; color: Theme.background }
        }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing * 2
        anchors.rightMargin: Theme.spacing * 2
        anchors.topMargin: Theme.spacing
        anchors.bottomMargin: Theme.spacing
        spacing: Theme.spacing * 2

        Rectangle {
            id: artFrame
            visible: hero.hasApp
            width: 126
            height: parent.height
            radius: Theme.radius
            color: Theme.surfaceRaised
            border.width: 1
            border.color: Theme.surfaceHover

            Image {
                anchors.fill: parent
                anchors.margins: 1
                source: hero.boxart
                sourceSize.width: Math.round(width * Screen.devicePixelRatio)
                sourceSize.height: Math.round(height * Screen.devicePixelRatio)
                fillMode: Image.PreserveAspectCrop
                smooth: true
                mipmap: true
                asynchronous: true
            }
        }

        Column {
            width: parent.width - (artFrame.visible ? artFrame.width + parent.spacing : 0)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Label {
                width: parent.width
                text: hero.hasApp ? hero.title : hero.hostName
                color: Theme.text
                font.pointSize: Theme.fontHero
                font.bold: true
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
            }

            Row {
                spacing: 8
                visible: hero.hasApp && (hero.running || hero.hdr)

                Rectangle {
                    visible: hero.running
                    height: 24
                    width: runningLabel.implicitWidth + 16
                    radius: 12
                    color: Theme.success
                    Label {
                        id: runningLabel
                        anchors.centerIn: parent
                        text: qsTr("Running")
                        color: Theme.textOnAccent
                        font.pointSize: Theme.fontLabel
                        font.bold: true
                    }
                }

                Rectangle {
                    visible: hero.hdr
                    height: 24
                    width: hdrLabel.implicitWidth + 16
                    radius: 12
                    color: Theme.surfaceRaised
                    border.width: 1
                    border.color: Theme.surfaceHover
                    Label {
                        id: hdrLabel
                        anchors.centerIn: parent
                        text: "HDR"
                        color: Theme.text
                        font.pointSize: Theme.fontLabel
                        font.bold: true
                    }
                }
            }

            Label {
                width: parent.width
                visible: text.length > 0
                text: hero.hasApp ? hero.hintText : hero.hostStatusText
                color: Theme.textMuted
                font.pointSize: Theme.fontBody
                elide: Text.ElideRight
                wrapMode: Text.Wrap
                maximumLineCount: 2
                textFormat: Text.PlainText
            }

            Row {
                spacing: Theme.spacing
                visible: hero.hasApp && hero.running

                Button {
                    focusPolicy: Qt.NoFocus
                    text: qsTr("Resume")
                    highlighted: true
                    icon.source: "qrc:/res/play_arrow_FILL1_wght700_GRAD200_opsz48.svg"
                    onClicked: hero.resumeRequested()
                }

                Button {
                    focusPolicy: Qt.NoFocus
                    text: qsTr("Quit")
                    icon.source: "qrc:/res/stop_FILL1_wght700_GRAD200_opsz48.svg"
                    onClicked: hero.quitRequested()
                }
            }
        }
    }
}
