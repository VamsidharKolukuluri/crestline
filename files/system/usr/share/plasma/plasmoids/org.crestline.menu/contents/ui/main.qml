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

    component Entry: PlasmaComponents.ItemDelegate {
        property string command
        Layout.fillWidth: true
        onClicked: root.run(command)
    }

    component Divider: Kirigami.Separator {
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        Layout.bottomMargin: Kirigami.Units.smallSpacing
    }

    fullRepresentation: ColumnLayout {
        spacing: 0
        Layout.preferredWidth: Kirigami.Units.gridUnit * 13
        Layout.minimumWidth: Layout.preferredWidth
        Layout.maximumWidth: Layout.preferredWidth
        Layout.minimumHeight: implicitHeight
        Layout.maximumHeight: implicitHeight

        Entry {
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
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                text: i18n("Glass")
                Layout.fillWidth: true
            }
            // Not checkable: clicking would set `checked` itself and break the binding to glassStyle.
            PlasmaComponents.ToolButton {
                text: i18n("Glossy")
                checked: root.glassStyle === "glossy"
                onClicked: root.setGlass("glossy")
            }
            PlasmaComponents.ToolButton {
                text: i18n("Frosted")
                checked: root.glassStyle === "frosted"
                onClicked: root.setGlass("frosted")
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
            text: i18n("Log Out…")
            command: root.logoutPrompt + "promptLogout"
        }
    }
}
