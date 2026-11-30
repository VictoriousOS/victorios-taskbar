/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// VictoriOS: the Action Center button's glyph, drawn here: a speech bubble, empty when there
// are no notifications, with lines of text in it when there are, filled with a count badge
// when some are new, and a crescent moon while Focus assist (Do not disturb) is on.

import QtQuick
import QtQuick.Shapes

import org.kde.kirigami as Kirigami

Item {
    id: glyph

    property color ink: Kirigami.Theme.textColor
    property bool hasNotifications: false
    property int unreadCount: 0
    property bool focusAssist: false

    implicitWidth: Kirigami.Units.iconSizes.small + 4
    implicitHeight: implicitWidth

    readonly property real u: width / 20
    readonly property bool filled: unreadCount > 0 && !focusAssist

    Shape {
        anchors.fill: parent
        antialiasing: true
        ShapePath {
            strokeColor: glyph.ink
            strokeWidth: Math.max(1, glyph.u * 1.3)
            fillColor: glyph.filled ? glyph.ink : "transparent"
            joinStyle: ShapePath.MiterJoin
            startX: glyph.u * 2; startY: glyph.u * 2.5
            PathLine { x: glyph.u * 18; y: glyph.u * 2.5 }
            PathLine { x: glyph.u * 18; y: glyph.u * 14 }
            PathLine { x: glyph.u * 15; y: glyph.u * 14 }
            PathLine { x: glyph.u * 15; y: glyph.u * 18 }
            PathLine { x: glyph.u * 11; y: glyph.u * 14 }
            PathLine { x: glyph.u * 2; y: glyph.u * 14 }
            PathLine { x: glyph.u * 2; y: glyph.u * 2.5 }
        }
    }

    // lines of text: there are notifications (all read)
    Column {
        x: glyph.u * 5
        y: glyph.u * 5.5
        spacing: glyph.u * 2
        visible: glyph.hasNotifications && !glyph.filled
        Repeater {
            model: [10, 10, 6]
            Rectangle {
                required property int modelData
                width: glyph.u * modelData
                height: Math.max(1, Math.round(glyph.u * 1.2))
                color: glyph.ink
            }
        }
    }

    // the count of new notifications
    Rectangle {
        visible: glyph.filled
        width: Math.max(glyph.u * 13, countLabel.implicitWidth + glyph.u * 4)
        height: glyph.u * 13
        radius: height / 2
        x: glyph.width - width + glyph.u * 5
        y: glyph.height - height + glyph.u * 4
        color: Kirigami.Theme.highlightColor
        border.width: Math.max(1, glyph.u)
        border.color: Kirigami.Theme.backgroundColor
        Text {
            id: countLabel
            anchors.centerIn: parent
            text: glyph.unreadCount > 9 ? "9+" : glyph.unreadCount
            color: Kirigami.Theme.highlightedTextColor
            font.pixelSize: Math.round(glyph.u * 9.5)
            font.bold: true
        }
    }

    // Focus assist: a crescent moon at the corner
    Shape {
        visible: glyph.focusAssist
        width: glyph.u * 10
        height: glyph.u * 10
        scale: 1.3
        transformOrigin: Item.TopLeft
        x: glyph.width - width + glyph.u * 2
        y: glyph.height - height + glyph.u * 1
        antialiasing: true
        ShapePath {
            // a circle less an offset circle (points where the two meet, worked out beforehand)
            strokeColor: Kirigami.Theme.backgroundColor
            strokeWidth: Math.max(1, glyph.u * 0.8)
            fillColor: glyph.ink
            startX: glyph.u * 5.23; startY: glyph.u * 0.51
            PathArc {
                x: glyph.u * 8.88; y: glyph.u * 7.29
                radiusX: glyph.u * 4.5; radiusY: glyph.u * 4.5
                useLargeArc: true
                direction: PathArc.Counterclockwise
            }
            PathArc {
                x: glyph.u * 5.23; y: glyph.u * 0.51
                radiusX: glyph.u * 3.9; radiusY: glyph.u * 3.9
                direction: PathArc.Clockwise
            }
        }
    }
}
