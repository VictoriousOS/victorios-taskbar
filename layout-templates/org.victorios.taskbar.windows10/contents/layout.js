// The Windows 10 taskbar, as a Plasma panel. Also offered in the desktop's
// "Add Panel" menu; the Victorious global themes load it for new users.
var panel = new Panel;
panel.location = "bottom";
panel.height = 2 * Math.floor(gridUnit * 2.4 / 2);   // 40 px at the default font size
panel.hiding = "none";
panel.floating = false;
panel.alignment = "left";

// Start, search, Task View
panel.addWidget("org.victorios.startbutton");
panel.addWidget("org.victorios.search");
panel.addWidget("org.victorios.taskview");

// the apps: File Explorer, the browser and the store pinned, icons only, grouped
var tasks = panel.addWidget("org.victorios.taskbar");
tasks.currentConfigGroup = ["General"];
var launchers = ["preferred://filemanager", "preferred://browser", "applications:org.kde.discover.desktop"];
// the VictoriOS Hub (Apps and Features, themes, help) next to the store, when installed
if (applicationExists("victorios-hub.desktop")) {
    launchers.splice(launchers.length - 1, 0, "applications:victorios-hub.desktop");
}
tasks.writeConfig("launchers", launchers);
tasks.writeConfig("combineButtons", 0);
tasks.writeConfig("windowsStyle", true);

// the notification area: the hidden icons behind the "^", then network, volume, battery...
panel.addWidget("org.victorios.notificationarea");

// the clock: the time over the date; a click opens the calendar
panel.addWidget("org.victorios.clock");

// the Action Center: the notifications (and their popups), Focus assist, the quick actions
panel.addWidget("org.victorios.actioncenter");

// Show desktop, at the very end
panel.addWidget("org.victorios.showdesktop");
