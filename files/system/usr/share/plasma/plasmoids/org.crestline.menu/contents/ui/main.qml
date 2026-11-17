import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid

// The logo at the left of the menu bar. Like the Apple menu: system actions, not an app launcher
// (apps live in Launchpad and Spotlight).
PlasmoidItem {
    id: root

    readonly property bool darkMode: Kirigami.Theme.textColor.hslLightness > 0.5

    // Plasma draws the menu-bar button from this icon; clicking it opens the popup below.
    Plasmoid.icon: "crestline-logo-symbolic" // single colour, like the other menu-bar icons
    preferredRepresentation: compactRepresentation
    // No hover tooltip: menu bar items on macOS just open when clicked.
    toolTipMainText: ""
    toolTipSubText: ""

    readonly property string logoutPrompt: "dbus-send --session --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt."

    // "glossy" or "frosted"; read from crestline-glass each time the menu opens.
    property string glassStyle: "glossy"

    function run(command) {
        root.expanded = false;
        executable.connectSource(command);
    }

    function setGlass(style) {
        root.glassStyle = style;
        executable.connectSource("crestline-glass " + style);
    }

    onExpandedChanged: if (root.expanded) executable.connectSource("crestline-glass status")

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            if (source === "crestline-glass status") {
                root.glassStyle = data.stdout.trim() || "glossy";
            }
            disconnectSource(source);
        }
    }

    // Laid out as the macOS 27 UI kit draws a regular menu (docs/KIT-AUDIT.md): the popup pads its
    // content by 12px, so rows reach back out to sit 5px from the menu's edge; 24px rows with an
    // 8px-radius highlight; text 30px inside the highlight (macOS reserves a check-mark column there
    // even when nothing is checkable); 6px above the first row, 5px below the last; separators 11px
    // tall with a hairline centred in them, running from 16px in to 16px in.
    readonly property int edgeInset: 5
    readonly property int popupPadding: 12
    readonly property int textInset: 30
    readonly property int contentInset: 16 // separators and trailing controls, from the menu's edge

    component Entry: MouseArea {
        id: entry
        property string text
        property string command
        Layout.fillWidth: true
        Layout.leftMargin: root.edgeInset - root.popupPadding
        Layout.rightMargin: root.edgeInset - root.popupPadding
        implicitHeight: 24
        hoverEnabled: true
        onClicked: root.run(command)

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: Kirigami.Theme.highlightColor
            visible: entry.containsMouse
        }
        PlasmaComponents.Label {
            anchors.left: parent.left
            anchors.leftMargin: root.textInset
            anchors.verticalCenter: parent.verticalCenter
            text: entry.text
            font.weight: Font.Normal
            color: entry.containsMouse ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
    }

    component Divider: Item {
        Layout.fillWidth: true
        Layout.leftMargin: root.contentInset - root.popupPadding
        Layout.rightMargin: root.contentInset - root.popupPadding
        implicitHeight: 11
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            color: Qt.alpha(Kirigami.Theme.textColor, root.darkMode ? 0.08 : 0.07)
        }
    }

    // Two-way segmented control (Glossy / Frosted), as in Control Center.
    component Segmented: Rectangle {
        id: segmented
        property var options: []   // [{text, value}]
        property string current
        signal picked(string value)

        implicitWidth: row.implicitWidth + 4
        implicitHeight: 24
        radius: 6 // the kit's regular segmented control
        color: Qt.alpha(Kirigami.Theme.textColor, 0.08)

        Row {
            id: row
            anchors.centerIn: parent

            Repeater {
                model: segmented.options
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool selected: modelData.value === segmented.current
                    width: label.implicitWidth + 20
                    height: segmented.height - 4
                    radius: 4 // concentric with the control's 6
                    // The chosen segment is lifted: white in light mode, a lighter grey in dark.
                    color: selected ? (root.darkMode ? Qt.alpha("white", 0.22) : "white") : "transparent"

                    PlasmaComponents.Label {
                        id: label
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: Font.Normal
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
        spacing: 0
        Layout.preferredWidth: 220
        Layout.minimumWidth: Layout.preferredWidth
        Layout.maximumWidth: Layout.preferredWidth
        Layout.minimumHeight: implicitHeight
        Layout.maximumHeight: implicitHeight

        Entry {
            Layout.topMargin: 6 - root.popupPadding
            text: i18n("About This Computer")
            command: "crestline-about"
        }
        Divider {}
        Entry {
            text: i18n("System Settings…")
            command: "systemsettings"
        }
        Entry {
            text: i18n("App Store…")
            command: "plasma-discover"
        }
        Divider {}
        // Glass look for the dock, menu bar and menus. Applies immediately; the menu stays open.
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: root.edgeInset + root.textInset - root.popupPadding
            Layout.rightMargin: root.contentInset - root.popupPadding
            implicitHeight: 28
            spacing: 8

            PlasmaComponents.Label {
                text: i18n("Glass")
                font.weight: Font.Normal
                Layout.fillWidth: true
            }
            Segmented {
                options: [{ text: i18n("Glossy"), value: "glossy" }, { text: i18n("Frosted"), value: "frosted" }]
                current: root.glassStyle
                onPicked: value => root.setGlass(value)
            }
        }
        Divider {}
        Entry {
            // Turns the pointer into a target: click a frozen window to close it.
            text: i18n("Force Quit…")
            command: "dbus-send --session --type=method_call --dest=org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut string:'Kill Window'"
        }
        Divider {}
        Entry {
            text: i18n("Sleep")
            command: "systemctl suspend"
        }
        Entry {
            text: i18n("Restart…")
            command: root.logoutPrompt + "promptReboot"
        }
        Entry {
            text: i18n("Shut Down…")
            command: root.logoutPrompt + "promptShutDown"
        }
        Divider {}
        Entry {
            text: i18n("Lock Screen")
            command: "loginctl lock-session"
        }
        Entry {
            Layout.bottomMargin: root.edgeInset - root.popupPadding
            text: i18n("Log Out…")
            command: root.logoutPrompt + "promptLogout"
        }
    }
}
