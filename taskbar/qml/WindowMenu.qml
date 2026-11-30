/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Shift+right-click on a taskbar button, as on Windows:
//   one window:        Restore, Move, Size, Minimize, Maximize, Close
//   several windows:   Cascade windows, Show windows stacked, Show windows side by side,
//                      Restore all windows, Minimize all windows, Close all windows
//   a pinned app that isn't running: the shortcut's menu (Open, Open file location, Unpin)
// plus what Plasma adds for a window (keep above, fullscreen, no frame) under "More".

import QtQuick

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5Support
import plasma.applet.org.victorios.taskbar as TaskManagerApplet

PlasmaExtras.Menu {
    id: menu

    required property /*QModelIndex*/var modelIndex
    required property TaskManagerApplet.Backend backend
    readonly property bool group: get(TaskManager.AbstractTasksModel.IsGroupParent) === true
    readonly property bool launcher: get(TaskManager.AbstractTasksModel.IsLauncher) === true
    readonly property bool window: !launcher && !group

    // (a Menu can't hold plain children, hence a property)
    readonly property P5Support.DataSource exec: P5Support.DataSource {
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    function quote(s: string): string {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    /** Arrange the group's windows with KWin (libexec/arrange). */
    function arrange(mode: string): void {
        const ids = (get(TaskManager.AbstractTasksModel.WinIdList) || []).map(id => quote(String(id)));
        exec.connectSource("/usr/libexec/victorios-taskbar/arrange " + mode + " " + ids.join(" "));
    }

    /** The pinned app's .desktop file, as a local path ("" if it isn't one). */
    function launcherPath(): string {
        const url = backend.tryDecodeApplicationsUrl(get(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon));
        const s = String(url);
        return s.startsWith("file://") ? decodeURIComponent(s.slice(7)) : "";
    }

    placement: {
        if (Plasmoid.location === PlasmaCore.Types.LeftEdge) {
            return PlasmaExtras.Menu.RightPosedTopAlignedPopup;
        } else if (Plasmoid.location === PlasmaCore.Types.TopEdge) {
            return PlasmaExtras.Menu.BottomPosedLeftAlignedPopup;
        } else if (Plasmoid.location === PlasmaCore.Types.RightEdge) {
            return PlasmaExtras.Menu.LeftPosedTopAlignedPopup;
        }
        return PlasmaExtras.Menu.TopPosedLeftAlignedPopup;
    }

    onStatusChanged: {
        if (status === PlasmaExtras.Menu.Closed) {
            menu.destroy();
        }
    }

    function get(role: int): var {
        return tasksModel.data(modelIndex, role);
    }

    /** The windows this menu acts on: the window, or every window of the group. */
    function windows(): var {
        if (!group) {
            return [modelIndex];
        }
        const out = [];
        const count = tasksModel.rowCount(modelIndex);
        for (let i = 0; i < count; ++i) {
            out.push(tasksModel.makeModelIndex(modelIndex.row, i));
        }
        return out;
    }

    function show(): void {
        openRelative();
    }

    // ---- one window
    PlasmaExtras.MenuItem {
        visible: menu.window
        enabled: menu.get(TaskManager.AbstractTasksModel.IsMinimized) === true
            || menu.get(TaskManager.AbstractTasksModel.IsMaximized) === true
        text: i18nc("@action:inmenu window menu", "Restore")
        icon: "window-restore"
        onClicked: {
            if (menu.get(TaskManager.AbstractTasksModel.IsMinimized)) {
                tasksModel.requestToggleMinimized(menu.modelIndex);
            } else if (menu.get(TaskManager.AbstractTasksModel.IsMaximized)) {
                tasksModel.requestToggleMaximized(menu.modelIndex);
            }
        }
    }
    PlasmaExtras.MenuItem {
        visible: menu.window
        enabled: menu.get(TaskManager.AbstractTasksModel.IsMovable) === true
        text: i18nc("@action:inmenu window menu", "Move")
        icon: "transform-move"
        onClicked: tasksModel.requestMove(menu.modelIndex)
    }
    PlasmaExtras.MenuItem {
        visible: menu.window
        enabled: menu.get(TaskManager.AbstractTasksModel.IsResizable) === true
        text: i18nc("@action:inmenu window menu", "Size")
        icon: "transform-scale"
        onClicked: tasksModel.requestResize(menu.modelIndex)
    }
    PlasmaExtras.MenuItem {
        visible: menu.window
        enabled: menu.get(TaskManager.AbstractTasksModel.IsMinimizable) === true
            && menu.get(TaskManager.AbstractTasksModel.IsMinimized) !== true
        text: i18nc("@action:inmenu window menu", "Minimize")
        icon: "window-minimize"
        onClicked: tasksModel.requestToggleMinimized(menu.modelIndex)
    }
    PlasmaExtras.MenuItem {
        visible: menu.window
        enabled: menu.get(TaskManager.AbstractTasksModel.IsMaximizable) === true
            && menu.get(TaskManager.AbstractTasksModel.IsMaximized) !== true
        text: i18nc("@action:inmenu window menu", "Maximize")
        icon: "window-maximize"
        onClicked: tasksModel.requestToggleMaximized(menu.modelIndex)
    }

    // ---- a group
    PlasmaExtras.MenuItem {
        visible: menu.group
        text: i18nc("@action:inmenu window menu", "Cascade windows")
        icon: "window-duplicate"
        onClicked: menu.arrange("cascade")
    }
    PlasmaExtras.MenuItem {
        visible: menu.group
        text: i18nc("@action:inmenu window menu", "Show windows stacked")
        icon: "view-split-top-bottom"
        onClicked: menu.arrange("stacked")
    }
    PlasmaExtras.MenuItem {
        visible: menu.group
        text: i18nc("@action:inmenu window menu", "Show windows side by side")
        icon: "view-split-left-right"
        onClicked: menu.arrange("side-by-side")
    }
    PlasmaExtras.MenuItem {
        visible: menu.group
        separator: true
    }
    PlasmaExtras.MenuItem {
        visible: menu.group
        text: i18nc("@action:inmenu window menu", "Restore all windows")
        icon: "window-restore"
        onClicked: menu.windows().forEach(i => {
            if (tasksModel.data(i, TaskManager.AbstractTasksModel.IsMinimized)) {
                tasksModel.requestToggleMinimized(i);
            }
        })
    }
    PlasmaExtras.MenuItem {
        visible: menu.group
        text: i18nc("@action:inmenu window menu", "Minimize all windows")
        icon: "window-minimize"
        onClicked: menu.windows().forEach(i => {
            if (!tasksModel.data(i, TaskManager.AbstractTasksModel.IsMinimized)) {
                tasksModel.requestToggleMinimized(i);
            }
        })
    }

    // ---- a pinned app that isn't running: its shortcut
    PlasmaExtras.MenuItem {
        visible: menu.launcher
        text: i18nc("@action:inmenu shortcut menu", "Open")
        icon: menu.get(Qt.DecorationRole)
        onClicked: tasksModel.requestActivate(menu.modelIndex)
    }
    PlasmaExtras.MenuItem {
        visible: menu.launcher && menu.launcherPath() !== ""
        text: i18nc("@action:inmenu shortcut menu", "Open file location")
        icon: "folder-open"
        onClicked: {
            const path = menu.launcherPath();
            menu.exec.connectSource("xdg-open " + menu.quote(path.substring(0, path.lastIndexOf("/")) || "/"));
        }
    }
    PlasmaExtras.MenuItem {
        visible: menu.launcher
        text: i18nc("action:inmenu", "Unpin from taskbar")
        icon: "window-unpin"
        onClicked: tasksModel.requestRemoveLauncher(menu.get(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon))
    }

    // ---- what Plasma adds
    PlasmaExtras.MenuItem {
        id: moreItem
        visible: menu.window
        text: i18nc("item:inmenu opens submenu", "More")
        icon: "view-more-symbolic"

        readonly property PlasmaExtras.Menu moreMenu: PlasmaExtras.Menu {
            visualParent: moreItem.action

            PlasmaExtras.MenuItem {
                checkable: true
                checked: menu.get(TaskManager.AbstractTasksModel.IsKeepAbove) === true
                text: i18nc("action:inmenu", "Keep &Above Others")
                icon: "window-keep-above"
                onClicked: tasksModel.requestToggleKeepAbove(menu.modelIndex)
            }
            PlasmaExtras.MenuItem {
                checkable: true
                checked: menu.get(TaskManager.AbstractTasksModel.IsKeepBelow) === true
                text: i18nc("action:inmenu", "Keep &Below Others")
                icon: "window-keep-below"
                onClicked: tasksModel.requestToggleKeepBelow(menu.modelIndex)
            }
            PlasmaExtras.MenuItem {
                enabled: menu.get(TaskManager.AbstractTasksModel.IsFullScreenable) === true
                checkable: true
                checked: menu.get(TaskManager.AbstractTasksModel.IsFullScreen) === true
                text: i18nc("action:inmenu", "&Fullscreen")
                icon: "view-fullscreen"
                onClicked: tasksModel.requestToggleFullScreen(menu.modelIndex)
            }
            PlasmaExtras.MenuItem {
                enabled: menu.get(TaskManager.AbstractTasksModel.CanSetNoBoder) === true
                checkable: true
                checked: menu.get(TaskManager.AbstractTasksModel.HasNoBorder) === true
                text: i18nc("@action:inmenu", "&No Titlebar and Frame")
                icon: "edit-none-border"
                onClicked: tasksModel.requestToggleNoBorder(menu.modelIndex)
            }
        }
    }

    PlasmaExtras.MenuItem {
        visible: !menu.launcher
        separator: true
    }

    PlasmaExtras.MenuItem {
        visible: !menu.launcher
        enabled: menu.get(TaskManager.AbstractTasksModel.IsClosable) === true
        text: menu.group ? i18nc("@action:inmenu window menu", "Close all windows")
                         : i18nc("@action:inmenu window menu", "Close\tAlt+F4")
        icon: "window-close"
        onClicked: tasksModel.requestClose(menu.modelIndex)
    }
}
