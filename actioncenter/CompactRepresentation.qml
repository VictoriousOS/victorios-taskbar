/*
    SPDX-FileCopyrightText: 2018-2019 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2026 VictoriOS contributors

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

// VictoriOS: Windows 10's Action Center button, at the end of the taskbar: a speech bubble
// (ActionCenterIcon.qml) with the count of new notifications, and a moon in Focus assist.
// Running jobs (file copies...) show as a progress ring around it, as in Plasma.
// In the Windows 7 form (trayIcon) it is a small icon among the notification area's.

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.quickcharts as Charts

import plasma.applet.org.victorios.actioncenter as Notifications

MouseArea {
    id: compactRoot

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool trayIcon: Plasmoid.configuration.trayIcon
    // Windows 10: a button as wide as the taskbar is tall; Windows 7: a tray icon's cell
    readonly property int cell: trayIcon ? Kirigami.Units.iconSizes.smallMedium + Kirigami.Units.smallSpacing * 2
                                         : Math.round((vertical ? width : height) * 1.1)

    Layout.minimumWidth: vertical ? Kirigami.Units.iconSizes.small : cell
    Layout.preferredWidth: Layout.minimumWidth
    Layout.minimumHeight: vertical ? cell : Kirigami.Units.iconSizes.small
    Layout.preferredHeight: Layout.minimumHeight

    acceptedButtons: Qt.LeftButton | Qt.MiddleButton

    property int activeCount: 0
    property int unreadCount: 0
    property int count: 0

    property int jobsCount: 0
    property int jobsPercentage: 0

    property bool inhibited: false

    property bool wasExpanded: false
    onPressed: wasExpanded = root.expanded
    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            Notifications.Globals.toggleDoNotDisturbMode();
        } else {
            root.expanded = !wasExpanded;
        }
    }

    hoverEnabled: true

    readonly property color ink: Kirigami.Theme.textColor
    Rectangle {
        anchors.fill: parent
        visible: !compactRoot.trayIcon
        color: Qt.rgba(compactRoot.ink.r, compactRoot.ink.g, compactRoot.ink.b,
                       compactRoot.pressed || root.expanded ? 0.08 : compactRoot.containsMouse ? 0.12 : 0)
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    ActionCenterIcon {
        id: glyph
        objectName: "actionCenterIcon"
        anchors.centerIn: parent
        width: compactRoot.trayIcon ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.small + 4
        height: width
        ink: compactRoot.ink
        hasNotifications: compactRoot.count > 0
        unreadCount: compactRoot.unreadCount
        focusAssist: compactRoot.inhibited
    }

    // running jobs: a ring filling up around the bubble, as in Plasma
    Charts.PieChart {
        anchors.centerIn: parent
        width: glyph.width + Kirigami.Units.smallSpacing * 3
        height: width
        visible: compactRoot.jobsCount > 0
        range { from: 0; to: 100; automatic: false }
        valueSources: Charts.SingleValueSource { value: compactRoot.jobsPercentage }
        colorSource: Charts.SingleValueSource { value: Kirigami.Theme.highlightColor }
        thickness: 2
    }
}
