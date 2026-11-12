import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid

// The magnifier in the menu bar: opens Crestline Search, or closes it if it's open (as Cmd+Space does).
PlasmoidItem {
    id: root

    Plasmoid.icon: "crestline-search-symbolic"
    preferredRepresentation: compactRepresentation
    toolTipMainText: i18n("Search")
    toolTipSubText: i18n("Cmd+Space")

    // There's no popup: a click starts crestline-spotlight, which handles the toggle itself.
    compactRepresentation: MouseArea {
        Layout.minimumWidth: Kirigami.Units.iconSizes.small + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        // In the background, with its output going nowhere: the launcher's pipe closes when the shell
        // exits, and writing to it would kill Search.
        onClicked: launcher.connectSource("crestline-spotlight >/dev/null 2>&1 &")

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.small
            height: width
            source: Plasmoid.icon
            active: parent.containsMouse
        }
    }
    // Plasma draws the compact item only for applets that have a full representation; it's never shown.
    fullRepresentation: Item {}

    P5Support.DataSource {
        id: launcher
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
    }
}
