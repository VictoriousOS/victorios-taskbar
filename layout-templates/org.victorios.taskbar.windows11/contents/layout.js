// The Windows 11 taskbar, as a Plasma panel: Start, search, Task View and the apps centered
// between two flexible spacers; the notification area and clock on the right.
var panel = new Panel;
panel.location = "bottom";
panel.height = 2 * Math.floor(gridUnit * 2.6 / 2);
panel.hiding = "none";
panel.floating = false;
panel.alignment = "center";

var left = panel.addWidget("org.kde.plasma.panelspacer");
left.currentConfigGroup = ["General"];
left.writeConfig("expanding", true);

panel.addWidget("org.victorios.startbutton");
var search = panel.addWidget("org.victorios.search");
panel.addWidget("org.victorios.taskview");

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
tasks.writeConfig("fill", false);

var right = panel.addWidget("org.kde.plasma.panelspacer");
right.currentConfigGroup = ["General"];
right.writeConfig("expanding", true);

panel.addWidget("org.kde.plasma.systemtray");

var clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateDisplayFormat", "BelowTime");
clock.writeConfig("dateFormat", "shortDate");

panel.addWidget("org.victorios.showdesktop");
