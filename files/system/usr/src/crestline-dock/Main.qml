import QtCore
import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import org.kde.taskmanager as TaskManager
import Crestline.Dock

Window {
    id: root

    // Shown from main.cpp once the layer-shell settings are applied.
    visible: false
    color: "transparent"
    title: "Crestline Dock"

    // The macOS 27 kit's dock (58 tall at 36px icons: 9 between icons, 8 at the sides, 11 above and
    // below, 15px corners, 4 from the screen's edge) scaled to 52px icons. See docs/KIT-AUDIT.md.
    readonly property int iconSize: 52
    readonly property int spacing: 13
    readonly property int padding: 12 // at the sides
    readonly property int verticalPadding: 16
    readonly property int bottomGap: 4
    readonly property int radius: 22 // keep equal to DockCornerRadius in kwinrc
    readonly property real maxZoom: 1.75
    readonly property int tooltipRoom: 40
    readonly property int exclusiveZone: iconSize + verticalPadding * 2 + bottomGap
    readonly property bool dark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark
    // Glossy: clear glass with a bright edge, so KWin's refraction shows through. Frosted: milky slab.
    readonly property bool glossy: DockHelper.glassStyle !== "frosted"

    readonly property int separatorWidth: 1
    // Width of the icon row (Launchpad, apps, separator, Trash) when nothing is magnified.
    readonly property real restRowWidth: (repeater.count + 2) * (iconSize + spacing) + separatorWidth

    // 0 when the pointer is away, 1 while it is over the dock; animated so zoom eases in and out.
    property real hoverAmount: pointer.hovered ? 1 : 0
    Behavior on hoverAmount {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    width: Math.ceil(restRowWidth + iconSize * 3 + padding * 2)
    height: Math.ceil(iconSize * maxZoom) + verticalPadding + bottomGap + tooltipRoom

    // Magnification for an icon whose resting centre is `centre` (in window coordinates).
    function zoomAt(centre) {
        const distance = pointer.point.position.x - centre;
        const reach = iconSize * 1.25;
        return 1 + (maxZoom - 1) * hoverAmount * Math.exp(-(distance * distance) / (2 * reach * reach));
    }

    // Resting centre of the icon in `slot`: Launchpad, then apps, then Trash after the separator.
    function slotCentre(slot, afterSeparator) {
        const left = (width - restRowWidth) / 2;
        return left + slot * (iconSize + spacing) + (afterSeparator ? separatorWidth + spacing : 0) + iconSize / 2;
    }

    // Click on an app: launch it, bring it forward, or minimise it if it is already in front.
    function activateTask(index, task, button, item) {
        const idx = tasksModel.makeModelIndex(index);
        if (button === Qt.RightButton) {
            openTaskMenu(index, task, item);
        } else if (button === Qt.MiddleButton) {
            tasksModel.requestNewInstance(idx);
        } else if (task.IsGroupParent) {
            tasksModel.requestActivate(tasksModel.makeModelIndex(index, 0));
        } else if (task.IsActive && !task.IsLauncher) {
            tasksModel.requestToggleMinimized(idx);
        } else {
            tasksModel.requestActivate(idx);
        }
    }

    // Drop a dragged app `offset` pixels from where it started; the new order is saved with the pins.
    function moveTask(index, offset) {
        const target = Math.max(0, Math.min(repeater.count - 1, index + Math.round(offset / (iconSize + spacing))));
        if (target !== index) {
            tasksModel.move(index, target);
            tasksModel.syncLaunchers();
        }
    }

    // After pinning, put the launcher `url` into the saved list at the slot matching row `wanted`:
    // after however many pinned apps are shown before that row. (The row itself stays put until
    // the dock restarts; the saved order is what the restart uses.)
    function restorePinPosition(url, wanted) {
        let before = 0;
        for (let i = 0; i < wanted && i < tasksModel.count; i++) {
            if (tasksModel.data(tasksModel.index(i, 0), TaskManager.AbstractTasksModel.HasLauncher) === true) {
                before++;
            }
        }
        const list = tasksModel.launcherList.filter(u => u !== url);
        list.splice(Math.min(before, list.length), 0, url);
        tasksModel.launcherList = list;
    }

    function openTaskMenu(index, task, item) {
        taskMenu.taskIndex = index;
        taskMenu.pinned = task.HasLauncher === true;
        taskMenu.running = !task.IsLauncher;
        taskMenu.launcherUrl = task.LauncherUrlWithoutIcon ? task.LauncherUrlWithoutIcon.toString() : "";
        // Above the icon, positioned the way Plasma positions its own panel menus.
        taskMenu.visualParent = item;
        taskMenu.openRelative();
    }

    function updateRegions() {
        const glass = Qt.rect(background.x, background.y, background.width, background.height);
        DockHelper.setBlurRegion(root, glass);
        DockHelper.setInputRegion(root, pointer.hovered ? Qt.rect(0, 0, 0, 0) : glass);
    }

    onVisibleChanged: if (visible) Qt.callLater(updateRegions)

    TaskManager.TasksModel {
        id: tasksModel
        groupMode: TaskManager.TasksModel.GroupApplications
        sortMode: TaskManager.TasksModel.SortManual
        launchInPlace: true
        separateLaunchers: false
        filterByVirtualDesktop: false
        filterByScreen: false
        filterByActivity: false

        // Pinned apps are loaded from and saved to the dock's settings.
        Component.onCompleted: launcherList = settings.launchers
        onLauncherListChanged: settings.launchers = launcherList
    }

    Settings {
        id: settings
        category: "Dock"
        property var launchers: [
            "applications:org.kde.dolphin.desktop",
            "applications:org.mozilla.firefox.desktop",
            "applications:org.kde.konsole.desktop",
            "applications:org.kde.discover.desktop",
            "applications:systemsettings.desktop"
        ]
    }

    // Right-click menu for the Trash.
    PlasmaExtras.Menu {
        id: trashMenu
        placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup

        PlasmaExtras.MenuItem {
            text: qsTr("Open")
            onClicked: Qt.openUrlExternally("trash:/")
        }
        PlasmaExtras.MenuItem {
            text: qsTr("Empty Trash…")
            enabled: DockHelper.trashFull
            onClicked: trashAlert.visible = true
        }
    }

    TrashAlert {
        id: trashAlert
    }

    // Right-click menu for an app. A QMenu, which KWin places correctly next to layer-shell surfaces.
    PlasmaExtras.Menu {
        id: taskMenu
        placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup

        property int taskIndex: -1
        property bool pinned: false
        property bool running: false
        property string launcherUrl: ""

        PlasmaExtras.MenuItem {
            text: qsTr("New Window")
            onClicked: tasksModel.requestNewInstance(tasksModel.makeModelIndex(taskMenu.taskIndex))
        }
        PlasmaExtras.MenuItem {
            separator: true
        }
        PlasmaExtras.MenuItem {
            text: taskMenu.pinned ? qsTr("Remove from Dock") : qsTr("Keep in Dock")
            enabled: taskMenu.launcherUrl.length > 0
            onClicked: {
                if (taskMenu.pinned) {
                    tasksModel.requestRemoveLauncher(taskMenu.launcherUrl);
                } else {
                    // The new pin lands at the end of the pinned apps; put it back where the running
                    // app was (it may have been dragged into place first).
                    const url = taskMenu.launcherUrl;
                    const wanted = taskMenu.taskIndex;
                    tasksModel.requestAddLauncher(url);
                    Qt.callLater(() => root.restorePinPosition(url, wanted));
                }
            }
        }
        PlasmaExtras.MenuItem {
            separator: true
        }
        PlasmaExtras.MenuItem {
            text: qsTr("Quit")
            enabled: taskMenu.running
            onClicked: tasksModel.requestClose(tasksModel.makeModelIndex(taskMenu.taskIndex))
        }
    }

    // Everything visual lives in one Item so the hover handler has an item to attach to.
    Item {
        anchors.fill: parent

        HoverHandler {
            id: pointer
            onHoveredChanged: root.updateRegions()
        }

        // The glass slab. Icons rise out of it when magnified, like on macOS.
        Rectangle {
            id: background
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.bottomGap
            width: row.width + root.padding * 2
            height: root.iconSize + root.verticalPadding * 2
            radius: root.radius
            color: root.glossy
                ? (root.dark ? Qt.rgba(0.08, 0.09, 0.16, 0.16) : Qt.rgba(1, 1, 1, 0.10))
                : (root.dark ? Qt.rgba(0.08, 0.09, 0.16, 0.35) : Qt.rgba(1, 1, 1, 0.28))
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, root.glossy ? (root.dark ? 0.32 : 0.80) : (root.dark ? 0.18 : 0.55))

            onXChanged: root.updateRegions()
            onWidthChanged: root.updateRegions()

            // Soft highlight across the top half, for the glass sheen.
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: root.radius - 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, root.glossy ? (root.dark ? 0.18 : 0.45) : (root.dark ? 0.10 : 0.30)) }
                    GradientStop { position: root.glossy ? 0.42 : 0.5; color: Qt.rgba(1, 1, 1, 0) }
                }
            }
        }

        Row {
            id: row
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            spacing: root.spacing

            DockItem {
                dock: root
                restCentre: root.slotCentre(0, false)
                iconSource: "crestline-launchpad"
                label: qsTr("Launchpad")
                onTapped: button => { if (button === Qt.LeftButton) DockHelper.startDetached("crestline-launchpad"); }
            }

            Repeater {
                id: repeater
                model: tasksModel

                delegate: DockItem {
                    id: taskItem
                    required property int index
                    required property var model

                    dock: root
                    restCentre: root.slotCentre(index + 1, false)
                    iconSource: model.decoration
                    label: model.AppName || model.display // the app's name, as on macOS, not the window title
                    running: !model.IsLauncher
                    starting: model.IsStartup === true
                    draggable: true
                    onTapped: button => root.activateTask(index, model, button, taskItem)
                    onMoved: offset => root.moveTask(index, offset)
                }
            }

            // The kit's separator stands a little taller than the icons (41 on 36).
            Rectangle {
                width: root.separatorWidth
                height: root.iconSize + 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.bottomGap + root.verticalPadding - 4
                color: root.dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.16)
            }

            DockItem {
                id: trashItem
                dock: root
                restCentre: root.slotCentre(repeater.count + 1, true)
                iconSource: DockHelper.trashFull ? "user-trash-full" : "user-trash"
                label: qsTr("Trash")
                onTapped: button => {
                    if (button === Qt.LeftButton) {
                        Qt.openUrlExternally("trash:/");
                    } else if (button === Qt.RightButton) {
                        trashMenu.visualParent = trashItem;
                        trashMenu.openRelative();
                    }
                }
            }
        }
    }
}
