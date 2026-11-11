import QtQuick
import QtQuick.Controls
import Crestline.Launchpad

Window {
    id: root

    // Shown from main.cpp once the layer-shell settings are applied.
    visible: false
    color: "transparent"
    title: "Launchpad"

    readonly property int columns: Math.max(3, Math.min(7, Math.floor((width - 160) / 152)))
    readonly property int rows: Math.max(2, Math.min(5, Math.floor((height - 300) / 140)))
    readonly property int perPage: columns * rows
    readonly property int pageCount: Math.max(1, Math.ceil(apps.count / perPage))
    property bool leaving: false

    // Zoom back out, then quit. Launchpad starts fresh each time it is opened.
    function dismiss() {
        if (leaving) {
            return;
        }
        leaving = true;
        outro.start();
    }

    AppModel {
        id: apps
        onLaunched: root.dismiss()
    }

    // Darken the frosted desktop a little so white labels stay readable.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.04, 0.05, 0.12, 0.38)
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        scale: 1.08

        Component.onCompleted: intro.start()

        TextField {
            id: search
            anchors.horizontalCenter: parent.horizontalCenter
            y: 56
            width: 280
            focus: true
            placeholderText: qsTr("Search")
            horizontalAlignment: activeFocus || text.length > 0 ? Text.AlignLeft : Text.AlignHCenter
            font.family: "Inter"
            font.pixelSize: 14
            onTextChanged: {
                apps.filter = text;
                pages.currentIndex = 0;
            }
            Keys.onReturnPressed: if (apps.count > 0) apps.launch(0)
            Keys.onEscapePressed: {
                if (text.length > 0) {
                    text = "";
                } else {
                    root.dismiss();
                }
            }
            Keys.onLeftPressed: event => {
                if (text.length === 0) {
                    pages.decrementCurrentIndex();
                } else {
                    event.accepted = false;
                }
            }
            Keys.onRightPressed: event => {
                if (text.length === 0) {
                    pages.incrementCurrentIndex();
                } else {
                    event.accepted = false;
                }
            }
        }

        ListView {
            id: pages
            anchors.top: search.bottom
            anchors.topMargin: 40
            anchors.bottom: dots.top
            anchors.bottomMargin: 24
            anchors.left: parent.left
            anchors.right: parent.right
            orientation: ListView.Horizontal
            snapMode: ListView.SnapOneItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: 300
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            model: root.pageCount

            delegate: Item {
                id: page
                required property int index

                width: pages.width
                height: pages.height

                // Clicking empty space closes Launchpad, as on macOS.
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.dismiss()
                }

                // A full-page frame, so a partly filled page (search results) fills from the top-left like macOS.
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.columns * 136 + (root.columns - 1) * 16
                    height: root.rows * 128 + (root.rows - 1) * 12

                    Grid {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        columns: root.columns
                        columnSpacing: 16
                        rowSpacing: 12

                        Repeater {
                            // Depends on apps.revision so tiles are rebuilt whenever the search changes the list.
                            model: apps.revision >= 0 ? Math.max(0, Math.min(root.perPage, apps.count - page.index * root.perPage)) : 0

                            delegate: AppTile {
                                required property int index
                                app: apps.get(page.index * root.perPage + index)
                                onActivated: apps.launch(page.index * root.perPage + index)
                            }
                        }
                    }
                }
            }

            // The mouse wheel turns pages.
            WheelHandler {
                property real accumulated: 0
                onWheel: event => {
                    accumulated += event.angleDelta.y + event.angleDelta.x;
                    if (accumulated <= -120) {
                        pages.incrementCurrentIndex();
                        accumulated = 0;
                    } else if (accumulated >= 120) {
                        pages.decrementCurrentIndex();
                        accumulated = 0;
                    }
                }
            }
        }

        // Page dots.
        Row {
            id: dots
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 72
            spacing: 10
            visible: root.pageCount > 1

            Repeater {
                model: root.pageCount
                delegate: Rectangle {
                    required property int index
                    width: 8
                    height: 8
                    radius: 4
                    color: "white"
                    opacity: index === pages.currentIndex ? 0.95 : 0.4

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: pages.currentIndex = parent.index
                    }
                }
            }
        }
    }

    ParallelAnimation {
        id: intro
        NumberAnimation { target: content; property: "opacity"; to: 1; duration: 200 }
        NumberAnimation { target: content; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutCubic }
    }

    ParallelAnimation {
        id: outro
        onFinished: Qt.quit()
        NumberAnimation { target: content; property: "opacity"; to: 0; duration: 160 }
        NumberAnimation { target: content; property: "scale"; to: 1.08; duration: 180; easing.type: Easing.InCubic }
    }
}
