import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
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
    // The Utilities folder is open on top of the grid.
    property bool folderOpen: false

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
        onFolderRequested: root.folderOpen = true
    }

    // Contents of the Utilities folder.
    AppModel {
        id: utilities
        utilitiesOnly: true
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
            width: 260
            height: 32
            focus: true
            placeholderText: qsTr("Search")
            font.family: "Inter"
            font.pixelSize: 14
            // A translucent pill over the frosted desktop, as in macOS.
            color: "white"
            placeholderTextColor: Qt.rgba(1, 1, 1, 0.72)
            selectionColor: Qt.rgba(1, 1, 1, 0.35)
            selectedTextColor: "white"
            leftPadding: 34
            rightPadding: 14
            verticalAlignment: TextInput.AlignVCenter
            background: Rectangle {
                radius: height / 2
                color: Qt.rgba(1, 1, 1, search.activeFocus ? 0.22 : 0.16)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, search.activeFocus ? 0.5 : 0.3)

                Kirigami.Icon {
                    source: "search"
                    isMask: true
                    color: Qt.rgba(1, 1, 1, 0.8)
                    width: 16
                    height: 16
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            onTextChanged: {
                root.folderOpen = false;
                apps.filter = text;
                pages.currentIndex = 0;
            }
            Keys.onReturnPressed: if (apps.count > 0) apps.launch(0)
            Keys.onEscapePressed: {
                if (root.folderOpen) {
                    root.folderOpen = false;
                } else if (text.length > 0) {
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
            // Fades back while the Utilities folder is open, so its panel reads cleanly.
            opacity: root.folderOpen ? 0.12 : 1
            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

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

    // The open Utilities folder: a frosted panel over the dimmed grid. Clicking outside it closes it.
    Item {
        id: folder
        anchors.fill: parent
        opacity: root.folderOpen ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        // Dims the grid behind the folder; clicking it closes the folder.
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.02, 0.03, 0.08, 0.35)

            MouseArea {
                anchors.fill: parent
                onClicked: root.folderOpen = false
            }
        }

        Text {
            anchors.horizontalCenter: panel.horizontalCenter
            anchors.bottom: panel.top
            anchors.bottomMargin: 18
            text: qsTr("Utilities")
            font.family: "Inter"
            font.pixelSize: 26
            font.weight: Font.DemiBold
            color: "white"
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.3)
        }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: Math.min(5 * 152 + 48, parent.width - 96)
            height: Math.min(grid.contentHeight + 48, parent.height - 260)
            radius: 32
            color: Qt.rgba(1, 1, 1, 0.20)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.45)
            scale: root.folderOpen ? 1 : 0.9
            Behavior on scale {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }

            // Clicks inside the panel stay inside it.
            MouseArea {
                anchors.fill: parent
            }

            GridView {
                id: grid
                anchors.fill: parent
                anchors.margins: 24
                cellWidth: 152
                cellHeight: 140
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: utilities.revision >= 0 ? utilities.count : 0

                delegate: AppTile {
                    required property int index
                    app: utilities.get(index)
                    onActivated: utilities.launch(index)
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
