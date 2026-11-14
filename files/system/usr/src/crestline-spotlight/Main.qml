import QtQuick
import org.kde.kirigami as Kirigami
import Crestline.Spotlight

// A glass search bar near the top of the screen; results appear beneath it as you type.
Window {
    id: root

    // Shown and hidden by toggle(), called from main.cpp; it stays running in between, like Spotlight.
    visible: false
    color: "transparent"
    title: qsTr("Search")

    readonly property bool dark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark
    // Read each time Search opens, since it may have changed since login.
    property bool glossy: true
    readonly property color textColor: dark ? "#f2f4ff" : "#1c1d22"
    // Selected rows carry white text, so dark mode uses a deeper blue than its usual accent.
    readonly property color accent: dark ? "#4a74e8" : "#5b8cff"
    readonly property int radius: 20 // as the dock's
    readonly property int fieldHeight: 52
    readonly property int rowHeight: 40
    readonly property int maxListHeight: 440
    readonly property bool showResults: field.text.trim().length > 0 && list.count > 0

    function updateBlur() {
        SearchHelper.setBlurRegion(root, Qt.rect(panel.x, panel.y, panel.width, panel.height), root.radius);
    }

    function toggle() {
        if (visible) {
            dismiss();
        } else {
            present();
        }
    }

    function present() {
        glossy = SearchHelper.readGlassStyle() !== "frosted";
        panel.opacity = 0;
        panel.scale = 0.97;
        visible = true;
        requestActivate();
        field.forceActiveFocus();
        updateBlur();
        appear.restart();
    }

    // The surface is new each time it's shown; set the blur area again once it exists.
    onVisibleChanged: if (visible) Qt.callLater(updateBlur)

    function dismiss() {
        visible = false;
        field.text = "";
    }

    function runCurrent() {
        if (list.count === 0) {
            return;
        }
        if (results.run(results.index(Math.max(0, list.currentIndex), 0))) {
            dismiss();
        }
    }

    ResultsModel {
        id: results
        queryString: field.text
        // Groups in Spotlight's order: apps first, then sums and conversions, then settings; the
        // rest follow by relevance.
        favoriteIds: ["krunner_services", "calculator", "unitconverter", "krunner_systemsettings"]
        // Some runners rewrite the query (e.g. completing a path); follow them.
        onQueryStringChangeRequested: (queryString, pos) => {
            field.text = queryString;
            field.cursorPosition = pos;
        }
    }

    // A click anywhere outside the panel closes Search.
    MouseArea {
        anchors.fill: parent
        onClicked: root.dismiss()
    }

    // A deep, soft shadow, as macOS gives Spotlight, so the panel stands clear of whatever is behind
    // it (a white window, say). KWin draws no shadow for this surface; the panel's own shape is cut
    // out so the glass isn't darkened.
    Canvas {
        readonly property int spread: 48
        x: panel.x - spread
        y: panel.y - spread
        width: panel.width + spread * 2
        height: panel.height + spread * 2
        opacity: panel.opacity
        scale: panel.scale
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        // Search stays running across light/dark switches; the shadow's strength follows.
        readonly property bool dark: root.dark
        onDarkChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const outline = () => {
                ctx.beginPath();
                ctx.roundedRect(spread, spread, panel.width, panel.height, root.radius, root.radius);
                ctx.closePath();
            };
            ctx.shadowColor = Qt.rgba(0, 0, 0, root.dark ? 0.5 : 0.24);
            ctx.shadowBlur = 40;
            ctx.shadowOffsetY = 12;
            ctx.fillStyle = "black";
            outline();
            ctx.fill();
            ctx.shadowColor = "transparent";
            ctx.globalCompositeOperation = "destination-out";
            outline();
            ctx.fill();
        }
    }

    Rectangle {
        id: panel

        readonly property real listHeight: Math.min(list.contentHeight, root.maxListHeight)

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.22)
        width: 680
        height: root.fieldHeight + (root.showResults ? 1 + listHeight + 12 : 0)
        radius: root.radius
        clip: true
        // Like the dock's glass, but fuller so text stays readable over any wallpaper.
        color: root.glossy
            ? (root.dark ? Qt.rgba(0.08, 0.09, 0.16, 0.50) : Qt.rgba(1, 1, 1, 0.50))
            : (root.dark ? Qt.rgba(0.08, 0.09, 0.16, 0.72) : Qt.rgba(1, 1, 1, 0.72))
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, root.glossy ? (root.dark ? 0.32 : 0.80) : (root.dark ? 0.18 : 0.55))

        opacity: 0
        scale: 0.97
        ParallelAnimation {
            id: appear
            NumberAnimation { target: panel; property: "opacity"; to: 1; duration: 200; easing.type: Easing.OutCubic }
            NumberAnimation { target: panel; property: "scale"; to: 1; duration: 200; easing.type: Easing.OutCubic }
        }

        Behavior on height {
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }
        onXChanged: root.updateBlur()
        onYChanged: root.updateBlur()
        onWidthChanged: root.updateBlur()
        onHeightChanged: root.updateBlur()

        // Clicks on the panel itself don't close Search.
        MouseArea {
            anchors.fill: parent
        }

        // Soft highlight across the top, for the glass sheen.
        Rectangle {
            x: 1
            y: 1
            width: parent.width - 2
            height: root.fieldHeight
            radius: root.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, root.dark ? 0.12 : 0.35) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0) }
            }
        }

        Kirigami.Icon {
            source: "search"
            isMask: true
            color: root.textColor
            opacity: 0.6
            width: 22
            height: 22
            x: 18
            y: (root.fieldHeight - height) / 2
        }

        TextInput {
            id: field
            x: 52
            width: panel.width - x - 18
            height: root.fieldHeight
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            font.family: "Inter"
            font.pixelSize: 22
            color: root.textColor
            selectionColor: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
            selectedTextColor: root.textColor

            onTextChanged: list.currentIndex = 0
            Keys.onEscapePressed: {
                if (text.length > 0) {
                    text = "";
                } else {
                    root.dismiss();
                }
            }
            Keys.onReturnPressed: root.runCurrent()
            Keys.onEnterPressed: root.runCurrent()
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: field.text.length === 0
                text: qsTr("Search apps, files and more")
                font: field.font
                color: root.textColor
                opacity: 0.45
            }
        }

        Rectangle {
            visible: root.showResults
            y: root.fieldHeight
            width: panel.width
            height: 1
            color: root.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08)
        }

        ListView {
            id: list
            x: 8
            y: root.fieldHeight + 1 + 6
            width: panel.width - 16
            height: panel.listHeight
            visible: root.showResults
            model: results
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0

            section.property: "category"
            section.delegate: Text {
                required property string section
                width: list.width
                height: 26
                leftPadding: 12
                bottomPadding: 5
                verticalAlignment: Text.AlignBottom
                text: section
                font.family: "Inter"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: root.textColor
                opacity: 0.5
            }

            delegate: ResultRow {
                required property int index
                width: list.width
                height: root.rowHeight
                selected: ListView.isCurrentItem
                textColor: root.textColor
                accent: root.accent
                onActivated: {
                    list.currentIndex = index;
                    root.runCurrent();
                }
            }
        }
    }
}
