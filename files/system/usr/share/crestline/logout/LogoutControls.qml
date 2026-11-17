/*
    Crestline's Shut Down / Restart / Log Out prompt, laid out like a macOS alert: a small card in the
    middle of the screen with the logo, a bold question, what happens if you do nothing, and pill
    buttons with the default one in blue. Replaces Plasma's
    shells/org.kde.plasma.desktop/contents/logout/LogoutControls.qml at build time
    (files/scripts/install-session-screens.sh); Logout.qml beside it still runs the countdown and actions.

    SPDX-FileCopyrightText: 2014 Aleix Pol Gonzalez <aleixpol@blue-systems.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

import org.kde.plasma.private.sessions

import "timer.js" as AutoTriggerTimer

Item {
    id: controls
    anchors.fill: parent
    // The card follows the light or dark theme (Logout.qml asks for KDE's dark "complementary" colours).
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Window

    readonly property Item hostRoot: parent
    readonly property bool showAllOptions: sdtype === ShutdownType.ShutdownTypeDefault
    readonly property bool isReboot: sdtype === ShutdownType.ShutdownTypeReboot
    readonly property bool isLogout: sdtype === ShutdownType.ShutdownTypeNone
    readonly property bool darkMode: Kirigami.Theme.textColor.hslLightness > 0.5

    opacity: 0
    onHostRootChanged: fadeIn.restart()

    NumberAnimation {
        id: fadeIn
        target: controls
        property: "opacity"
        from: 0
        to: 1
        duration: Kirigami.Units.longDuration
        easing.type: Easing.OutCubic
    }

    // For the "other users are logged in" note
    SessionsModel {
        id: otherSessionsModel
        includeUnusedSessions: false
        includeOwnSession: false
    }

    function primaryAction() {
        if (controls.showAllOptions || controls.isLogout) {
            controls.isLogout ? controls.hostRoot.logoutRequested() : controls.hostRoot.haltRequested();
        } else if (controls.isReboot) {
            softwareUpdatePending ? controls.hostRoot.rebootUpdateRequested() : controls.hostRoot.rebootRequested();
        } else {
            softwareUpdatePending ? controls.hostRoot.haltUpdateRequested() : controls.hostRoot.haltRequested();
        }
    }

    // A capsule button; the default one is filled blue, the rest are quiet (the kit's alert buttons:
    // 28px capsules, Medium text, 7% fill).
    component AlertButton: Rectangle {
        id: button
        property string text
        property bool primary: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 28
        radius: height / 2
        color: primary ? Kirigami.Theme.highlightColor
                       : Qt.alpha(Kirigami.Theme.textColor, mouse.containsMouse ? 0.12 : 0.07)
        opacity: mouse.pressed ? 0.8 : 1
        activeFocusOnTab: true

        // A focus ring like macOS's around the keyboard-focused button.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: height / 2
            color: "transparent"
            border.width: 3
            border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.5)
            visible: button.activeFocus && !button.primary
        }

        PlasmaComponents.Label {
            anchors.centerIn: parent
            text: button.text
            font.weight: Font.Medium
            color: button.primary ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
        Keys.onPressed: (event) => {
            AutoTriggerTimer.cancelAutoTrigger();
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                button.clicked();
                event.accepted = true;
            }
        }
    }

    // The kit's stacked alert: 260 wide, 26px corners, 16px padding, text inset a further 6.
    Kirigami.ShadowedRectangle {
        id: card
        anchors.centerIn: parent
        width: 260
        height: column.implicitHeight + 2 * 16
        radius: 26
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.96)
        border.width: 1
        border.color: Qt.alpha(darkMode ? "white" : "black", darkMode ? 0.16 : 0.08)
        shadow.size: 40
        shadow.yOffset: 12
        shadow.color: Qt.rgba(0, 0, 0, 0.35)

        // Clicks on the card don't fall through to the backdrop, which cancels.
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: 16
            spacing: 0

            Image {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                source: "file:///usr/share/pixmaps/crestline-logo.svg"
                sourceSize.width: 128
                sourceSize.height: 128
            }

            PlasmaComponents.Label {
                Layout.topMargin: 14
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.weight: Font.DemiBold
                textFormat: Text.PlainText
                text: {
                    if (controls.showAllOptions) {
                        return i18nd("plasma_shell_org.kde.plasma.desktop", "What would you like to do?");
                    }
                    if (controls.isLogout) {
                        return i18nd("plasma_shell_org.kde.plasma.desktop", "Are you sure you want to log out?");
                    }
                    if (controls.isReboot) {
                        return softwareUpdatePending
                            ? i18nd("plasma_shell_org.kde.plasma.desktop", "Are you sure you want to install updates and restart your computer now?")
                            : i18nd("plasma_shell_org.kde.plasma.desktop", "Are you sure you want to restart your computer now?");
                    }
                    return softwareUpdatePending
                        ? i18nd("plasma_shell_org.kde.plasma.desktop", "Are you sure you want to install updates and shut down your computer now?")
                        : i18nd("plasma_shell_org.kde.plasma.desktop", "Are you sure you want to shut down your computer now?");
                }
            }

            // What happens if you do nothing; disappears once a key stops the countdown.
            PlasmaComponents.Label {
                Layout.topMargin: 6
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                opacity: 0.75
                textFormat: Text.PlainText
                visible: controls.hostRoot.countingDown
                text: {
                    const seconds = controls.hostRoot.remainingTime;
                    if (controls.isLogout) {
                        return i18ndp("plasma_shell_org.kde.plasma.desktop", "If you do nothing, you will be logged out automatically in 1 second.", "If you do nothing, you will be logged out automatically in %1 seconds.", seconds);
                    }
                    if (controls.isReboot) {
                        return i18ndp("plasma_shell_org.kde.plasma.desktop", "If you do nothing, the computer will restart automatically in 1 second.", "If you do nothing, the computer will restart automatically in %1 seconds.", seconds);
                    }
                    return i18ndp("plasma_shell_org.kde.plasma.desktop", "If you do nothing, the computer will shut down automatically in 1 second.", "If you do nothing, the computer will shut down automatically in %1 seconds.", seconds);
                }
            }

            // Notes KDE shows in particular cases.
            Repeater {
                model: [
                    {
                        shown: otherSessionsModel.count > 0 && (!controls.isLogout || controls.showAllOptions),
                        text: i18ndp("plasma_shell_org.kde.plasma.desktop",
                                     "One other user is currently logged in. If the computer is shut down or restarted, that user may lose work.",
                                     "%1 other users are currently logged in. If the computer is shut down or restarted, those users may lose work.",
                                     otherSessionsModel.count)
                    },
                    {
                        shown: rebootToFirmwareSetup,
                        text: isUefi ? i18nd("plasma_shell_org.kde.plasma.desktop", "When restarted, the computer will enter UEFI firmware settings.")
                                     : i18nd("plasma_shell_org.kde.plasma.desktop", "When restarted, the computer will enter the firmware setup screen.")
                    },
                    {
                        shown: rebootToBootLoaderMenu,
                        text: i18nd("plasma_shell_org.kde.plasma.desktop", "When restarted, the computer will enter the boot loader menu.")
                    },
                    {
                        shown: rebootToBootLoaderEntry != "",
                        text: i18ndc("plasma_shell_org.kde.plasma.desktop", "%1 is a boot loader entry", "When restarted, the computer will switch to %1.", rebootToBootLoaderEntry)
                    }
                ]
                delegate: PlasmaComponents.Label {
                    required property var modelData
                    Layout.topMargin: 6
                    Layout.leftMargin: 6
                    Layout.rightMargin: 6
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font: Kirigami.Theme.smallFont
                    opacity: 0.75
                    textFormat: Text.PlainText
                    visible: modelData.shown
                    text: modelData.text
                }
            }

            // Buttons stacked full width, as in the kit's stacked alert: the preferred one first,
            // the others below it, Cancel last, 6px apart.
            ColumnLayout {
                Layout.topMargin: 14
                Layout.fillWidth: true
                spacing: 6

                AlertButton {
                    id: primaryButton
                    primary: true
                    focus: true
                    visible: !controls.showAllOptions || maysd
                    text: {
                        if (controls.showAllOptions) {
                            return i18nd("plasma_shell_org.kde.plasma.desktop", "Shut Down");
                        }
                        if (controls.isLogout) {
                            return i18nd("plasma_shell_org.kde.plasma.desktop", "Log Out");
                        }
                        if (controls.isReboot) {
                            return softwareUpdatePending ? i18nd("plasma_shell_org.kde.plasma.desktop", "Install Updates and Restart")
                                                         : i18nd("plasma_shell_org.kde.plasma.desktop", "Restart");
                        }
                        return softwareUpdatePending ? i18nd("plasma_shell_org.kde.plasma.desktop", "Install Updates and Shut Down")
                                                     : i18nd("plasma_shell_org.kde.plasma.desktop", "Shut Down");
                    }
                    onClicked: controls.primaryAction()
                }
                AlertButton {
                    text: i18nd("plasma_shell_org.kde.plasma.desktop", "Restart")
                    visible: controls.showAllOptions && maysd
                    onClicked: controls.hostRoot.rebootRequested()
                }
                AlertButton {
                    text: i18nd("plasma_shell_org.kde.plasma.desktop", "Sleep")
                    visible: controls.showAllOptions && spdMethods.SuspendState
                    onClicked: controls.hostRoot.sleepRequested()
                }
                AlertButton {
                    text: i18nd("plasma_shell_org.kde.plasma.desktop", "Log Out")
                    visible: controls.showAllOptions && canLogout
                    onClicked: controls.hostRoot.logoutRequested()
                }
                // With updates waiting, the plain action stays available beside "Install Updates and …".
                AlertButton {
                    text: controls.isReboot ? i18nd("plasma_shell_org.kde.plasma.desktop", "Restart Without Updates")
                                            : i18nd("plasma_shell_org.kde.plasma.desktop", "Shut Down Without Updates")
                    visible: softwareUpdatePending && !controls.showAllOptions && !controls.isLogout
                    onClicked: controls.isReboot ? controls.hostRoot.rebootRequested() : controls.hostRoot.haltRequested()
                }
                AlertButton {
                    id: cancelButton
                    text: i18nd("plasma_shell_org.kde.plasma.desktop", "Cancel")
                    onClicked: controls.hostRoot.cancelRequested()
                }
            }
        }
    }
}
