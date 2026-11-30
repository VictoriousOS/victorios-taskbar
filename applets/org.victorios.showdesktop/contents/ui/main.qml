/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Windows 10's "Show desktop" strip: a sliver at the very end of the taskbar, set apart by a
// thin line. Click: show the desktop (click again: the windows come back).

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: i18nc("@info:tooltip", "Show desktop")

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    fullRepresentation: MouseArea {
        id: strip
        Layout.minimumWidth: root.vertical ? -1 : Math.round(Kirigami.Units.gridUnit * 0.45)
        Layout.maximumWidth: Layout.minimumWidth
        Layout.minimumHeight: root.vertical ? Math.round(Kirigami.Units.gridUnit * 0.45) : -1
        Layout.maximumHeight: Layout.minimumHeight
        hoverEnabled: true
        onClicked: exec.connectSource("dbus-send --session --type=method_call --dest=org.kde.kglobalaccel "
            + "/component/kwin org.kde.kglobalaccel.Component.invokeShortcut string:'Show Desktop'")

        readonly property color ink: Kirigami.Theme.textColor

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(strip.ink.r, strip.ink.g, strip.ink.b, strip.pressed ? 0.08 : strip.containsMouse ? 0.16 : 0)
        }
        // the line that sets the strip apart
        Rectangle {
            width: root.vertical ? parent.width : 1
            height: root.vertical ? 1 : parent.height
            color: Qt.rgba(strip.ink.r, strip.ink.g, strip.ink.b, 0.35)
        }
    }
}
