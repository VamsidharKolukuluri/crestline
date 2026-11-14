import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Crestline.Dock

// "Empty the Trash?" as a macOS-style alert: the same small card as Shut Down / Restart / Log Out,
// with Cancel as the blue default. Enter and Escape cancel; deleting needs a click on Empty Trash.
// main.cpp makes this a layer-shell surface, so it isn't listed as a running app the way a plain
// dialog from the dock's process was.
Window {
    id: alert
    objectName: "trashAlert"
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint
    title: qsTr("Empty the Trash?")

    readonly property int shadowRoom: 48 // space around the card for its shadow
    width: card.width + 2 * shadowRoom
    height: card.height + 2 * shadowRoom

    function cancel() {
        alert.visible = false;
    }
    function confirm() {
        alert.visible = false;
        DockHelper.emptyTrashNow();
    }

    onVisibleChanged: if (visible) focusScope.forceActiveFocus()

    // A capsule button; the default one is filled blue, the rest are quiet.
    component AlertButton: Rectangle {
        id: button
        property string text
        property bool primary: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 28
        radius: height / 2
        color: primary ? Kirigami.Theme.highlightColor
                       : Qt.alpha(Kirigami.Theme.textColor, mouse.containsMouse ? 0.14 : 0.08)
        opacity: mouse.pressed ? 0.8 : 1

        Text {
            anchors.centerIn: parent
            text: button.text
            font.family: Kirigami.Theme.defaultFont.family
            font.pointSize: Kirigami.Theme.defaultFont.pointSize
            font.weight: button.primary ? Font.DemiBold : Font.Normal
            color: button.primary ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
    }

    FocusScope {
        id: focusScope
        anchors.fill: parent
        focus: true
        // The card follows the light or dark theme.
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property bool darkMode: Kirigami.Theme.textColor.hslLightness > 0.5

        Keys.onEscapePressed: alert.cancel()
        Keys.onReturnPressed: alert.cancel()
        Keys.onEnterPressed: alert.cancel()

        Kirigami.ShadowedRectangle {
            id: card
            anchors.centerIn: parent
            width: 280
            height: column.implicitHeight + 2 * 20
            radius: 16
            color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.96)
            border.width: 1
            border.color: Qt.alpha(focusScope.darkMode ? "white" : "black", focusScope.darkMode ? 0.16 : 0.08)
            shadow.size: 40
            shadow.yOffset: 12
            shadow.color: Qt.rgba(0, 0, 0, 0.35)

            ColumnLayout {
                id: column
                anchors.fill: parent
                anchors.margins: 20
                spacing: 0

                Kirigami.Icon {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    source: "user-trash-full"
                }

                Text {
                    Layout.topMargin: 14
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.family: Kirigami.Theme.defaultFont.family
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                    font.weight: Font.Bold
                    color: Kirigami.Theme.textColor
                    text: qsTr("Are you sure you want to permanently erase the items in the Trash?")
                }

                Text {
                    Layout.topMargin: 6
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.family: Kirigami.Theme.smallFont.family
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    color: Kirigami.Theme.textColor
                    opacity: 0.75
                    text: qsTr("You can't undo this action.")
                }

                ColumnLayout {
                    Layout.topMargin: 18
                    Layout.fillWidth: true
                    spacing: 8

                    AlertButton {
                        text: qsTr("Empty Trash")
                        onClicked: alert.confirm()
                    }
                    AlertButton {
                        text: qsTr("Cancel")
                        primary: true
                        onClicked: alert.cancel()
                    }
                }
            }
        }
    }
}
