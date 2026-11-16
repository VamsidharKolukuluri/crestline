import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid

// Control Center: quick settings in one panel, like macOS. All system work happens in
// crestline-control; this file shows its status and sends it commands.
PlasmoidItem {
    id: root

    readonly property bool darkMode: Kirigami.Theme.textColor.hslLightness > 0.5

    Plasmoid.icon: "crestline-control-center-symbolic"
    preferredRepresentation: compactRepresentation
    // No hover tooltip: menu bar items on macOS just open when clicked.
    toolTipMainText: ""
    toolTipSubText: ""

    // A 16px glyph like the other status icons (Plasma's default scales it to the bar's height).
    compactRepresentation: MouseArea {
        property bool wasExpanded: false
        Layout.minimumWidth: Kirigami.Units.iconSizes.small + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        // Pressing closes an open popup before the click arrives, so decide from the state at press time.
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.small
            height: width
            source: Plasmoid.icon
            active: parent.containsMouse || root.expanded
        }
    }

    // Last `crestline-control status`, as key -> value ("none" means the machine doesn't have it).
    property var status: ({})
    // Slider values waiting to be sent; flushed by levelTimer so dragging doesn't spawn a process per step.
    property var pendingLevels: ({})

    readonly property string statusCommand: "crestline-control status"

    function refresh() {
        executable.connectSource(statusCommand);
    }

    function available(key) {
        return status[key] !== undefined && status[key] !== "none";
    }

    // Shows the new value at once, then applies it.
    function set(key, value) {
        const next = Object.assign({}, status);
        next[key] = value;
        status = next;
        executable.connectSource("crestline-control " + key + " " + value);
    }

    function setLevel(key, value) {
        pendingLevels[key] = Math.round(value);
        levelTimer.restart();
    }

    // Fetched once at login too, so the panel opens showing the last known state and then updates.
    Component.onCompleted: refresh()
    onExpandedChanged: if (root.expanded) refresh()

    Timer {
        id: levelTimer
        interval: 150
        onTriggered: {
            for (const key in root.pendingLevels) {
                executable.connectSource("crestline-control " + key + " " + root.pendingLevels[key]);
            }
            root.pendingLevels = {};
        }
    }

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            if (source === root.statusCommand) {
                const next = {};
                for (const line of data.stdout.split("\n")) {
                    const split = line.indexOf("=");
                    if (split > 0) {
                        next[line.slice(0, split)] = line.slice(split + 1);
                    }
                }
                root.status = next;
            } else if (!/ (volume|brightness) /.test(source)) {
                root.refresh(); // confirm toggles; sliders keep their own position
            }
            disconnectSource(source);
        }
    }

    // Spacing, on a 4px grid like macOS: the popup adds 12px around everything; groups sit 8px apart
    // on soft platters with 10px padding.
    readonly property int gap: 8
    readonly property int platterPadding: 10
    readonly property int platterRadius: 10
    readonly property color platterColor: Qt.alpha(Kirigami.Theme.textColor, 0.06)

    component Platter: Rectangle {
        default property alias content: inner.data
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 2 * root.platterPadding
        radius: root.platterRadius
        color: root.platterColor

        ColumnLayout {
            id: inner
            anchors.fill: parent
            anchors.margins: root.platterPadding
            spacing: 8
        }
    }

    component Toggle: Rectangle {
        id: tile
        property string key
        property string title
        property string detail
        property string iconName
        readonly property bool on: root.status[key] === "on"

        visible: root.available(key)
        Layout.fillWidth: true
        Layout.preferredWidth: 1 // equal columns
        implicitHeight: 52
        radius: root.platterRadius
        color: root.platterColor

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.platterPadding
            anchors.rightMargin: root.platterPadding
            spacing: 8

            // The round button carries the state, as in macOS: blue when on.
            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 14
                color: tile.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.10)

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: tile.iconName
                    isMask: true
                    color: tile.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: tile.title
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: tile.detail
                    visible: text.length > 0
                    font: Kirigami.Theme.smallFont
                    elide: Text.ElideRight
                    opacity: 0.6
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.set(tile.key, tile.on ? "off" : "on")
        }
    }

    // macOS Control Center's slider: a thick pill that fills from the left, with its symbol inside.
    component PillSlider: T.Slider {
        id: slider
        property string iconName
        Layout.fillWidth: true
        implicitHeight: 24
        from: 0
        to: 100
        stepSize: 1

        background: Rectangle {
            radius: height / 2
            color: Qt.alpha(Kirigami.Theme.textColor, 0.10)

            Rectangle {
                // Never narrower than the round end, so low values still read as a filled pill.
                // White in both modes, as on macOS.
                width: Math.max(height, slider.visualPosition * parent.width)
                height: parent.height
                radius: height / 2
                color: "white"
            }
            Kirigami.Icon {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                source: slider.iconName
                isMask: true
                color: "#3a3a3c" // on the white fill

            }
        }
        handle: Item {} // the end of the fill is the handle, as on macOS
    }

    component Level: Platter {
        id: level
        property string key
        property string title
        property string iconName
        visible: root.available(key)

        PlasmaComponents.Label {
            text: level.title
            font.weight: Font.DemiBold
        }
        PillSlider {
            iconName: level.iconName
            value: Number(root.status[level.key]) || 0
            onMoved: root.setLevel(level.key, value)
        }
    }

    // Two-way segmented control (Glossy / Frosted).
    component Segmented: Rectangle {
        id: segmented
        property var options: []   // [{text, value}]
        property string current
        signal picked(string value)

        // The kit's regular segmented control: 24px tall, 6px corners, black 8%.
        implicitWidth: row.implicitWidth + 4
        implicitHeight: 24
        radius: 6
        color: Qt.alpha(Kirigami.Theme.textColor, 0.08)

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 0

            Repeater {
                model: segmented.options
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool selected: modelData.value === segmented.current
                    width: label.implicitWidth + 24
                    height: segmented.height - 4
                    radius: 4 // concentric with the control's 6
                    // The chosen segment is lifted: white in light mode, a lighter grey in dark.
                    color: selected ? (root.darkMode ? Qt.alpha("white", 0.22) : "white") : "transparent"

                    PlasmaComponents.Label {
                        id: label
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: segmented.picked(parent.modelData.value)
                    }
                }
            }
        }
    }

    fullRepresentation: ColumnLayout {
        spacing: root.gap
        Layout.preferredWidth: 336
        Layout.minimumWidth: Layout.preferredWidth
        Layout.maximumWidth: Layout.preferredWidth
        Layout.minimumHeight: implicitHeight
        Layout.maximumHeight: implicitHeight

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: root.gap
            rowSpacing: root.gap

            Toggle {
                key: "wifi"
                title: i18n("Wi-Fi")
                detail: root.status.wifi === "on" ? (root.status.wifi_network || i18n("Not connected")) : i18n("Off")
                iconName: "network-wireless-symbolic"
            }
            Toggle {
                key: "bluetooth"
                title: i18n("Bluetooth")
                detail: root.status.bluetooth === "on" ? i18n("On") : i18n("Off")
                iconName: "network-bluetooth-symbolic"
            }
            Toggle {
                key: "dnd"
                title: i18n("Do Not Disturb")
                detail: root.status.dnd === "on" ? i18n("On") : i18n("Off")
                iconName: "notifications-disabled-symbolic"
            }
            Toggle {
                key: "dark"
                title: i18n("Dark Mode")
                detail: root.status.dark === "on" ? i18n("On") : i18n("Off")
                iconName: "weather-clear-night-symbolic"
            }
        }

        Platter {
            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: i18n("Glass")
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                Segmented {
                    options: [{ text: i18n("Glossy"), value: "glossy" }, { text: i18n("Frosted"), value: "frosted" }]
                    current: root.status.glass === "frosted" ? "frosted" : "glossy"
                    onPicked: value => root.set("glass", value)
                }
            }
        }

        Level {
            key: "brightness"
            title: i18n("Display")
            iconName: "brightness-high-symbolic"
        }
        Level {
            key: "volume"
            title: i18n("Sound")
            iconName: "audio-volume-high-symbolic"
        }
    }
}
