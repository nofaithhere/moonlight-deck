import QtQuick 2.0
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2

import MoonlightDeck 1.0

NavigableDialog {
    id: dialog

    property alias text: dialogLabel.dialogText
    property alias showSpinner: dialogSpinner.visible
    property alias imageSrc: dialogImage.source

    // Optional short string shown large under the message, e.g. a pairing
    // PIN that has to be read from across the room.
    property alias bigText: bigLabel.text

    property string helpText
    property string helpUrl : "https://github.com/moonlight-stream/moonlight-docs/wiki/Troubleshooting"
    property string helpTextSeparator : " "

    onOpened: {
        // Force keyboard focus on the label so keyboard navigation works
        if (dialogButtonBox.count > 0) {
            dialogButtonBox.itemAt(dialogButtonBox.count - 1).forceActiveFocus(Qt.TabFocus)
        }
    }

    ColumnLayout {
        spacing: Theme.spacing

        RowLayout {
            spacing: Theme.spacing

            BusyIndicator {
                id: dialogSpinner
                visible: false
                running: visible
            }

            Image {
                id: dialogImage
                source: (standardButtons & Dialog.Yes) ?
                            "qrc:/res/baseline-help_outline-24px.svg" :
                            "qrc:/res/baseline-error_outline-24px.svg"
                sourceSize {
                    // The icon should be square so use the height as the width too
                    width: 50
                    height: 50
                }
                visible: !showSpinner
            }

            Label {
                property string dialogText

                id: dialogLabel
                text: dialogText + ((helpText && (standardButtons & Dialog.Help)) ? (helpTextSeparator + helpText) : "")
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                elide: Label.ElideRight
                color: Theme.text
                font.pointSize: Theme.fontBody

                // Cap the width so the dialog doesn't grow horizontally forever. This
                // will cause word wrap to kick in. The minimum keeps short messages
                // from producing a cramped dialog.
                Layout.minimumWidth: 280
                Layout.maximumWidth: 480
                Layout.maximumHeight: 400
            }
        }

        Label {
            id: bigLabel
            visible: text.length > 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            color: Theme.accent
            font.pointSize: Theme.fontHero * 1.5
            font.bold: true
            font.letterSpacing: 6
        }
    }

    footer: DialogButtonBox {
        id: dialogButtonBox
        standardButtons: dialog.standardButtons
        alignment: Qt.AlignRight

        delegate: Button {
            flat: true
            font.pointSize: Theme.fontBody

            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
            Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocus)
            Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.TabFocus)
        }

        onHelpRequested: {
            Qt.openUrlExternally(helpUrl)
            close()
        }
    }
}
