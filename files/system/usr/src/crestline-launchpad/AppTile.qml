import QtQuick
import org.kde.kirigami as Kirigami

// One app in the Launchpad grid: a large icon with its name underneath.
Item {
    id: tile

    // {name, icon, row} from AppModel.get().
    required property var app
    signal activated()

    width: 136
    height: 128

    Kirigami.Icon {
        id: icon
        source: tile.app.icon || "application-x-executable"
        width: 80
        height: 80
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 6
        scale: mouse.pressed ? 0.9 : (mouse.containsMouse ? 1.06 : 1)
        Behavior on scale {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }

    Text {
        anchors.top: icon.bottom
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
