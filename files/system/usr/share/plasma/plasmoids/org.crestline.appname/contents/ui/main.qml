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
        Layout.minimumWidth: root.appName.length > 0 ? label.implicitWidth + Kirigami.Units.largeSpacing : 0
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true

        PlasmaComponents.Label {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: Kirigami.Units.smallSpacing
            text: root.appName
            font.weight: Font.Bold
        }
    }
}
