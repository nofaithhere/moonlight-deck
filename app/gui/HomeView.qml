import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Controls.Material 2.2
import QtQuick.Layouts 1.3
import QtQuick.Window 2.2

import ComputerModel 1.0
import AppModel 1.0
import ComputerManager 1.0
import StreamingPreferences 1.0
import SystemProperties 1.0
import SdlGamepadKeyNavigation 1.0
import MoonlightDeck 1.0

// Moonlight Deck home screen: host pills, a hero for the focused game, and a
// focus-driven game grid, all on one page. Replaces the PC grid -> app grid
// hop for everyday use; PcView remains as "Manage PCs" for host maintenance.
//
// FocusScope so that when the StackView focuses this view, focus lands on the
// host row or the grid rather than on the root item.
FocusScope {
    id: home
    objectName: qsTr("Home")

    property ComputerModel computerModel: createComputerModel()

    // AppModel for the selected host when it is online and paired, else null
    property var appModel: null
    property string appModelUuid: ""

    property int selectedIndex: -1
    property string selectedUuid: ""
    property string selectedName: ""
    property bool selectedOnline: false
    property bool selectedPaired: false
    property bool selectedWakeable: false
    property bool selectedStatusUnknown: false
    property bool selectedServerSupported: true
    // Apollo-only traits of the selected host
    property bool selectedVirtualDisplay: false
    property bool selectedVirtualDisplayCapable: false
    property string selectedPermissionHint: ""

    property bool showHiddenGames: false

    // uuid -> true once we've honored a direct-launch app this session,
    // so returning from a stream doesn't relaunch it.
    property var directLaunchTried: ({})

    readonly property bool gamepadNav: SdlGamepadKeyNavigation.connectedGamepads > 0

    readonly property var buttonHints: hostSwitcher.activeFocus ? [
        { button: "A", label: selectedPaired && selectedOnline ? qsTr("Select") : (selectedOnline ? qsTr("Pair") : qsTr("Options")) },
        { button: "X", label: qsTr("Host options") },
        { button: "Y", label: qsTr("Settings") }
    ] : [
        { button: "A", label: qsTr("Play") },
        { button: "X", label: qsTr("Options") },
        { button: "Y", label: qsTr("Settings") }
    ]

    // ---------------------------------------------------------------- models

    function createComputerModel() {
        var model = Qt.createQmlObject('import ComputerModel 1.0; ComputerModel {}', home, '')
        model.initialize(ComputerManager)
        model.pairingCompleted.connect(pairingComplete)
        return model
    }

    function createAppModel() {
        if (appModel !== null) {
            appModel.computerLost.disconnect(onComputerLost)
            appModel.destroy()
            appModel = null
        }

        var model = Qt.createQmlObject('import AppModel 1.0; AppModel {}', home, '')
        model.initialize(ComputerManager, selectedUuid, showHiddenGames)
        model.computerLost.connect(onComputerLost)
        appModelUuid = selectedUuid
        appModel = model

        gameGrid.currentIndex = -1
        if (gamepadNav && gameGrid.count > 0) {
            gameGrid.currentIndex = 0
        }

        maybeDirectLaunch()
    }

    function dropAppModel() {
        if (appModel !== null) {
            appModel.computerLost.disconnect(onComputerLost)
            appModel.destroy()
            appModel = null
        }
        appModelUuid = ""
    }

    function onComputerLost() {
        // The host went away mid-session; fall back to host status
        dropAppModel()
        refreshSelected()
    }

    function maybeDirectLaunch() {
        if (home.StackView.status !== StackView.Active || appModel === null) {
            return
        }
        if (directLaunchTried[selectedUuid]) {
            return
        }
        directLaunchTried[selectedUuid] = true

        var directLaunchAppIndex = appModel.getDirectLaunchAppIndex()
        if (directLaunchAppIndex >= 0) {
            gameGrid.currentIndex = directLaunchAppIndex
            if (gameGrid.currentItem) {
                gameGrid.currentItem.launchOrResumeSelectedApp(false)
            }
        }
    }

    // -------------------------------------------------------- host selection

    function selectHost(index, userInitiated) {
        if (index < 0 || index >= hostSwitcher.count) {
            return
        }
        var info = computerModel.computerInfo(index)
        if (userInitiated && info.uuid !== StreamingPreferences.lastHostUuid) {
            StreamingPreferences.lastHostUuid = info.uuid
            StreamingPreferences.save()
        }
        if (info.uuid !== selectedUuid) {
            dropAppModel()
        }
        selectedUuid = info.uuid
        hostSwitcher.currentIndex = index
        refreshSelected()
    }

    function autoSelectHost() {
        if (hostSwitcher.count === 0) {
            return
        }

        var idx = -1
        if (StreamingPreferences.lastHostUuid.length > 0) {
            idx = computerModel.indexOfComputer(StreamingPreferences.lastHostUuid)
        }
        if (idx < 0) {
            // Prefer the first host we can actually stream from
            for (var i = 0; i < hostSwitcher.count; i++) {
                var info = computerModel.computerInfo(i)
                if (info.online && info.paired) {
                    idx = i
                    break
                }
            }
        }
        if (idx < 0) {
            idx = 0
        }
        selectHost(idx, false)
    }

    function refreshSelected() {
        if (selectedUuid.length === 0) {
            autoSelectHost()
            return
        }

        var idx = computerModel.indexOfComputer(selectedUuid)
        if (idx < 0) {
            // Host was deleted
            selectedUuid = ""
            selectedName = ""
            selectedIndex = -1
            dropAppModel()
            autoSelectHost()
            return
        }

        var info = computerModel.computerInfo(idx)
        selectedIndex = idx
        selectedName = info.name
        selectedOnline = info.online
        selectedPaired = info.paired
        selectedWakeable = info.wakeable
        selectedStatusUnknown = info.statusUnknown
        selectedServerSupported = info.serverSupported
        selectedVirtualDisplay = info.virtualDisplay
        selectedVirtualDisplayCapable = info.virtualDisplayCapable
        selectedPermissionHint = info.permissionHint
        if (hostSwitcher.currentIndex !== idx) {
            hostSwitcher.currentIndex = idx
        }

        if (info.online && info.paired && info.serverSupported) {
            if (appModel === null || appModelUuid !== selectedUuid) {
                createAppModel()
            }
        }
        else {
            dropAppModel()
        }
    }

    function activateHost(index) {
        selectHost(index, true)

        if (selectedOnline) {
            if (!selectedServerSupported) {
                errorDialog.text = qsTr("The version of GeForce Experience on %1 is not supported by this build of Moonlight. You must update Moonlight to stream from %1.").arg(selectedName)
                errorDialog.helpText = ""
                errorDialog.open()
            }
            else if (selectedPaired) {
                focusGrid()
            }
            else {
                startPairing()
            }
        }
        else {
            hostMenu.open()
        }
    }

    function startPairing() {
        if (pairDialog.pairingInProgress || selectedIndex < 0) {
            return
        }
        var pin = computerModel.generatePinString()
        computerModel.pairComputer(selectedIndex, pin)
        pairDialog.pin = pin
        pairDialog.open()
    }

    function focusGrid() {
        if (appModel !== null && gameGrid.count > 0) {
            if (gameGrid.currentIndex < 0) {
                gameGrid.currentIndex = 0
            }
            gameGrid.forceActiveFocus(Qt.TabFocus)
        }
        else {
            hostSwitcher.forceActiveFocus(Qt.TabFocus)
        }
    }

    function hostStatusText() {
        if (hostSwitcher.count === 0) {
            return StreamingPreferences.enableMdns ? qsTr("Searching for compatible hosts on your local network...")
                                                  : qsTr("Automatic PC discovery is disabled. Add your PC manually.")
        }
        if (selectedStatusUnknown) {
            return qsTr("Checking host status...")
        }
        if (!selectedOnline) {
            return selectedWakeable ? qsTr("Offline. Press %1 to wake this PC.").arg(gamepadNav ? "X" : qsTr("Options"))
                                    : qsTr("Offline.")
        }
        if (!selectedPaired) {
            return qsTr("Not paired. Press %1 to pair with this PC.").arg(gamepadNav ? "A" : qsTr("Select"))
        }
        if (selectedPermissionHint.length > 0) {
            return selectedPermissionHint
        }
        if (appModel !== null && gameGrid.count === 0) {
            return qsTr("This computer doesn't seem to have any applications or some applications are hidden")
        }
        return ""
    }

    // -------------------------------------------------------------- callbacks

    function pairingComplete(error) {
        if (!pairDialog.pairingInProgress) {
            return
        }
        pairDialog.close()
        if (error !== undefined) {
            errorDialog.text = error
            errorDialog.helpText = ""
            errorDialog.open()
        }
    }

    function addComplete(success, detectedPortBlocking) {
        if (!success) {
            errorDialog.text = qsTr("Unable to connect to the specified PC.")
            if (detectedPortBlocking) {
                errorDialog.text += "\n\n" + qsTr("This PC's Internet connection is blocking Moonlight. Streaming over the Internet may not work while connected to this network.")
                errorDialog.helpText = ""
            }
            else {
                errorDialog.helpText = qsTr("Click the Help button for possible solutions.")
            }
            errorDialog.open()
        }
    }

    Connections {
        target: computerModel
        function onDataChanged() { refreshSelected() }
        function onRowsInserted() { refreshSelected() }
        function onRowsRemoved() { refreshSelected() }
        function onModelReset() { refreshSelected() }
    }

    StackView.onActivated: {
        ComputerManager.computerAddCompleted.connect(addComplete)
        refreshSelected()
        focusGrid()
        maybeDirectLaunch()
    }

    StackView.onDeactivating: {
        ComputerManager.computerAddCompleted.disconnect(addComplete)
    }

    // ------------------------------------------------------------------ layout

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        HostSwitcher {
            id: hostSwitcher
            focus: true
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing * 2
            Layout.rightMargin: Theme.spacing * 2
            Layout.topMargin: Theme.spacing
            Layout.preferredHeight: 44
            model: computerModel

            onActivated: function(index) { activateHost(index) }
            onOptionsRequested: function(index) {
                if (index >= 0) {
                    selectHost(index, true)
                }
                hostMenu.open()
            }
            onFocusDown: focusGrid()
            onCountChanged: {
                if (count > 0 && selectedUuid.length === 0) {
                    autoSelectHost()
                }
            }
        }

        HeroPanel {
            id: hero
            Layout.fillWidth: true
            Layout.preferredHeight: 196

            hasApp: appModel !== null && gameGrid.count > 0 && gameGrid.currentIndex >= 0 && gameGrid.currentItem !== null
            title: gameGrid.currentItem ? gameGrid.currentItem.appName : ""
            boxart: gameGrid.currentItem ? gameGrid.currentItem.appBoxart : ""
            isPlaceholder: gameGrid.currentItem ? gameGrid.currentItem.appIsPlaceholder : true
            running: gameGrid.currentItem ? gameGrid.currentItem.appRunning : false
            hdr: gameGrid.currentItem ? gameGrid.currentItem.appHdr : false
            hostName: hostSwitcher.count === 0 ? "Moonlight" : selectedName
            hostStatusText: home.hostStatusText()
            hintText: !gamepadNav ? "" : (running ? qsTr("A to resume, X for options") : qsTr("A to play, X for options"))

            onResumeRequested: if (gameGrid.currentItem) gameGrid.currentItem.launchOrResumeSelectedApp(true)
            onQuitRequested: if (gameGrid.currentItem) gameGrid.currentItem.doQuitGame()
        }

        CenteredGridView {
            id: gameGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            topMargin: 10
            bottomMargin: 10
            cellWidth: 170; cellHeight: 230;
            activeFocusOnTab: true
            model: appModel

            ScrollBar.vertical: ScrollBar {}

            delegate: NavigableItemDelegate {
                id: tile
                width: 160; height: 220;
                grid: gameGrid

                readonly property string appName: model.name
                readonly property url appBoxart: model.boxart
                readonly property bool appIsPlaceholder: model.boxartIsPlaceholder
                readonly property bool appRunning: model.running
                readonly property bool appHdr: model.hdrSupported
                property alias appContextMenu: appContextMenuLoader.item

                // Dim hidden games (visible only in "show hidden" mode)
                opacity: model.hidden ? 0.4 : 1.0

                // Focused tile grows and sits above its neighbours
                z: highlighted ? 1 : 0
                scale: highlighted ? 1.06 : 1.0
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                background: Item {}

                Rectangle {
                    id: frame
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 7
                    width: 156
                    height: 206
                    radius: Theme.radius
                    color: Theme.surfaceRaised
                    border.width: tile.highlighted ? 3 : 0
                    border.color: Theme.focusRing

                    Image {
                        id: appIcon
                        anchors.fill: parent
                        anchors.margins: 3
                        source: model.boxart
                        sourceSize.width: Math.round(width * Screen.devicePixelRatio)
                        sourceSize.height: Math.round(height * Screen.devicePixelRatio)
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        mipmap: true
                        asynchronous: true
                    }

                    Rectangle {
                        visible: model.running
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 9
                        height: 20
                        width: runningBadge.implicitWidth + 12
                        radius: 10
                        color: Theme.success
                        Label {
                            id: runningBadge
                            anchors.centerIn: parent
                            text: qsTr("Running")
                            color: Theme.textOnAccent
                            font.pointSize: 9
                            font.bold: true
                        }
                    }

                    // Placeholder art carries the name so the tile is identifiable
                    Loader {
                        active: model.boxartIsPlaceholder
                        anchors.fill: appIcon
                        sourceComponent: Label {
                            text: model.name
                            textFormat: Text.PlainText
                            color: Theme.text
                            font.pointSize: 16
                            leftPadding: 12
                            rightPadding: 12
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            elide: Text.ElideRight
                        }
                    }
                }

                // virtualDisplay: ask Apollo for a virtual display on this launch only
                function launchOrResumeSelectedApp(quitExistingApp, virtualDisplay) {
                    if (home.StackView.status !== StackView.Active || appModel === null) {
                        return
                    }

                    var runningId = appModel.getRunningAppId()
                    if (runningId !== 0 && runningId !== model.appid) {
                        if (quitExistingApp) {
                            quitAppDialog.appName = appModel.getRunningAppName()
                            quitAppDialog.segueToStream = true
                            quitAppDialog.nextAppName = model.name
                            quitAppDialog.nextAppId = model.appid
                            quitAppDialog.open()
                        }
                        return
                    }

                    var component = Qt.createComponent("StreamSegue.qml")
                    stackView.push(component, {
                                       "appName": model.name,
                                       "session": appModel.createSessionForApp(model.appid, virtualDisplay === true),
                                       "isResume": runningId === model.appid
                                   })
                }

                function doQuitGame() {
                    if (home.StackView.status !== StackView.Active || appModel === null) {
                        return
                    }
                    quitAppDialog.appName = appModel.getRunningAppName()
                    quitAppDialog.segueToStream = false
                    quitAppDialog.open()
                }

                onClicked: {
                    // A / click: launch, or resume when this game is running
                    launchOrResumeSelectedApp(true)
                }

                onPressAndHold: {
                    if (appContextMenu.popup) {
                        appContextMenu.popup()
                    }
                    else {
                        appContextMenu.open()
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: parent.pressAndHold()
                }

                Keys.onMenuPressed: {
                    appContextMenu.open()
                }

                Loader {
                    id: appContextMenuLoader
                    asynchronous: true
                    sourceComponent: NavigableMenu {
                        id: appContextMenu
                        initiator: appContextMenuLoader.parent
                        NavigableMenuItem {
                            text: model.running ? qsTr("Resume Game") : qsTr("Launch Game")
                            onTriggered: launchOrResumeSelectedApp(true)
                        }
                        NavigableMenuItem {
                            text: qsTr("Launch with virtual display")
                            onTriggered: launchOrResumeSelectedApp(true, true)
                            // Apollo on Windows only; redundant when the host always uses one
                            visible: !model.running && selectedVirtualDisplayCapable && !selectedVirtualDisplay
                        }
                        NavigableMenuItem {
                            text: qsTr("Quit Game")
                            onTriggered: doQuitGame()
                            visible: model.running
                        }
                        NavigableMenuItem {
                            checkable: true
                            checked: model.directLaunch
                            text: qsTr("Direct Launch")
                            onTriggered: appModel.setAppDirectLaunch(model.index, !model.directLaunch)
                            enabled: !model.hidden
                        }
                        NavigableMenuItem {
                            checkable: true
                            checked: model.hidden
                            text: qsTr("Hide Game")
                            onTriggered: appModel.setAppHidden(model.index, !model.hidden)
                            enabled: model.hidden || (!model.running && !model.directLaunch)
                        }
                    }
                }
            }

            // Only the states the hero can't express: no hosts yet, or a paired
            // host with nothing to show. Unpaired/offline is told by the hero.
            Column {
                anchors.centerIn: parent
                width: parent.width * 0.7
                spacing: Theme.spacing
                visible: hostSwitcher.count === 0 || (appModel !== null && gameGrid.count === 0)

                BusyIndicator {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: hostSwitcher.count === 0 && StreamingPreferences.enableMdns
                    running: visible
                }

                Label {
                    width: parent.width
                    text: home.hostStatusText()
                    color: Theme.textMuted
                    font.pointSize: 16
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }
        }
    }

    // ------------------------------------------------------------- host menu

    NavigableMenu {
        id: hostMenu
        initiator: hostSwitcher
        x: hostSwitcher.x + Theme.spacing * 2
        y: hostSwitcher.y + hostSwitcher.height + 4

        MenuItem {
            text: qsTr("PC Status: %1").arg(selectedOnline ? qsTr("Online") : qsTr("Offline"))
            font.bold: true
            enabled: false
        }
        NavigableMenuItem {
            text: qsTr("Pair with PC")
            visible: selectedOnline && !selectedPaired
            onTriggered: startPairing()
        }
        NavigableMenuItem {
            text: qsTr("Wake PC")
            visible: !selectedOnline && selectedWakeable
            onTriggered: computerModel.wakeComputer(selectedIndex)
        }
        NavigableMenuItem {
            checkable: true
            checked: showHiddenGames
            text: qsTr("Show hidden games")
            enabled: selectedOnline && selectedPaired
            onTriggered: {
                showHiddenGames = !showHiddenGames
                dropAppModel()
                refreshSelected()
            }
        }
        NavigableMenuItem {
            checkable: true
            checked: selectedVirtualDisplay
            text: qsTr("Use virtual display")
            // Apollo on Windows only
            visible: selectedOnline && selectedPaired && selectedVirtualDisplayCapable
            onTriggered: computerModel.setVirtualDisplay(selectedUuid, !selectedVirtualDisplay)
        }
        NavigableMenuItem {
            text: qsTr("Add PC manually")
            onTriggered: addPcDialog.open()
        }
        NavigableMenuItem {
            text: qsTr("Manage PCs…")
            onTriggered: {
                if (home.StackView.status !== StackView.Active) {
                    return
                }
                stackView.push("qrc:/gui/PcView.qml")
            }
        }
    }

    // --------------------------------------------------------------- dialogs

    ErrorMessageDialog {
        id: errorDialog
        helpUrl: "https://github.com/moonlight-stream/moonlight-docs/wiki/Setup-Guide"
    }

    NavigableMessageDialog {
        id: pairDialog
        closePolicy: Popup.CloseOnEscape

        property string pin : "0000"
        property bool pairingInProgress : false
        text: qsTr("Enter this PIN on your host PC. This dialog will close when pairing is completed.") + "\n\n" +
              qsTr("If your host PC is running Sunshine or Apollo, enter the PIN in its web UI.")
        bigText: pin
        standardButtons: Dialog.Cancel
        onAboutToShow: pairingInProgress = true
        onAboutToHide: pairingInProgress = false
    }

    NavigableMessageDialog {
        id: quitAppDialog
        property string appName : ""
        property bool segueToStream : false
        property string nextAppName: ""
        property int nextAppId: 0
        text: qsTr("Are you sure you want to quit %1? Any unsaved progress will be lost.").arg(appName)
        standardButtons: Dialog.Yes | Dialog.No

        function quitApp() {
            var component = Qt.createComponent("QuitSegue.qml")
            var params = {"appName": appName, "quitRunningAppFn": function() { appModel.quitRunningApp() }}
            if (segueToStream) {
                var nextSession = appModel.createSessionForApp(nextAppId)
                if (nextSession !== null) {
                    params.nextAppName = nextAppName
                    params.nextSession = nextSession
                }
                else {
                    params.nextAppName = null
                    params.nextSession = null
                }
            }
            else {
                params.nextAppName = null
                params.nextSession = null
            }
            stackView.push(component, params)
        }

        onAccepted: quitApp()
    }
}
