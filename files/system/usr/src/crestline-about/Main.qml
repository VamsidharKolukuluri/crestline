import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Crestline.About

// About This Computer, laid out like macOS's About This Mac: the logo, the computer's name, a few
// right/left aligned rows, then More Info… Fixed size; follows light and dark through the palette.
Window {
    id: root

    readonly property int fixedWidth: 300
    readonly property int fixedHeight: 450

    visible: true
    // No title in the title bar, like About This Mac (an empty one would fall back to the app's id).
    title: " "
    width: fixedWidth
    height: fixedHeight
    minimumWidth: fixedWidth
    maximumWidth: fixedWidth
    minimumHeight: fixedHeight
    maximumHeight: fixedHeight
    color: palette.window

    SystemPalette {
        id: palette
    }

    Shortcut {
        sequences: [StandardKey.Close, "Escape"]
        onActivated: root.close()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 28
        anchors.bottomMargin: 20
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 0

        Image {
            Layout.alignment: Qt.AlignHCenter
            source: "file:///usr/share/pixmaps/crestline-logo.svg"
            sourceSize.width: 112
            sourceSize.height: 112
        }

        Text {
            Layout.topMargin: 18
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: SystemInfo.computer
            font.pixelSize: 22
            font.weight: Font.DemiBold
            color: palette.windowText
        }

        Text {
            Layout.topMargin: 2
            Layout.fillWidth: true
            visible: SystemInfo.maker.length > 0
            horizontalAlignment: Text.AlignHCenter
            text: SystemInfo.maker
            font.pixelSize: 12
            color: palette.windowText
            opacity: 0.6
        }

        GridLayout {
            Layout.topMargin: 22
            Layout.alignment: Qt.AlignHCenter
            columns: 2
            columnSpacing: 10
            rowSpacing: 7

            component Label: Text {
                Layout.alignment: Qt.AlignRight | Qt.AlignTop
                font.pixelSize: 12
                color: palette.windowText
                opacity: 0.6
            }
            component Value: Text {
                Layout.maximumWidth: 170
                wrapMode: Text.Wrap
                font.pixelSize: 12
                color: palette.windowText
            }

            Label { text: qsTr("Processor") }
            Value { text: SystemInfo.processor }
            Label { text: qsTr("Memory") }
            Value { text: SystemInfo.memory }
            Label { text: qsTr("Graphics") }
            Value { text: SystemInfo.graphics }
            Label { text: qsTr("Storage") }
            Value { text: SystemInfo.storage }
            Label { text: qsTr("System") }
            Value { text: SystemInfo.system }
        }

        Item {
            Layout.fillHeight: true
        }

        Button {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("More Info…")
            onClicked: SystemInfo.openInfoCenter()
        }

        Text {
            Layout.topMargin: 16
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: qsTr("Crestline is built on Fedora and KDE Plasma,\nfree and open-source software.")
            font.pixelSize: 10
            color: palette.windowText
            opacity: 0.45
        }
    }
}
