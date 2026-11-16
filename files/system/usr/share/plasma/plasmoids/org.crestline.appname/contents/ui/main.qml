import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

// The focused app's name in bold, shown before its menus in the menu bar (like "Finder" on macOS).
// Empty when no app window is focused.
PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation

    TaskManager.TasksModel {
        id: tasks
        filterByVirtualDesktop: false
        filterByScreen: false
        filterByActivity: false
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    readonly property string appName: tasks.activeTask.valid
        ? (tasks.data(tasks.activeTask, TaskManager.AbstractTasksModel.AppName) || "")
        : ""

    fullRepresentation: Item {
        // The kit's menu bar: 19px from the logo to the name, 18px from the name to the first
        // menu title (measured at 1:1 on screen; the logo's button adds 6 before the margin).
        Layout.minimumWidth: root.appName.length > 0 ? label.implicitWidth + 16 : 0
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true

        PlasmaComponents.Label {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 10
            text: root.appName
            font.weight: Font.Bold
        }
    }
}
