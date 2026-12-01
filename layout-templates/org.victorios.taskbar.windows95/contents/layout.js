// The Windows 95 taskbar, as a Plasma panel: the raised Start button with its label, a
// button with a label for each window, the notification area and the clock. Loaded by
// the Victorious 95 global theme for new users; also in the desktop's "Add Panel" menu.
var panel = new Panel;
panel.location = "bottom";
panel.height = 2 * Math.floor(gridUnit * 1.6 / 2);   // 28 px at the default font size
panel.hiding = "none";
panel.floating = false;
panel.alignment = "left";

var start = panel.addWidget("org.victorios.startbutton");
start.currentConfigGroup = ["General"];
start.writeConfig("classic", true);

// one button per window, with its name, never combined; nothing pinned
var tasks = panel.addWidget("org.victorios.taskbar");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", []);
tasks.writeConfig("combineButtons", 2);
tasks.writeConfig("windowsStyle", true);

panel.addWidget("org.victorios.notificationarea");

// Windows 95 had no Action Center, but notifications still need it (it shows their
// popups): as a small icon next to the notification area, the notifications in a flyout
var actionCenter = panel.addWidget("org.victorios.actioncenter");
actionCenter.currentConfigGroup = ["General"];
actionCenter.writeConfig("trayIcon", true);

// the clock: the time alone, as Windows 9x showed it (the date is in its tooltip and flyout)
var clock = panel.addWidget("org.victorios.clock");
clock.currentConfigGroup = ["General"];
clock.writeConfig("showDate", false);
