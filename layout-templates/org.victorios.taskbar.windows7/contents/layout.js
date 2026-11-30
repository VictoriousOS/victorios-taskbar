// The Windows 7 taskbar, as a Plasma panel: no search box or Task View, a little taller.
var panel = new Panel;
panel.location = "bottom";
panel.height = 2 * Math.floor(gridUnit * 2.2 / 2);
panel.hiding = "none";
panel.floating = false;
panel.alignment = "left";

panel.addWidget("org.victorios.startbutton");

var tasks = panel.addWidget("org.victorios.taskbar");
tasks.currentConfigGroup = ["General"];
var launchers = ["preferred://browser", "preferred://filemanager", "applications:org.kde.discover.desktop"];
// the VictoriOS Hub (Apps and Features, themes, help) next to the store, when installed
if (applicationExists("victorios-hub.desktop")) {
    launchers.splice(launchers.length - 1, 0, "applications:victorios-hub.desktop");
}
tasks.writeConfig("launchers", launchers);
tasks.writeConfig("combineButtons", 0);
tasks.writeConfig("windowsStyle", true);

panel.addWidget("org.victorios.notificationarea");

// Windows 7 had no Action Center button, but its notifications still need the Action Center
// (it shows their popups): in its Windows 7 form, a small icon next to the notification area
// (where Windows 7's Action Center flag was), with the notifications in a flyout
var actionCenter = panel.addWidget("org.victorios.actioncenter");
actionCenter.currentConfigGroup = ["General"];
actionCenter.writeConfig("trayIcon", true);

panel.addWidget("org.victorios.clock");

panel.addWidget("org.victorios.showdesktop");
