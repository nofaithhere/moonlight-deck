import QtQuick 2.9
import QtQuick.Controls 2.2

import MoonlightDeck 1.0

// Horizontal row of host "pills" driven by a ComputerModel. One pill is the
// selection (currentIndex); the whole row is a single focus stop so gamepad
// navigation stays simple: Left/Right choose, A activates, X opens options,
// Down returns to the game grid, Up goes to the toolbar.
ListView {
    id: hostList

    signal activated(int index)
    signal optionsRequested(int index)
    signal focusDown()

    orientation: ListView.Horizontal
    spacing: Theme.spacing
    implicitHeight: 44
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationEnabled: false
    highlightFollowsCurrentItem: true
    highlightMoveDuration: 120
    activeFocusOnTab: true

    function statusColor(online, paired, statusUnknown) {
        if (statusUnknown) return Theme.textMuted
        if (!online) return Theme.danger
        if (!paired) return "#e8b923"
        return Theme.success
    }

    delegate: Rectangle {
        id: pill
        readonly property bool selected: ListView.isCurrentItem
        readonly property bool focused: selected && hostList.activeFocus

        height: hostList.height
        width: pillRow.implicitWidth + Theme.spacing * 2
        radius: height / 2
        color: selected ? Theme.surfaceRaised : "transparent"
        border.width: focused ? 2 : 1
        border.color: focused ? Theme.focusRing : (selected ? Theme.surfaceHover : Theme.surfaceRaised)

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8

            Rectangle {
                width: 10
                height: 10
                radius: 5
                anchors.verticalCenter: parent.verticalCenter
                color: hostList.statusColor(model.online, model.paired, model.statusUnknown)
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: model.name
                color: pill.selected ? Theme.text : Theme.textMuted
                font.pointSize: Theme.fontBody
                font.bold: pill.selected
                elide: Text.ElideRight
                maximumLineCount: 1
                width: Math.min(implicitWidth, 260)
            }

            Image {
                visible: !model.statusUnknown && model.online && !model.paired
                anchors.verticalCenter: parent.verticalCenter
                source: "qrc:/res/baseline-lock-24px.svg"
                sourceSize.width: 16
                sourceSize.height: 16
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
                hostList.currentIndex = index
                if (mouse.button === Qt.RightButton) {
                    hostList.optionsRequested(index)
                }
                else {
                    hostList.activated(index)
                }
            }
            onPressAndHold: hostList.optionsRequested(index)
        }
    }

    Keys.onLeftPressed: decrementCurrentIndex()
    Keys.onRightPressed: incrementCurrentIndex()
    Keys.onReturnPressed: if (currentIndex >= 0) activated(currentIndex)
    Keys.onEnterPressed: if (currentIndex >= 0) activated(currentIndex)
    // Options must work with no hosts too (Add PC / Manage PCs), so no index check
    Keys.onMenuPressed: optionsRequested(currentIndex)
    Keys.onDownPressed: focusDown()
    Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.TabFocus)
}
