import QtQuick

// Shown by ksplashqml while Plasma starts after login: the Crestline logo on the night colour,
// with a thin line that fills as Plasma reports its startup stages.
Rectangle {
    id: root

    // Set by ksplashqml as startup progresses (1 to 6).
    property int stage

    color: "#070b1d"

    Image {
        id: logo
        anchors.centerIn: parent
        source: "file:///usr/share/pixmaps/crestline-logo.svg"
        sourceSize.width: 112
        sourceSize.height: 112
        opacity: 0

        NumberAnimation on opacity {
            to: 1
            duration: 600
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: track
        anchors.top: logo.bottom
        anchors.topMargin: 48
        anchors.horizontalCenter: parent.horizontalCenter
        width: 160
        height: 3
        radius: 1.5
        color: Qt.rgba(1, 1, 1, 0.14)

        Rectangle {
            width: track.width * Math.min(1, root.stage / 6)
            height: parent.height
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#5b8cff" }
                GradientStop { position: 1.0; color: "#a45bff" }
            }

            Behavior on width {
                NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
            }
        }
    }
}
