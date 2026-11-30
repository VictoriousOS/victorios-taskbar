/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Windows 10's Task View button: KWin's Overview (every window, and the virtual desktops).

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
    toolTipMainText: i18nc("@info:tooltip", "Task View")

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    fullRepresentation: MouseArea {
        id: button
        Layout.minimumWidth: root.vertical ? -1 : Math.round(height * 1.2)
        Layout.minimumHeight: root.vertical ? Math.round(width * 0.85) : -1
        Layout.preferredWidth: Layout.minimumWidth
        Layout.preferredHeight: Layout.minimumHeight
        hoverEnabled: true
        onClicked: exec.connectSource("dbus-send --session --type=method_call --dest=org.kde.kglobalaccel "
            + "/component/kwin org.kde.kglobalaccel.Component.invokeShortcut string:Overview")

        Rectangle {
            anchors.fill: parent
            readonly property color ink: Kirigami.Theme.textColor
            color: Qt.rgba(ink.r, ink.g, ink.b, button.pressed ? 0.06 : button.containsMouse ? 0.12 : 0)
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        }

        // Windows' Task View glyph: a window with two more peeking out behind it
        Item {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.small + 2
            height: width * 0.8
            readonly property color ink: Kirigami.Theme.textColor
            Rectangle { x: 3; y: 0; width: parent.width - 6; height: parent.height; color: "transparent"; border.color: parent.ink; border.width: 1.5; radius: 1 }
            Rectangle { x: 0; y: 3; width: 2; height: parent.height - 6; color: parent.ink; radius: 1 }
            Rectangle { x: parent.width - 2; y: 3; width: 2; height: parent.height - 6; color: parent.ink; radius: 1 }
        }
    }
}
