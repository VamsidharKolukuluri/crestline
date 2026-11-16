/*
    Crestline's notification banner, laid out like macOS's: the icon large at the leading edge, the
    bold title and the text beside it; the age and close button at the end of the title row. Replaces
    plasma-workspace's applets/notifications/delegates/DelegatePopup.qml at build time
    (files/scripts/build-notifications.sh), which keeps everything else: body text and links,
    actions, replies and dragging a finished download's file.

    SPDX-FileCopyrightText: 2018-2019 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2024 Marco Martin <mart@kde.org>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons as KQuickControlsAddons

import org.kde.notificationmanager as NotificationManager

import "../components" as Components


BaseDelegate {
    id: delegateRoot

    Layout.preferredWidth: (footerLoader.item as Item)?.implicitWidth ?? -1

    body: bodyLabel
    icon: icon
    footer: footerLoader.item as Item
    columns: 2
    columnSpacing: 12

    Accessible.role: Accessible.Notification

    // With buttons in it, the popup pulls the delegate up by its top padding (KDE's header touches
    // the top edge) but sizes itself as if it hadn't. Drawing the delegate that much lower restores
    // even padding all round. (Layout margins can't do it: negative ones don't shrink a layout.)
    transform: Translate {
        y: delegateRoot.modelInterface.closable || delegateRoot.modelInterface.dismissable || delegateRoot.modelInterface.configurable
            ? delegateRoot.modelInterface.popupTopPadding : 0
    }

    // The notification's own icon, else its app's: 32px, 14 from the banner's edge (the popup pads
    // 12) and centred on the text, as in the kit's notification.
    Components.Icon {
        id: icon
        Layout.row: 0
        Layout.column: 0
        Layout.rowSpan: 3
        Layout.alignment: Qt.AlignVCenter
        Layout.leftMargin: 2
        Layout.preferredWidth: 32
        Layout.preferredHeight: 32
        implicitWidth: 32
        implicitHeight: 32
        modelInterface: delegateRoot.modelInterface
        source: delegateRoot.modelInterface.icon || delegateRoot.modelInterface.applicationIconSource
    }

    // Title (the app's name when there's none), then the age and close button.
    RowLayout {
        Layout.row: 0
        Layout.column: 1
        Layout.fillWidth: true
        spacing: 6

        Components.Summary {
            id: summary
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            modelInterface: delegateRoot.modelInterface
            maximumLineCount: 2

            KQuickControlsAddons.MouseEventListener {
                anchors.fill: parent
                visible: delegateRoot.modelInterface.hasDefaultAction && !delegateRoot.hasBodyText
                onClicked: delegateRoot.modelInterface.defaultActionInvoked();
            }
        }

        Kirigami.Heading {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            visible: !summary.visible
            level: 4
            type: Kirigami.Heading.Type.Primary
            textFormat: Text.PlainText
            elide: Text.ElideRight
            text: delegateRoot.modelInterface.applicationName
        }

        // The buttons are taller than a line of text; they overhang so the row is only as tall as
        // the title.
        Components.HeadingButtons {
            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: -6
            Layout.bottomMargin: -6
            modelInterface: delegateRoot.modelInterface
        }
    }

    KQuickControlsAddons.MouseEventListener {
        Layout.row: 1
        Layout.column: 1
        Layout.topMargin: 2
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.maximumHeight: Kirigami.Units.gridUnit * delegateRoot.modelInterface.maximumLineCount
        // The body doesn't need to influence the implicit width in any way, this avoids a binding loop
        implicitWidth: -1
        implicitHeight: scroll.implicitHeight
        visible: delegateRoot.hasBodyText
        onClicked: {
            if (delegateRoot.modelInterface.hasDefaultAction && !delegateRoot.hoveredLink) {
                delegateRoot.modelInterface.defaultActionInvoked();
            }
        }
        PlasmaComponents3.ScrollView {
            id: scroll
            anchors.fill: parent
            contentWidth: bodyLabel.width

            // This avoids a binding loop
            PlasmaComponents3.ScrollBar.vertical.visible: delegateRoot.modelInterface.maximumLineCount > 0 && bodyLabel.implicitHeight > parent.Layout.maximumHeight
            PlasmaComponents3.ScrollBar.horizontal.visible: false

            Components.Body {
                id: bodyLabel
                width: scroll.width - scroll.PlasmaComponents3.ScrollBar.vertical.width
                modelInterface: delegateRoot.modelInterface
                Accessible.ignored: true // ignore HTML body in favor of Accessible.description on delegateRoot
            }
        }
    }

    Components.FooterLoader {
        id: footerLoader
        Layout.row: 2
        Layout.column: 1
        Layout.topMargin: item ? 8 : 0
        // Buttons and reply fields otherwise sit on the banner's bottom edge.
        Layout.bottomMargin: item ? 12 : 0
        Layout.fillWidth: true
        modelInterface: delegateRoot.modelInterface
        iconContainerItem: icon
    }
}
