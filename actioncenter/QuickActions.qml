/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// VictoriOS: Windows 10's quick actions, the tiles at the bottom of the Action Center, mapped
// to Plasma. Collapsed: the first row only. The state of the switches comes from
// libexec/quick-actions (NetworkManager, rfkill, KWin's Night Light, PowerDevil), read each
// time the Action Center opens and after each change; Focus assist is the notifications'
// own Do not disturb. Tiles for things this computer doesn't have are left out.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support

import plasma.applet.org.victorios.actioncenter as Notifications

ColumnLayout {
    id: quickActions

    property bool collapsed: false
    // the Action Center is open: read the state of the switches
    property bool active: false
    signal closeRequested()
    signal focusAssistMenuRequested(Item tile)

    readonly property string helper: "/usr/libexec/victorios-taskbar/quick-actions"
    spacing: Kirigami.Units.smallSpacing

    // name -> "on" | "off" | "none"; brightness: "current/max" | "none"
    property var switches: ({})
    function stateOf(name: string): string {
        return switches[name] ?? "none";
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source === quickActions.helper + " status") {
                const s = {};
                (data.stdout || "").split("\n").forEach(line => {
                    const eq = line.indexOf("=");
                    if (eq > 0) {
                        s[line.slice(0, eq)] = line.slice(eq + 1).trim();
                    }
                });
                quickActions.switches = s;
            } else if (source.indexOf(quickActions.helper + " toggle") === 0) {
                quickActions.refresh();
            }
        }
    }
    function run(cmd: string): void {
        exec.connectSource(cmd);
    }
    function refresh(): void {
        run(helper + " status");
    }
    onActiveChanged: if (active) refresh()
    Component.onCompleted: refresh()

    // the VictoriOS Control Panel's page for a KDE module, or the module itself
    function openSettings(kcm: string): void {
        run("sh -c 'command -v victorios-control >/dev/null && exec victorios-control --kcm " + kcm
            + " || exec kcmshell6 " + kcm + "'");
        closeRequested();
    }

    readonly property var tiles: [
        { id: "network", text: i18nc("@action:button quick action", "Network"), icon: "network-wired-activated-symbolic", toggle: false, shown: true },
        { id: "bluetooth", text: i18nc("@action:button quick action", "Bluetooth"), icon: "preferences-system-bluetooth-symbolic", toggle: true,
          shown: stateOf("bluetooth") !== "none" },
        { id: "focus", text: i18nc("@action:button quick action", "Focus assist"), icon: "notifications-disabled-symbolic", toggle: true, shown: true },
        { id: "settings", text: i18nc("@action:button quick action", "All settings"), icon: "configure-symbolic", toggle: false, shown: true },
        { id: "wifi", text: i18nc("@action:button quick action", "Wi-Fi"), icon: "network-wireless-symbolic", toggle: true,
          shown: stateOf("wifi") !== "none" },
        { id: "airplane", text: i18nc("@action:button quick action", "Airplane mode"), icon: "network-flightmode-on-symbolic", toggle: true,
          shown: stateOf("airplane") !== "none" },
        { id: "nightlight", text: i18nc("@action:button quick action", "Night light"), icon: "redshift-status-on-symbolic", toggle: true,
          shown: stateOf("nightlight") !== "none" },
        { id: "vpn", text: i18nc("@action:button quick action", "VPN"), icon: "network-vpn-symbolic", toggle: false, shown: true },
        { id: "project", text: i18nc("@action:button quick action", "Project"), icon: "monitor-symbolic", toggle: false, shown: true },
        { id: "snip", text: i18nc("@action:button quick action", "Screen snip"), icon: "transform-crop-symbolic", toggle: false,
          shown: stateOf("snip") !== "none" },
    ].filter(t => t.shown)

    function isOn(id: string): bool {
        if (id === "focus") {
            return Notifications.Globals.inhibited;
        }
        return stateOf(id) === "on";
    }

    function trigger(id: string): void {
        switch (id) {
        case "network":
            openSettings("kcm_networkmanagement");
            break;
        case "vpn":
            openSettings("kcm_networkmanagement");
            break;
        case "settings":
            run("sh -c 'command -v victorios-control >/dev/null && exec victorios-control || exec systemsettings'");
            closeRequested();
            break;
        case "focus":
            Notifications.Globals.toggleDoNotDisturbMode();
            break;
        case "project":
            run(helper + " project");
            closeRequested();
            break;
        case "snip":
            closeRequested();
            run("spectacle --region");
            break;
        default:   // wifi, bluetooth, airplane, nightlight
            // show the change at once; the state is read again when it's done
            const s = Object.assign({}, switches);
            s[id] = s[id] === "on" ? "off" : "on";
            switches = s;
            run(helper + " toggle " + id);
        }
    }

    GridLayout {
        id: grid
        objectName: "quickActionTiles"
        Layout.fillWidth: true
        columns: 4
        rowSpacing: Math.max(1, Math.round(Kirigami.Units.smallSpacing / 2))
        columnSpacing: rowSpacing

        Repeater {
            model: quickActions.tiles
            delegate: MouseArea {
                id: tile
                required property int index
                required property var modelData

                readonly property bool on: modelData.toggle && quickActions.isOn(modelData.id)
                visible: !quickActions.collapsed || index < grid.columns

                Layout.fillWidth: true
                Layout.preferredWidth: 1   // equal columns
                implicitHeight: Kirigami.Units.gridUnit * 3.4
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                Accessible.role: modelData.toggle ? Accessible.CheckBox : Accessible.Button
                Accessible.name: modelData.text
                Accessible.checked: on

                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        if (modelData.id === "focus") {
                            quickActions.focusAssistMenuRequested(tile);
                        }
                        return;
                    }
                    quickActions.trigger(modelData.id);
                }

                readonly property color ink: Kirigami.Theme.textColor
                Rectangle {
                    anchors.fill: parent
                    color: tile.on ? Kirigami.Theme.highlightColor
                                   : Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, tile.pressed ? 0.06 : 0.1)
                    border.width: tile.containsMouse ? 2 : 0
                    border.color: Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.4)
                }
                Kirigami.Icon {
                    x: Kirigami.Units.smallSpacing * 2
                    y: Kirigami.Units.smallSpacing * 2
                    width: Kirigami.Units.iconSizes.small
                    height: width
                    source: tile.modelData.icon
                    color: tile.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                }
                PlasmaComponents3.Label {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        margins: Kirigami.Units.smallSpacing * 2
                    }
                    text: tile.modelData.text
                    color: tile.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                    font: Kirigami.Theme.smallFont
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }
        }
    }

    // the screen brightness, on a computer with a backlight
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        readonly property var parts: quickActions.stateOf("brightness").split("/")
        visible: parts.length === 2
        Kirigami.Icon {
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            source: "brightness-high-symbolic"
        }
        PlasmaComponents3.Slider {
            id: brightness
            Layout.fillWidth: true
            from: 0
            to: parent.parts.length === 2 ? Number(parent.parts[1]) : 100
            value: parent.parts.length === 2 ? Number(parent.parts[0]) : 0
            stepSize: Math.max(1, Math.round(to / 100))
            Accessible.name: i18nc("@label:slider", "Brightness")
            onMoved: quickActions.run(quickActions.helper + " brightness " + Math.round(value))
        }
    }
}
