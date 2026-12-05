/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// The Start button. Click: the VictoriOS Start menu (winnux-startmenu), or Plasma's own
// launcher when that isn't installed. Right-click: Windows 10's quick links menu (Win+X),
// with the VictoriOS equivalent of each item.

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // Run a command line without waiting for it.
    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }
    function run(cmd: string): void {
        exec.connectSource(cmd);
    }
    // the first command of several that exists
    function runFirst(...cmds): void {
        run("sh -c '" + cmds.map(c => "command -v " + c.split(" ")[0] + " >/dev/null && exec " + c).join(" || ") + "'");
    }
    function kwinShortcut(name: string): void {
        run("dbus-send --session --type=method_call --dest=org.kde.kglobalaccel /component/kwin "
            + "org.kde.kglobalaccel.Component.invokeShortcut string:'" + name + "'");
    }
    // The button's place on the screen and the panel's edge, so the menu opens next to the
    // taskbar (on Wayland the menu can't find the taskbar by itself)
    function anchorJson(): string {
        const item = root.fullRepresentationItem;
        if (!item) {
            return "";
        }
        const p = item.mapToGlobal(0, 0);
        const edge = {
            [PlasmaCore.Types.TopEdge]: "top",
            [PlasmaCore.Types.LeftEdge]: "left",
            [PlasmaCore.Types.RightEdge]: "right",
        }[Plasmoid.location] || "bottom";
        return JSON.stringify({ x: Math.round(p.x), y: Math.round(p.y),
                                w: Math.round(item.width), h: Math.round(item.height), edge: edge });
    }
    function openStart(): void {
        const anchor = anchorJson();
        run("sh -c 'command -v winnux-startmenu >/dev/null && exec winnux-startmenu --toggle --input button "
            + (anchor ? "--anchor \"" + anchor.replace(/"/g, "\\\"") + "\" " : "")
            + "|| exec dbus-send --session --type=method_call --dest=org.kde.plasmashell /PlasmaShell "
            + "org.kde.PlasmaShell.activateLauncherMenu'");
    }

    // Something dragged onto the button: resting on it opens the Start menu, to drop it
    // there; dropping it on the button pins it to the Start menu (Windows 7 does both)
    function quoted(text: string): string {
        return "'" + text.replace(/'/g, "'\\''") + "'";
    }
    function showStart(): void {
        const anchor = anchorJson();
        run("winnux-startmenu --show" + (anchor ? " --anchor " + quoted(anchor) : ""));
    }
    function pin(urls): void {
        const files = Array.from(urls).map(u => u.toString()).filter(u => u.startsWith("file://"));
        if (files.length) {
            run("winnux-startmenu --pin " + files.map(quoted).join(" "));
        }
    }

    // The Windows 95/98 Start button: a raised 3D button with the logo and "Start" in bold
    // (the classic layouts turn it on); otherwise the Windows 10 one, the logo alone.
    readonly property bool classic: Plasmoid.configuration.classic && !vertical

    fullRepresentation: MouseArea {
        id: button
        Layout.minimumWidth: root.vertical ? -1
            : root.classic ? classicFace.implicitWidth : Math.round(height * 1.2)
        Layout.minimumHeight: root.vertical ? Math.round(width * 0.85) : -1
        Layout.preferredWidth: Layout.minimumWidth
        Layout.preferredHeight: Layout.minimumHeight
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                quickLinks.openRelative();
            } else {
                root.openStart();
            }
        }

        DropArea {
            anchors.fill: parent
            onEntered: drag => {
                drag.accepted = drag.hasUrls;
                if (drag.hasUrls) {
                    dragOpen.restart();
                }
            }
            onExited: dragOpen.stop()
            onDropped: drop => {
                dragOpen.stop();
                root.pin(drop.urls);
                drop.accept(Qt.CopyAction);   // (never a move: the file stays where it is)
            }
            Timer {
                id: dragOpen
                interval: 500
                onTriggered: root.showStart()
            }
        }

        Rectangle {
            visible: !root.classic
            anchors.fill: parent
            readonly property color ink: Kirigami.Theme.textColor
            color: Qt.rgba(ink.r, ink.g, ink.b, button.pressed ? 0.06 : button.containsMouse ? 0.12 : 0)
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        }

        Kirigami.Icon {
            visible: !root.classic
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * 0.55)
            height: width
            source: "start-here"
            active: button.containsMouse
            scale: button.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }

        // the classic button: face, then a two-pixel bevel (light top-left, dark
        // bottom-right; swapped while pressed), in the color scheme's button colors
        Item {
            id: classicFace
            visible: root.classic
            anchors.fill: parent
            anchors.topMargin: 2
            anchors.bottomMargin: 2
            implicitWidth: content.implicitWidth + 2 * Kirigami.Units.smallSpacing + 6

            Kirigami.Theme.colorSet: Kirigami.Theme.Button
            Kirigami.Theme.inherit: false
            readonly property color face: Kirigami.Theme.backgroundColor
            readonly property color hilight: Qt.lighter(face, 1.6)
            readonly property color shadow: Qt.darker(face, 1.5)
            readonly property color dark: Qt.darker(face, 4)
            readonly property bool down: button.pressed

            Rectangle { anchors.fill: parent; color: classicFace.dark }                     // outer bottom-right
            Rectangle { x: 0; y: 0; width: parent.width - 1; height: parent.height - 1
                        color: classicFace.down ? classicFace.dark : classicFace.hilight }  // outer top-left
            Rectangle { x: 1; y: 1; width: parent.width - 2; height: parent.height - 2
                        color: classicFace.down ? classicFace.hilight : classicFace.shadow } // inner bottom-right
            Rectangle { x: 1; y: 1; width: parent.width - 3; height: parent.height - 3
                        color: classicFace.down ? classicFace.shadow : classicFace.face }    // inner top-left
            Rectangle { x: 2; y: 2; width: parent.width - 4; height: parent.height - 4
                        color: classicFace.face }

            Row {
                id: content
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: classicFace.down ? 1 : 0
                anchors.verticalCenterOffset: classicFace.down ? 1 : 0
                spacing: Math.round(Kirigami.Units.smallSpacing * 1.5)
                Kirigami.Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Kirigami.Units.iconSizes.small
                    height: width
                    source: "start-here"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: i18nc("@action:button the Start button of the classic taskbar", "Start")
                    font.bold: true
                    color: Kirigami.Theme.textColor
                }
            }
        }

        PlasmaExtras.Menu {
            id: quickLinks
            visualParent: button
            placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup

            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Apps and Features"); icon: "victorios-hub"; onClicked: root.runFirst("victorios-hub", "plasma-discover") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Power Options"); icon: "preferences-system-power"; onClicked: root.runFirst("victorios-control --applet power", "kcmshell6 kcm_powerdevilprofilesconfig") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "System"); icon: "computer"; onClicked: root.runFirst("victorios-control sysinfo", "kinfocenter") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Device Manager"); icon: "preferences-devices-tree"; onClicked: root.runFirst("victorios-control devices", "kinfocenter") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Network Connections"); icon: "network-wired"; onClicked: root.runFirst("kcmshell6 kcm_networkmanagement") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Disk Management"); icon: "partitionmanager"; onClicked: root.runFirst("partitionmanager", "gnome-disks") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Computer Management"); icon: "preferences-system"; onClicked: root.runFirst("victorios-control admintools", "systemsettings") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Terminal"); icon: "utilities-terminal"; onClicked: root.runFirst("konsole", "x-terminal-emulator") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Terminal (Admin)"); icon: "utilities-terminal"; onClicked: root.runFirst("konsole -e pkexec bash", "x-terminal-emulator -e pkexec bash") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Task Manager"); icon: "utilities-system-monitor"; onClicked: root.runFirst("plasma-systemmonitor", "ksysguard") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Settings"); icon: "preferences-system"; onClicked: root.runFirst("victorios-control", "systemsettings") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "File Explorer"); icon: "system-file-manager"; onClicked: root.run("xdg-open \"$HOME\"") }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Search"); icon: "search"; onClicked: root.openStart() }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Run"); icon: "system-run"; onClicked: root.runFirst("winnux-startmenu --run", "krunner") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem {
                id: powerItem
                text: i18nc("@action:inmenu quick links", "Shut down or sign out")
                icon: "system-shutdown"
                readonly property PlasmaExtras.Menu sub: PlasmaExtras.Menu {
                    visualParent: powerItem.action
                    PlasmaExtras.MenuItem { text: i18nc("@action:inmenu", "Sign out"); icon: "system-log-out"; onClicked: root.run("dbus-send --session --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptLogout") }
                    PlasmaExtras.MenuItem { text: i18nc("@action:inmenu", "Sleep"); icon: "system-suspend"; onClicked: root.run("systemctl suspend") }
                    PlasmaExtras.MenuItem { text: i18nc("@action:inmenu", "Shut down"); icon: "system-shutdown"; onClicked: root.run("dbus-send --session --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptShutDown") }
                    PlasmaExtras.MenuItem { text: i18nc("@action:inmenu", "Restart"); icon: "system-reboot"; onClicked: root.run("dbus-send --session --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptReboot") }
                }
            }
            PlasmaExtras.MenuItem { text: i18nc("@action:inmenu quick links", "Desktop"); icon: "user-desktop"; onClicked: root.kwinShortcut("Show Desktop") }
        }
    }
}
