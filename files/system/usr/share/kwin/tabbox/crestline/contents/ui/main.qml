/*
 Crestline's app switcher (Cmd+Tab), like macOS's: large app icons in one row on glass, a soft
 rounded highlight and the selected window's title underneath. Based on KWin's Large Icons layout.

 SPDX-FileCopyrightText: 2011 Martin Gräßlin <mgraesslin@kde.org>
 SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kwin as KWin

KWin.TabBoxSwitcher {
    id: tabBox

    currentIndex: (instantiator.object as SwitcherDialog)?.currentIndex ?? currentIndex

    Instantiator {
        id: instantiator
        active: tabBox.visible
        delegate: SwitcherDialog { }
    }

    // The title without a trailing " — <app name>", as the title bars show it.
    function shownCaption(caption) {
        const separator = " — ";
        const index = caption.lastIndexOf(separator);
        if (index > 0 && caption.length - index - separator.length <= 40) {
            return caption.substring(0, index);
        }
        return caption;
    }

    component SwitcherDialog: PlasmaCore.Dialog {
        property alias currentIndex: icons.currentIndex
        location: PlasmaCore.Types.Floating
        visible: tabBox.visible
        flags: Qt.ToolTip | Qt.X11BypassWindowManagerHint
        x: tabBox.screenGeometry.x + tabBox.screenGeometry.width * 0.5 - dialogMainItem.width * 0.5
        y: tabBox.screenGeometry.y + tabBox.screenGeometry.height * 0.5 - dialogMainItem.height * 0.5

        mainItem: ColumnLayout {
            id: dialogMainItem
            spacing: 6

            readonly property int maxWidth: tabBox.screenGeometry.width * 0.9
            width: Math.min(Math.max(icons.contentWidth, 3 * icons.cellWidth) + 12, maxWidth)

            ListView {
                id: icons

                readonly property int iconSize: 96
                readonly property int padding: 12 // around each icon, inside the highlight

                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                Layout.preferredWidth: Math.min(contentWidth, dialogMainItem.maxWidth - 12)
                Layout.preferredHeight: iconSize + 2 * padding
                readonly property int cellWidth: iconSize + 2 * padding

                orientation: ListView.Horizontal
                currentIndex: tabBox.currentIndex
                focus: true
                keyNavigationWraps: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                highlightFollowsCurrentItem: true

                model: tabBox.model
                delegate: Item {
                    required property int index
                    required property var model
                    readonly property string caption: tabBox.shownCaption(model.caption)

                    width: icons.cellWidth
                    height: icons.cellWidth
                    Accessible.name: caption

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: icons.iconSize
                        height: icons.iconSize
                        source: model.icon
                    }

                    TapHandler {
                        onSingleTapped: {
                            if (index === icons.currentIndex) {
                                icons.model.activate(index);
                                return;
                            }
                            icons.currentIndex = index;
                        }
                        onDoubleTapped: icons.model.activate(index)
                    }
                }

                highlight: Rectangle {
                    radius: 20
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
                }

                Kirigami.PlaceholderMessage {
                    anchors.centerIn: parent
                    width: parent.width - Kirigami.Units.largeSpacing * 2
                    icon.source: "edit-none"
                    text: i18ndc("kwin", "@info:placeholder no entries in the task switcher", "No open windows")
                    visible: icons.count === 0
                }
            }

            PlasmaComponents3.Label {
                text: icons.currentItem ? icons.currentItem.caption : ""
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                font.pixelSize: 15
                font.weight: Font.DemiBold
                Layout.fillWidth: true
                Layout.bottomMargin: 6
            }

            Connections {
                target: tabBox
                function onCurrentIndexChanged() {
                    icons.currentIndex = tabBox.currentIndex;
                }
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Left) {
                    icons.decrementCurrentIndex();
                } else if (event.key === Qt.Key_Right) {
                    icons.incrementCurrentIndex();
                }
            }
        }

        onSceneGraphError: () => {
            // Intentionally empty, otherwise QtQuick may post a qFatal() message on a graphics reset.
        }
    }
}
