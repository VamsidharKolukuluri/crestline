import QtQuick
import org.kde.kirigami as Kirigami

// One search result: icon, name and a dimmer description on the same line, filled with the accent
// colour when selected (as in macOS Spotlight).
Rectangle {
    id: row

    required property var model
    property bool selected: false
    property color textColor
    property color accent

    signal activated()

    radius: 12 // concentric with the panel: its 20px corner less the list's 8px inset
    color: selected ? accent : (hover.hovered ? Qt.rgba(textColor.r, textColor.g, textColor.b, 0.08) : "transparent")

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: row.activated()
    }

    Kirigami.Icon {
        id: icon
        source: row.model.decoration
        width: 28
        height: 28
        x: 10
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        id: title
        x: icon.x + icon.width + 12
        width: Math.min(implicitWidth, row.width - x - 16)
        anchors.verticalCenter: parent.verticalCenter
        text: row.model.display
        elide: Text.ElideRight
        font.family: "Inter"
        font.pixelSize: 14
        color: row.selected ? "white" : row.textColor
    }

    Text {
        x: title.x + title.width + 8
        width: row.width - x - 14
        visible: text.length > 0 && width > 40
        anchors.verticalCenter: parent.verticalCenter
        text: row.model.subtext || ""
        elide: Text.ElideRight
        font.family: "Inter"
        font.pixelSize: 13
        color: row.selected ? "white" : row.textColor
        opacity: 0.6
    }
}
