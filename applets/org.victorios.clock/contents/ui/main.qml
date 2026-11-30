/*
    SPDX-FileCopyrightText: 2026 VictoriOS contributors
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Windows 10's taskbar clock: the time over the short date, right of the notification area.
// Hover: the full date. Click: the date and time flyout (the time with seconds, the date,
// a month calendar with today marked, and a "Date and time settings" link).
// Every format comes from the locale (Plasma's Region & Language settings).

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: compactRepresentation

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // the time, updated every second
    property date now: new Date()
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // --- formats, from the locale ---
    readonly property var locale: Qt.locale()
    readonly property string timeFormat: locale.timeFormat(Locale.ShortFormat)
    // the short time with the seconds after the minutes ("h:mm AP" -> "h:mm:ss AP")
    readonly property string timeFormatSeconds: timeFormat.indexOf("ss") >= 0 ? timeFormat : timeFormat.replace("mm", "mm:ss")
    // Windows writes the year in full in the short date (11/30/2026)
    readonly property string dateFormat: {
        const f = locale.dateFormat(Locale.ShortFormat);
        return f.indexOf("yyyy") >= 0 ? f : f.replace("yy", "yyyy");
    }
    readonly property string timeText: Qt.formatTime(now, Plasmoid.configuration.showSeconds ? timeFormatSeconds : timeFormat)
    readonly property string dateText: Qt.formatDate(now, dateFormat)
    readonly property string longDateText: now.toLocaleDateString(locale, Locale.LongFormat)

    toolTipMainText: longDateText
    toolTipSubText: ""

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }
    // The VictoriOS Control Panel's Date and Time (it falls back to Plasma's module), or Plasma's
    function openSettings(): void {
        exec.connectSource("sh -c 'command -v victorios-control >/dev/null && exec victorios-control --kcm kcm_clock "
            + "|| exec kcmshell6 kcm_clock'");
        root.expanded = false;
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18nc("@action", "Adjust date/time")
            icon.name: "preferences-system-time"
            onTriggered: root.openSettings()
        }
    ]

    // --- on the taskbar ---
    compactRepresentation: MouseArea {
        id: button

        readonly property real lineHeight: Math.min(Kirigami.Theme.defaultFont.pixelSize,
                                                    (root.vertical ? Kirigami.Units.gridUnit * 2 : height) * 0.36)

        Layout.minimumWidth: root.vertical ? -1 : column.implicitWidth + Kirigami.Units.largeSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.minimumHeight: root.vertical ? column.implicitHeight + Kirigami.Units.largeSpacing * 2 : -1
        Layout.preferredHeight: Layout.minimumHeight

        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        property bool wasExpanded: false
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        readonly property color ink: Kirigami.Theme.textColor
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(button.ink.r, button.ink.g, button.ink.b,
                           button.pressed || root.expanded ? 0.08 : button.containsMouse ? 0.12 : 0)
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        }

        Column {
            id: column
            anchors.centerIn: parent
            spacing: 0
            PlasmaComponents3.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.timeText
                font.pixelSize: button.lineHeight
                textFormat: Text.PlainText
            }
            PlasmaComponents3.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Plasmoid.configuration.showDate
                text: root.dateText
                font.pixelSize: button.lineHeight
                textFormat: Text.PlainText
            }
        }
    }

    // --- the flyout ---
    fullRepresentation: Item {
        id: flyout

        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.minimumHeight: content.implicitHeight
        Layout.preferredHeight: content.implicitHeight
        Layout.maximumHeight: content.implicitHeight

        // the month on show (the first of it)
        property date month: new Date(root.now.getFullYear(), root.now.getMonth(), 1)
        function showToday(): void {
            month = new Date(root.now.getFullYear(), root.now.getMonth(), 1);
        }
        function addMonths(n: int): void {
            month = new Date(month.getFullYear(), month.getMonth() + n, 1);
        }
        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) {
                    flyout.showToday();
                }
            }
        }

        readonly property color ink: Kirigami.Theme.textColor
        readonly property color line: Qt.rgba(ink.r, ink.g, ink.b, 0.18)

        ColumnLayout {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Kirigami.Units.smallSpacing

            // the time, large, with the seconds
            PlasmaComponents3.Label {
                objectName: "flyoutTime"
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.topMargin: Kirigami.Units.largeSpacing
                text: Qt.formatTime(root.now, root.timeFormatSeconds)
                font.pixelSize: Math.round(Kirigami.Units.gridUnit * 2.4)
                font.weight: Font.Light
                textFormat: Text.PlainText
            }
            // the full date: a link back to this month
            PlasmaComponents3.Label {
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                text: root.longDateText
                color: dateLink.containsMouse ? Kirigami.Theme.highlightColor : Kirigami.Theme.linkColor
                textFormat: Text.PlainText
                MouseArea {
                    id: dateLink
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: flyout.showToday()
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: flyout.line }

            // the month, with the previous / next arrows
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.topMargin: Kirigami.Units.smallSpacing
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: i18nc("month and year", "%1 %2",
                                root.locale.standaloneMonthName(flyout.month.getMonth(), Locale.LongFormat),
                                String(flyout.month.getFullYear()))   // a string: no digit grouping
                    font.weight: Font.DemiBold
                    textFormat: Text.PlainText
                }
                PlasmaComponents3.ToolButton {
                    icon.name: "go-up"
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    text: i18nc("@action:button", "Previous month")
                    onClicked: flyout.addMonths(-1)
                    PlasmaComponents3.ToolTip.text: text
                    PlasmaComponents3.ToolTip.visible: hovered
                }
                PlasmaComponents3.ToolButton {
                    icon.name: "go-down"
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    text: i18nc("@action:button", "Next month")
                    onClicked: flyout.addMonths(1)
                    PlasmaComponents3.ToolTip.text: text
                    PlasmaComponents3.ToolTip.visible: hovered
                }
            }

            // the calendar: six weeks, starting on the locale's first day of the week
            Grid {
                id: calendar
                objectName: "calendar"
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                columns: 7
                readonly property int cell: Math.floor((flyout.width - Kirigami.Units.largeSpacing * 2) / 7)
                readonly property int firstDay: root.locale.firstDayOfWeek   // 0 = Sunday
                // the first day on the grid
                readonly property date start: {
                    const first = flyout.month;
                    const offset = (first.getDay() - firstDay + 7) % 7;
                    return new Date(first.getFullYear(), first.getMonth(), 1 - offset);
                }

                WheelHandler {
                    onWheel: event => flyout.addMonths(event.angleDelta.y > 0 ? -1 : 1)
                }

                Repeater {
                    model: 7
                    PlasmaComponents3.Label {
                        required property int index
                        width: calendar.cell
                        height: Math.round(calendar.cell * 0.8)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: root.locale.dayName((calendar.firstDay + index) % 7, Locale.ShortFormat)
                        font: Kirigami.Theme.smallFont
                        textFormat: Text.PlainText
                    }
                }
                Repeater {
                    model: 42
                    Rectangle {
                        id: day
                        required property int index
                        readonly property date date: new Date(calendar.start.getFullYear(), calendar.start.getMonth(),
                                                              calendar.start.getDate() + index)
                        readonly property bool inMonth: date.getMonth() === flyout.month.getMonth()
                        readonly property bool today: date.getFullYear() === root.now.getFullYear()
                                                      && date.getMonth() === root.now.getMonth()
                                                      && date.getDate() === root.now.getDate()
                        objectName: today ? "today" : ""
                        width: calendar.cell
                        height: calendar.cell
                        color: today ? Kirigami.Theme.highlightColor : "transparent"
                        border.width: dayMouse.containsMouse ? 2 : 0
                        border.color: today ? Kirigami.Theme.highlightedTextColor : flyout.line
                        PlasmaComponents3.Label {
                            anchors.centerIn: parent
                            text: day.date.getDate()
                            color: day.today ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                            opacity: day.inMonth || day.today ? 1 : 0.45
                            textFormat: Text.PlainText
                        }
                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: flyout.line }

            PlasmaComponents3.Label {
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                text: i18nc("@action:button", "Date and time settings")
                color: settingsLink.containsMouse ? Kirigami.Theme.highlightColor : Kirigami.Theme.linkColor
                textFormat: Text.PlainText
                MouseArea {
                    id: settingsLink
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openSettings()
                }
            }
        }
    }
}
