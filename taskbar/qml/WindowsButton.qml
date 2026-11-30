/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

// A task button drawn the way Windows 10 draws them, under the icon:
// - a 2 px accent line on the screen edge for a running app: inset while it's in the
//   background, the full width for the active window (and on hover)
// - a light tile behind the active app, a fainter one on hover
// - an orange tile while an app asks for attention
// - a sliver of a second button when an app has more than one window
// Pinned apps that aren't running get none of it, only the hover tile.

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: root

    required property Item task

    readonly property bool running: task.model.IsWindow === true
    readonly property bool active: task.model.IsActive === true
    readonly property bool attention: task.model.IsDemandingAttention === true
        || (task.smartLauncherItem !== null && task.smartLauncherItem.urgent === true)
    readonly property bool hovered: task.highlighted
    readonly property bool stacked: (task.model.ChildCount ?? 0) > 1
    readonly property int edge: Plasmoid.location
    readonly property bool vertical: edge === PlasmaCore.Types.LeftEdge || edge === PlasmaCore.Types.RightEdge
    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor

    // the tile
    Rectangle {
        anchors.fill: parent
        color: root.attention ? Qt.rgba(0.85, 0.48, 0.07, root.hovered ? 0.95 : 0.85)
             : Qt.rgba(root.ink.r, root.ink.g, root.ink.b,
                       root.active ? (root.hovered ? 0.22 : 0.15) : (root.hovered ? 0.10 : 0))
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    // a second window: the edge of another button behind this one
    Rectangle {
        visible: root.running && root.stacked
        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.28)
        width: root.vertical ? parent.width - 8 : 1
        height: root.vertical ? 1 : parent.height - 8
        x: root.vertical ? 4 : parent.width - 3
        y: root.vertical ? parent.height - 3 : 4
    }

    // the running line, on the side that touches the screen edge
    Rectangle {
        id: line
        visible: root.running
        color: root.accent
        readonly property real thickness: 2
        readonly property real length: root.vertical ? root.height : root.width
        readonly property real inset: (root.active || root.hovered) ? 0 : length * 0.16

        width: root.vertical ? thickness : length - 2 * inset
        height: root.vertical ? length - 2 * inset : thickness
        x: root.vertical ? (root.edge === PlasmaCore.Types.LeftEdge ? 0 : root.width - thickness) : inset
        y: root.vertical ? inset : (root.edge === PlasmaCore.Types.TopEdge ? 0 : root.height - thickness)

        Behavior on width { enabled: !root.vertical; NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        Behavior on x { enabled: !root.vertical; NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: root.vertical; NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: root.vertical; NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
    }
}
