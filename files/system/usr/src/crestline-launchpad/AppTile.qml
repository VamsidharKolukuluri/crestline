import QtQuick
import org.kde.kirigami as Kirigami

// One entry in the Launchpad grid: a large icon with its name underneath. A folder shows a frosted
// tile with small previews of the apps inside.
Item {
    id: tile

    // {name, icon, row, isFolder, preview} from AppModel.get().
    required property var app
    signal activated()

    readonly property bool isFolder: app.isFolder === true

    width: 136
    height: 128

    Item {
        id: art
        width: 80
        height: 80
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 6
        scale: mouse.pressed ? 0.9 : (mouse.containsMouse ? 1.06 : 1)
        Behavior on scale {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }

        Kirigami.Icon {
            anchors.fill: parent
            visible: !tile.isFolder
            source: tile.app.icon || "application-x-executable"
        }

        Rectangle {
            anchors.fill: parent
            visible: tile.isFolder
            radius: 18 // 22.5% of the 80px tile, the app icons' corner (docs/KIT-AUDIT.md, App icons)
            color: Qt.rgba(1, 1, 1, 0.22)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.45)

            Grid {
                anchors.centerIn: parent
                columns: 3
                spacing: 4

                Repeater {
                    model: tile.isFolder ? tile.app.preview : []
                    delegate: Kirigami.Icon {
                        required property var modelData
                        width: 18
                        height: 18
                        source: modelData
                    }
                }
            }
        }
    }

    Text {
        anchors.top: art.bottom
        anchors.topMargin: 8
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: tile.app.name || ""
        font.family: "Inter"
        font.pixelSize: 13
        color: "white"
        style: Text.Raised
        styleColor: Qt.rgba(0, 0, 0, 0.35)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.activated()
    }
}
