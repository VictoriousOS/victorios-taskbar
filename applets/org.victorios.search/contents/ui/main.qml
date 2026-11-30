/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Windows 10's taskbar search box: "Type here to search". Clicking it opens the Start menu,
// whose search takes the typing (winnux-startmenu), or KRunner when that isn't installed.
// On a vertical panel it shrinks to a search icon, like Windows.

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // just the icon on a vertical panel, or when the taskbar menu says "Show search icon"
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        || Plasmoid.configuration.mode === "icon"

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }
    function search(): void {
        exec.connectSource("sh -c 'command -v winnux-startmenu >/dev/null && exec winnux-startmenu --toggle --input button || exec krunner'");
    }

    fullRepresentation: MouseArea {
        id: box
        Layout.minimumWidth: root.vertical ? (Plasmoid.formFactor === PlasmaCore.Types.Vertical ? -1 : height) : Kirigami.Units.gridUnit * 16
        Layout.preferredWidth: Layout.minimumWidth
        Layout.minimumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : -1
        hoverEnabled: true
        onClicked: root.search()

        readonly property color ink: Kirigami.Theme.textColor

        Rectangle {
            anchors.fill: parent
            anchors.margins: root.vertical ? 0 : 1
            color: root.vertical
                ? Qt.rgba(box.ink.r, box.ink.g, box.ink.b, box.containsMouse ? 0.12 : 0)
                : Qt.rgba(box.ink.r, box.ink.g, box.ink.b, box.containsMouse ? 0.22 : 0.14)
            border.width: root.vertical ? 0 : 1
            border.color: Qt.rgba(box.ink.r, box.ink.g, box.ink.b, box.containsMouse ? 0.45 : 0.25)
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.vertical ? 0 : Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                Layout.alignment: root.vertical ? Qt.AlignCenter : Qt.AlignVCenter
                Layout.fillWidth: root.vertical
                implicitWidth: Kirigami.Units.iconSizes.small
                implicitHeight: implicitWidth
                source: "search"
                isMask: true
                color: box.ink
            }
            PlasmaComponents3.Label {
                visible: !root.vertical
                Layout.fillWidth: true
                text: i18nc("@info:placeholder taskbar search box", "Type here to search")
                opacity: 0.8
                elide: Text.ElideRight
            }
        }
    }
}
