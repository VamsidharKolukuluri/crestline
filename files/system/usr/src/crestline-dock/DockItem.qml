import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// One icon in the dock: magnification, running dot, launch bounce and name tooltip.
Item {
    id: item

    required property var dock
    // Centre of this icon when nothing is magnified; magnification is computed from it.
    required property real restCentre
    property var iconSource
    property string label
    property bool running: false
    property bool starting: false
    // Apps can be dragged sideways to rearrange them; `moved` reports how far on release.
    property bool draggable: false
    property real dragOffset: 0

    signal tapped(int button)
    signal moved(real offset)

    readonly property real zoom: dock.zoomAt(restCentre)
    readonly property real iconSide: dock.iconSize * zoom
    property real bounce: 0

    width: iconSide
    height: dock.height
    z: drag.active ? 1 : 0
    transform: Translate { x: item.dragOffset }

    Kirigami.Icon {
        id: icon
        source: item.iconSource
        width: item.iconSide
        height: item.iconSide
        anchors.bottom: parent.bottom
        anchors.bottomMargin: item.dock.bottomGap + item.dock.padding + item.bounce
        anchors.horizontalCenter: parent.horizontalCenter
        smooth: true

        // A soft shadow lifts the icon off the glass (docs/DESIGN.md: dock icon shadow).
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: item.dock.dark ? 0.45 : 0.28
            blurMax: 12
            shadowBlur: 0.5
            shadowVerticalOffset: 2
            shadowHorizontalOffset: 0
        }
    }

    // Running indicator: the kit's 4px dot 3 below a 36px icon, scaled.
    Rectangle {
        visible: item.running
        width: 6
        height: 6
        radius: 3
        color: item.dock.dark ? "#e6ecff" : "#1d2340"
        opacity: 0.8
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: item.dock.bottomGap + item.dock.verticalPadding - 4 - height
    }

    // Bounce while the app is starting.
    SequentialAnimation {
        running: item.starting
        loops: Animation.Infinite
        onRunningChanged: if (!running) item.bounce = 0
        NumberAnimation { target: item; property: "bounce"; to: item.dock.iconSize * 0.35; duration: 280; easing.type: Easing.OutQuad }
        NumberAnimation { target: item; property: "bounce"; to: 0; duration: 280; easing.type: Easing.InQuad }
    }

    HoverHandler {
        id: hover
    }

    DragHandler {
        id: drag
        enabled: item.draggable
        target: null
        yAxis.enabled: false
        onActiveTranslationChanged: if (active) item.dragOffset = activeTranslation.x
        onActiveChanged: {
            if (!active) {
                item.moved(item.dragOffset);
                item.dragOffset = 0;
            }
        }
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onTapped: (eventPoint, button) => item.tapped(button)
    }

    // Name above the icon, styled like a macOS dock tooltip.
    Rectangle {
        visible: hover.hovered && item.dock.hoverAmount > 0.5 && item.label.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: icon.top
        anchors.bottomMargin: 8
        width: label.implicitWidth + 20
        height: label.implicitHeight + 8
        radius: 7
        color: item.dock.dark ? Qt.rgba(0.16, 0.17, 0.24, 0.92) : Qt.rgba(0.96, 0.96, 0.97, 0.94)
        border.width: 1
        border.color: item.dock.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.14)

        Text {
            id: label
            anchors.centerIn: parent
            text: item.label
            font.family: "Inter"
            font.pixelSize: 13
            color: item.dock.dark ? "#eef1ff" : "#1c1d22"
        }
    }
}
