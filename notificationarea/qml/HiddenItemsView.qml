/*
    SPDX-FileCopyrightText: 2016 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2020 Konrad Materka <materka@gmail.com>
    SPDX-FileCopyrightText: 2020 Nate Graham <nate@kde.org>
    SPDX-FileCopyrightText: 2026 VictoriOS contributors

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

// VictoriOS: Windows 10's hidden icons: a small grid of icons, no labels (the tooltips name
// them), as square as it can be, up to five across. Icons dragged in here are hidden; icons
// dragged out of here onto the taskbar are shown there.

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras

PlasmaComponents3.ScrollView {
    id: hiddenTasksView

    property alias layout: hiddenTasks

    // the size of the grid, which the popup takes
    readonly property int cellSize: Kirigami.Units.iconSizes.smallMedium + Kirigami.Units.smallSpacing * 4
    readonly property int columns: Math.max(1, Math.min(5, Math.ceil(Math.sqrt(hiddenTasks.count))))
    readonly property int rows: Math.max(1, Math.ceil(hiddenTasks.count / columns))
    implicitWidth: columns * cellSize
    implicitHeight: rows * cellSize

    hoverEnabled: true
    background: null

    GridView {
        id: hiddenTasks
        objectName: "hiddenIcons"

        readonly property int columns: hiddenTasksView.columns

        // Accessible.List as role is not optimal here as it's not clear it's a grid, and there is no grid role
        Accessible.description: i18nc("@info:whatsthis accessible description for popup grid", "Grid with %1 items in %2 columns", hiddenTasks.count, columns)

        cellWidth: hiddenTasksView.cellSize
        cellHeight: hiddenTasksView.cellSize
        interactive: false

        currentIndex: -1
        highlight: PlasmaExtras.Highlight {}
        highlightMoveDuration: 0

        pixelAligned: true

        readonly property int itemCount: model.count

        model: root.hiddenModel
        delegate: ItemLoader {
            width: hiddenTasks.cellWidth
            height: hiddenTasks.cellHeight
            Accessible.role: Accessible.ListItem // needed to get the GridView description or role announced
        }

        keyNavigationEnabled: true
        activeFocusOnTab: true

        KeyNavigation.up: hiddenTasksView.KeyNavigation.up

        onActiveFocusChanged: {
            if (activeFocus && currentIndex === -1) {
                currentIndex = 0
            } else if (!activeFocus && currentIndex >= 0) {
                currentIndex = -1
            }
        }

        // where the hidden icons are on the screen, for tests (see main.qml)
        onCountChanged: geometryTimer.restart()
        Timer {
            id: geometryTimer
            interval: 500
            onTriggered: {
                for (let i = 0; i < hiddenTasks.count; ++i) {
                    const delegate = hiddenTasks.itemAtIndex(i);
                    if (delegate && delegate.item && delegate.visible && hiddenTasks.Window.window && hiddenTasks.Window.window.visible) {
                        const p = delegate.mapToGlobal(0, 0);
                        console.debug(geometryLog, "geometry", "hidden:" + delegate.item.itemId, Math.round(p.x), Math.round(p.y),
                                      Math.round(delegate.width), Math.round(delegate.height));
                    }
                }
            }
        }
        Connections {
            target: hiddenTasks.Window.window
            function onVisibleChanged() {
                geometryTimer.restart();
            }
        }
    }

    // an icon dragged in here: hide it
    DropArea {
        anchors.fill: parent
        keys: [root.dragMimeType]
        onDropped: drop => {
            const itemId = drop.getDataAsString(root.dragMimeType);
            if (itemId) {
                root.hideDroppedItem(itemId);
                drop.accept(Qt.MoveAction);
            }
        }
    }
}
