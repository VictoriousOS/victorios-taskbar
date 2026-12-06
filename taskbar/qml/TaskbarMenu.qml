/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Windows 10's taskbar menu (right-click on an empty part of the taskbar):
//   Search > Hidden / Show search icon / Show search box
//   Show Task View button
//   Cascade windows, Show windows stacked, Show windows side by side, Show the desktop
//   Task Manager
//   Lock the taskbar, Taskbar settings
// The search box and Task View button are their own widgets on the panel; showing, hiding
// and switching them goes through Plasma's panel scripting (org.kde.PlasmaShell.evaluateScript).

import QtQuick

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager

Item {
    id: root

    required property var tasksModel
    required property var backend

    readonly property var panelApplets: Plasmoid.containment ? Plasmoid.containment.applets : []
    function applet(plugin: string): var {
        return panelApplets.find(a => a.pluginName === plugin) ?? null;
    }
    readonly property var searchApplet: applet("org.victorios.search")
    readonly property string searchMode: searchApplet === null ? "hidden"
        : (searchApplet.configuration && searchApplet.configuration.mode === "icon" ? "icon" : "box")
    readonly property bool taskViewShown: applet("org.victorios.taskview") !== null

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }
    function run(cmd: string): void {
        exec.connectSource(cmd);
    }
    /** Run a Plasma panel script (no single quotes in it). */
    function panelScript(js: string): void {
        run("dbus-send --session --type=method_call --dest=org.kde.plasmashell /PlasmaShell "
            + "org.kde.PlasmaShell.evaluateScript string:'" + js + "'");
    }
    function kwinShortcut(name: string): void {
        run("dbus-send --session --type=method_call --dest=org.kde.kglobalaccel /component/kwin "
            + "org.kde.kglobalaccel.Component.invokeShortcut string:'" + name + "'");
    }

    // ---- search box and Task View
    function setSearch(mode: string): void {
        const id = Plasmoid.containment.id;
        if (mode === "hidden") {
            panelScript("var p = panelById(" + id + "); p.widgets().forEach(function (w) {"
                + " if (w.type == \"org.victorios.search\") w.remove(); });");
            return;
        }
        panelScript("var p = panelById(" + id + "); var w = null; var at = 1;"
            + " p.widgets().forEach(function (x) {"
            + "  if (x.type == \"org.victorios.search\") w = x;"
            + "  if (x.type == \"org.victorios.startbutton\") at = x.index + 1; });"
            + " if (!w) { w = p.addWidget(\"org.victorios.search\"); w.index = at; }"
            + " w.currentConfigGroup = [\"General\"]; w.writeConfig(\"mode\", \"" + mode + "\"); w.reloadConfig();");
    }
    function setTaskView(show: bool): void {
        const id = Plasmoid.containment.id;
        if (!show) {
            panelScript("var p = panelById(" + id + "); p.widgets().forEach(function (w) {"
                + " if (w.type == \"org.victorios.taskview\") w.remove(); });");
            return;
        }
        panelScript("var p = panelById(" + id + "); var at = 1; var have = false;"
            + " p.widgets().forEach(function (x) {"
            + "  if (x.type == \"org.victorios.taskview\") have = true;"
            + "  if (x.type == \"org.victorios.startbutton\" || x.type == \"org.victorios.search\") at = Math.max(at, x.index + 1); });"
            + " if (!have) { var w = p.addWidget(\"org.victorios.taskview\"); w.index = at; }");
    }

    // ---- every window on the taskbar, for the arrange commands
    function allWindowIds(): var {
        const ids = [];
        for (let i = 0; i < tasksModel.rowCount(); ++i) {
            const idx = tasksModel.makeModelIndex(i);
            if (tasksModel.data(idx, TaskManager.AbstractTasksModel.IsWindow)
                    && !tasksModel.data(idx, TaskManager.AbstractTasksModel.IsMinimized)) {
                (tasksModel.data(idx, TaskManager.AbstractTasksModel.WinIdList) || []).forEach(id => ids.push(String(id)));
            }
        }
        return ids;
    }
    function arrange(mode: string): void {
        const ids = allWindowIds().map(id => "'" + id.replace(/'/g, "") + "'");
        if (ids.length) {
            run("/usr/libexec/victorios-taskbar/arrange " + mode + " " + ids.join(" "));
        }
    }

    // Search > Hidden / Show search icon / Show search box (a submenu, as on Windows 10)
    readonly property list<QtObject> searchActions: [
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu, Search submenu", "Hidden")
            checkable: true
            checked: root.searchMode === "hidden"
            onTriggered: root.setSearch("hidden")
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu, Search submenu", "Show search icon")
            checkable: true
            checked: root.searchMode === "icon"
            onTriggered: root.setSearch("icon")
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu, Search submenu", "Show search box")
            checkable: true
            checked: root.searchMode === "box"
            onTriggered: root.setSearch("box")
        }
    ]
    readonly property var searchMenu: backend ? backend.actionMenu(Array.from(searchActions), root) : null

    readonly property list<QtObject> actions: [
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Search")
            icon.name: "search"
            menu: root.searchMenu
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Show Task View button")
            checkable: true
            checked: root.taskViewShown
            onTriggered: root.setTaskView(!root.taskViewShown)
        },
        PlasmaCore.Action { isSeparator: true },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Cascade windows")
            icon.name: "window-duplicate"
            onTriggered: root.arrange("cascade")
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Show windows stacked")
            icon.name: "view-split-top-bottom"
            onTriggered: root.arrange("stacked")
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Show windows side by side")
            icon.name: "view-split-left-right"
            onTriggered: root.arrange("side-by-side")
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Show the desktop")
            icon.name: "user-desktop"
            onTriggered: root.kwinShortcut("Show Desktop")
        },
        PlasmaCore.Action { isSeparator: true },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Task Manager")
            icon.name: "utilities-system-monitor"
            onTriggered: root.run("sh -c 'command -v plasma-systemmonitor >/dev/null && exec plasma-systemmonitor || exec ksysguard'")
        },
        PlasmaCore.Action { isSeparator: true },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Lock the taskbar")
            icon.name: "object-locked"
            checkable: true
            checked: Plasmoid.immutable
            onTriggered: root.panelScript("locked = !locked;")
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu taskbar menu", "Taskbar settings")
            icon.name: "configure"
            onTriggered: Plasmoid.internalAction("configure").trigger()
        }
    ]
}
