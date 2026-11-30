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

panel.addWidget("org.kde.plasma.systemtray");

var clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateDisplayFormat", "BelowTime");
clock.writeConfig("dateFormat", "shortDate");

panel.addWidget("org.victorios.showdesktop");
