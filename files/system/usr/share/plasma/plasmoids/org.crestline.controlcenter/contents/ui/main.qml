import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid

// Control Center: quick settings in one panel, like macOS. All system work happens in
// crestline-control; this file shows its status and sends it commands.
PlasmoidItem {
    id: root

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

    component Toggle: Rectangle {
        id: tile
        property string key
        property string title
        property string detail
        property string iconName
        readonly property bool on: root.status[key] === "on"

        visible: root.available(key)
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.gridUnit * 3
        radius: Kirigami.Units.cornerRadius * 2
        color: on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.07)

        RowLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            Rectangle {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 1.6
                Layout.preferredHeight: Layout.preferredWidth
                radius: width / 2
                color: tile.on ? Qt.alpha(Kirigami.Theme.highlightedTextColor, 0.25) : Qt.alpha(Kirigami.Theme.textColor, 0.10)

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Kirigami.Units.iconSizes.small
                    height: width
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
                    color: tile.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: tile.detail
                    visible: text.length > 0
                    font: Kirigami.Theme.smallFont
                    elide: Text.ElideRight
                    opacity: 0.75
                    color: tile.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.set(tile.key, tile.on ? "off" : "on")
        }
    }

    component Level: ColumnLayout {
        id: level
        property string key
        property string title
        property string iconName

        visible: root.available(key)
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents.Label {
            text: level.title
            font.weight: Font.DemiBold
        }
        RowLayout {
            Layout.fillWidth: true

            Kirigami.Icon {
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Layout.preferredWidth
                source: level.iconName
            }
            PlasmaComponents.Slider {
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 1
                value: Number(root.status[level.key]) || 0
                onMoved: root.setLevel(level.key, value)
            }
        }
    }

    fullRepresentation: ColumnLayout {
        spacing: Kirigami.Units.largeSpacing
        Layout.preferredWidth: Kirigami.Units.gridUnit * 18
        Layout.minimumWidth: Layout.preferredWidth
        Layout.maximumWidth: Layout.preferredWidth
        Layout.minimumHeight: implicitHeight
        Layout.maximumHeight: implicitHeight

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Kirigami.Units.smallSpacing * 2
            rowSpacing: Kirigami.Units.smallSpacing * 2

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

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                text: i18n("Glass")
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            // Not checkable: clicking would set `checked` itself and break the binding to status.
            PlasmaComponents.ToolButton {
                text: i18n("Glossy")
                checked: root.status.glass !== "frosted"
                onClicked: root.set("glass", "glossy")
            }
            PlasmaComponents.ToolButton {
                text: i18n("Frosted")
                checked: root.status.glass === "frosted"
                onClicked: root.set("glass", "frosted")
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
