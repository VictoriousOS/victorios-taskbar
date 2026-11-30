/*
    SPDX-FileCopyrightText: 2013 Sebastian Kügler <sebas@kde.org>
    SPDX-FileCopyrightText: 2015 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2026 VictoriOS contributors

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

// VictoriOS: Windows' "^" (Show hidden icons), first in the notification area, with Windows'
// hover tile. An icon dragged onto it is hidden; holding a dragged icon over it opens the
// hidden icons, so it can be dropped among them.

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmaCore.ToolTipArea {
    id: tooltip

    readonly property int arrowAnimationDuration: Kirigami.Units.shortDuration
    property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    property int iconSize: Kirigami.Units.iconSizes.small
    // a narrow cell, as in Windows
    implicitWidth: vertical ? iconSize : iconSize + Kirigami.Units.smallSpacing * 2
    implicitHeight: vertical ? iconSize + Kirigami.Units.smallSpacing * 2 : iconSize
    activeFocusOnTab: true

    Accessible.name: subText
    Accessible.description: i18n("Show all the items in the system tray in a popup")
    Accessible.role: Accessible.Button
    Accessible.onPressAction: systemTrayState.expanded = !systemTrayState.expanded

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Enter:
        case Qt.Key_Return:
        case Qt.Key_Select:
            systemTrayState.expanded = !systemTrayState.expanded;
        }
    }

    subText: systemTrayState.expanded ? i18n("Close popup") : i18n("Show hidden icons")
    // no tooltip over the hidden icons once they are open
    active: !systemTrayState.expanded

    property bool wasExpanded

    TapHandler {
        onPressedChanged: {
            if (pressed) {
                tooltip.wasExpanded = systemTrayState.expanded;
            }
        }
        onTapped: (eventPoint, button) => {
            systemTrayState.expanded = !tooltip.wasExpanded;
            expandedRepresentation.hiddenLayout.currentIndex = -1;
        }
    }

    HoverHandler {
        id: hover
    }

    // Windows' hover tile; it stays while the hidden icons are open
    readonly property bool hiddenIconsOpen: systemTrayState.expanded && !systemTrayState.activeApplet
    Rectangle {
        anchors.fill: parent
        readonly property color ink: Kirigami.Theme.textColor
        color: Qt.rgba(ink.r, ink.g, ink.b, tooltip.hiddenIconsOpen || dropArea.containsDrag ? 0.08 : hover.hovered ? 0.12 : 0)
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    // an icon dragged here: hide it; held here: open the hidden icons
    DropArea {
        id: dropArea
        anchors.fill: parent
        keys: [root.dragMimeType]
        onEntered: openTimer.restart()
        onExited: openTimer.stop()
        onDropped: drop => {
            openTimer.stop();
            const itemId = drop.getDataAsString(root.dragMimeType);
            if (itemId) {
                root.hideDroppedItem(itemId);
                drop.accept(Qt.MoveAction);
            }
        }
        Timer {
            id: openTimer
            interval: Kirigami.Units.longDuration * 3
            onTriggered: if (!systemTrayState.expanded) systemTrayState.expanded = true
        }
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: tooltip.iconSize
        height: width

        rotation: systemTrayState.expanded ? 180 : 0
        Behavior on rotation {
            RotationAnimation {
                duration: tooltip.arrowAnimationDuration
            }
        }
        opacity: systemTrayState.expanded ? 0 : 1
        Behavior on opacity {
            NumberAnimation {
                duration: tooltip.arrowAnimationDuration
            }
        }

        source: {
            if (Plasmoid.location === PlasmaCore.Types.TopEdge) {
                return "arrow-down";
            } else if (Plasmoid.location === PlasmaCore.Types.LeftEdge) {
                return "arrow-right";
            } else if (Plasmoid.location === PlasmaCore.Types.RightEdge) {
                return "arrow-left";
            } else {
                return "arrow-up";
            }
        }
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: tooltip.iconSize
        height: width

        rotation: systemTrayState.expanded ? 0 : -180
        Behavior on rotation {
            RotationAnimation {
                duration: tooltip.arrowAnimationDuration
            }
        }
        opacity: systemTrayState.expanded ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: tooltip.arrowAnimationDuration
            }
        }

        source: {
            if (Plasmoid.location === PlasmaCore.Types.TopEdge) {
                return "arrow-up";
            } else if (Plasmoid.location === PlasmaCore.Types.LeftEdge) {
                return "arrow-left";
            } else if (Plasmoid.location === PlasmaCore.Types.RightEdge) {
                return "arrow-right";
            } else {
                return "arrow-down";
            }
        }
    }
}
