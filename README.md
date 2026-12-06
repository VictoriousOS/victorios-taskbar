# VictoriOS Taskbar

The Windows 10 taskbar for KDE Plasma 6, made for [VictoriOS](../victorios): Start, search, Task View, pinned and running apps, the notification area, the clock, the Action Center and the Show desktop strip. It also has Windows 7 and Windows 11 versions of the panel.

## What's in it

| Part | What it does |
|---|---|
| **VictoriOS Taskbar** (`org.victorios.taskbar`) | A fork of Plasma's own task manager (plasma-desktop 6.6.7; see [`taskbar/UPSTREAM`](taskbar/UPSTREAM)) with Windows' behaviour. Details below. |
| **Start** (`org.victorios.startbutton`) | The Start icon (with the Victorious themes, the star from the Victorious Ten wallpaper). Click: the VictoriOS Start menu (`winnux-startmenu`), or Plasma's launcher if it isn't installed. Right-click: Windows 10's quick links (Win+X) menu, mapped to VictoriOS tools. |
| **Search box** (`org.victorios.search`) | "Type here to search": opens the Start menu, whose search takes the typing. It shrinks to an icon on vertical panels, or when the taskbar menu says *Show search icon*. |
| **Task View** (`org.victorios.taskview`) | KWin's Overview: every window and the virtual desktops. |
| **Notification area** (`org.victorios.notificationarea`) | A fork of Plasma's system tray (plasma-workspace 6.6.7; see [`notificationarea/UPSTREAM`](notificationarea/UPSTREAM)): Windows 10's "^" and hidden icons, then network, volume, battery and the apps' icons. Details below. |
| **Clock** (`org.victorios.clock`) | The time over the date; a click opens Windows 10's date and time flyout. Details below. |
| **Action Center** (`org.victorios.actioncenter`) | A fork of Plasma's notifications applet (plasma-workspace 6.6.7; see [`actioncenter/UPSTREAM`](actioncenter/UPSTREAM)): Windows 10's Action Center button and panel, the notification popups, Focus assist and the quick actions. Details below. |
| **Show desktop** (`org.victorios.showdesktop`) | The thin strip at the very end. |
| **Panel layouts** | *Windows 10 taskbar*, *Windows 7 taskbar*, *Windows 11 taskbar* (centered), *Windows 98 taskbar* and *Windows 95 taskbar* (the classic ones: the raised Start button with its label, a labelled button per window, the time alone; 98 adds Quick Launch). They appear in the desktop's *Add Panel* menu, and the Victorious themes set them up for new users. |

None of Plasma's system tray, digital clock or notifications widgets is in these layouts: the three parts above replace them.

### The taskbar

- **Buttons:**
  - Running apps get a 2 px accent line on the screen edge: inset while in the background, full width for the active window or on hover.
  - The active app has a light tile.
  - An app asking for attention turns orange.
  - Several windows of one app show the edge of a second button.
  - Progress fills the button with green.
  - All of this follows the panel's edge and the color scheme. *Draw buttons like Windows* turns it off and goes back to the Plasma style.
- **Combine taskbar buttons:** *Always, hide labels* (default), *When taskbar is full* or *Never*, as in Windows' taskbar settings.
- **Right-click** (running or pinned) opens the jump list:
  - the app's recent files and its own tasks;
  - the app's name, to open another window;
  - *Pin to taskbar* / *Unpin from taskbar*;
  - *Close window*, or *Close all windows* for a group.
- **Shift+right-click** depends on what's under the pointer:
  - one window: the window menu (*Restore, Move, Size, Minimize, Maximize, Close*), with Plasma's extras under *More*;
  - an app with several windows: *Cascade windows, Show windows stacked, Show windows side by side* (KWin arranges them through [`libexec/arrange`](libexec/arrange)), then *Restore all windows, Minimize all windows, Close all windows*;
  - a pinned app that isn't running: the shortcut's menu (*Open, Open file location, Unpin from taskbar*).
- **Right-click on an empty part of the taskbar** opens Windows 10's taskbar menu ([`TaskbarMenu.qml`](taskbar/qml/TaskbarMenu.qml)):
  - *Search ›* (*Hidden, Show search icon, Show search box*), a submenu as on Windows 10, and *Show Task View button*: these add, change or remove those widgets on the panel, through Plasma's panel scripting;
  - *Cascade windows, Show windows stacked, Show windows side by side* (every window that isn't minimized), *Show the desktop*;
  - *Task Manager* (System Monitor);
  - *Lock the taskbar* (Plasma's panel lock) and *Taskbar settings*;
  - then Plasma's own items (edit mode, add widgets).
- **Clicks:**
  - A click on a group shows its window thumbnails.
  - A middle click or Shift+click opens a new window.
  - Clicking the active app minimizes it.
- **Pinned by default:** File Explorer (the default file manager), the browser and Discover.
- **Buttons stay where you put them:** the taskbar remembers the order of programs, pinned or not, open or not. A program you dragged somewhere opens there again, between the same neighbours, after it was closed (*Remember where each program's button goes* in the taskbar's settings, under Behavior; on by default, with manual sorting).

### The notification area

- **The "^" (Show hidden icons)** comes first. It opens the hidden icons: a small grid of icons, up to five across, without labels (each icon's tooltip names it).
- **Then the icons on show**, close together, each with Windows' light tile on hover and while its popup is open. They are Plasma's own tray widgets (network, volume, battery, Bluetooth, keyboard layout, ...), hosted as Plasma's tray hosts them, and the apps' status icons (StatusNotifierItems, with their menus).
- **Clicking an icon** opens its own popup (Plasma's network or volume popup, say), with Plasma's heading; app icons do what the app says (open the app, or its menu).
- **Dragging icons**, as in Windows 10:
  - drag an icon along the taskbar to put it somewhere else;
  - drag it onto the "^", or into the open hidden icons, to hide it (holding it over the "^" opens the hidden icons);
  - drag one out of the hidden icons onto the taskbar to show it there, where it's dropped.

  This is kept in the applet's own settings, so it survives a restart: `hiddenItems` and `shownItems` (Plasma's tray settings: an icon dragged onto the taskbar is always shown, one dragged away always hidden) and `itemOrder` (new: the order of the icons on the taskbar).
- **Settings:** right-click > *Configure Notification area* is Plasma's tray settings page: which widgets are there, and each icon *Shown when relevant / Always shown / Always hidden*.
- **No notifications widget** in here: the Action Center has the notifications. The notification area never loads Plasma's notifications widget, even though Plasma marks it as a tray widget.
- **Next to Plasma's tray:** the fork has its own plugin (`org.victorios.notificationarea`) and QML module (`plasma.applet.org.victorios.notificationarea`), and its containment class is `NotificationArea`. It doesn't build Plasma's private QML module (`org.kde.plasma.private.systemtray`), which Plasma's own tray installs; libdbusmenuqt, which plasma-workspace builds as a private static library, is built into the plugin.

### The clock

- **On the taskbar:** the time over the short date, in the formats of Plasma's *Region & Language* settings (with the year in full, as Windows writes it: 11/30/2026). The tooltip has the full date.
- **A click** opens Windows 10's date and time flyout:
  - the time, large, with the seconds;
  - the full date (a click on it goes back to this month);
  - the month, with the previous / next month arrows (the mouse wheel works too), weeks starting on the locale's first day, today marked in the accent color;
  - *Date and time settings*: the VictoriOS Control Panel's *Date and Time* (`victorios-control --kcm kcm_clock`), or Plasma's (`kcmshell6 kcm_clock`) without the Control Panel.
- **Right-click:** *Adjust date/time*, the same settings.
- **Options** (in the applet's config): `showDate` (on), `showSeconds` (off).
- It follows the panel's colors, light or dark.

### The Action Center

- **The button**, at the end of the taskbar before the Show desktop strip: a speech bubble (drawn by the applet, [`ActionCenterIcon.qml`](actioncenter/ActionCenterIcon.qml)), empty with no notifications, with lines of text when there are some, filled with the count of new ones. Focus assist puts a moon on it, and running jobs (file copies...) a progress ring around it.
  - Click: the Action Center. Middle click: Focus assist on / off. Right-click: *Focus assist*, *Clear All Notifications*.
- **The Action Center** is as tall as the screen above the taskbar, at the screen's edge:
  - *Manage notifications* at the top: the Control Panel's or Plasma's notification settings;
  - the notifications, newest first, grouped by app: each group has the app's name, a clear button (X) for the group and its settings; long groups fold up (*Show more*);
  - *Clear all notifications*, and *Collapse* / *Expand* for the quick actions;
  - the quick actions, four across (collapsed: the first row);
  - a brightness slider, on computers with a backlight (laptops).
  - Opening it marks the notifications read.
- **The quick actions** (Windows 10's tiles, mapped to Plasma; tiles for things the computer doesn't have are left out):

  | Tile | Does |
  |---|---|
  | Network | the network settings (Control Panel, or Plasma's) |
  | Bluetooth | Bluetooth on / off (rfkill) |
  | Focus assist | Do not disturb on / off (Plasma's); right-click: for 1 hour, 4 hours, until this evening, until tomorrow morning, until turned off |
  | All settings | the VictoriOS Control Panel (or System Settings) |
  | Wi-Fi | Wi-Fi on / off (NetworkManager) |
  | Airplane mode | every radio off / on (rfkill, NetworkManager) |
  | Night light | KWin's Night Light suspended / on again (its settings when it's switched off there) |
  | VPN | the VPN connections (network settings) |
  | Project | Windows+P: KScreen's display switcher |
  | Screen snip | Spectacle, rectangular region |

  Windows 10's Location, Tablet mode, Note, Connect, Mobile hotspot and Battery saver have no tile. The switches' state is read each time the Action Center opens, through [`libexec/quick-actions`](libexec/quick-actions).
- **Notification popups (toasts)**, Windows 10 style: at the bottom right above the taskbar (or where Plasma's notification settings put them), 20 grid units wide, the app's name at the top, the picture on the left, the title and the text beside it. Plasma's notification settings still apply (position, how long they stay, sounds, per-app settings, Do not disturb when fullscreen). Plasma keeps no history for apps without a desktop file unless *Other applications* is set to *Show in history*.
- **The Start button** is Windows 10's (the logo alone) by default; with `classic` (the Windows 95 and 98 layouts set it) it is the raised Windows 9x button, the logo and "Start" in bold, drawn with a two-pixel bevel in the color scheme's button colors.
- **The Windows 7, 98 and 95 layouts** have no Action Center button, but its notifications still need the Action Center (see below): there it is a small icon next to the notification area, where Windows 7's Action Center flag was (`trayIcon`), and its panel is a flyout of the usual size. The Windows 11 layout has it after the clock, where Windows 11 has its notifications bell.

#### Who shows the notifications

In Plasma 6 the notification server (`org.freedesktop.Notifications`) is a part of the shell process: libnotificationmanager's `Server`, which registers the D-Bus name when the first notification model is made. plasmashell is the "D-Bus master", so it takes the name over from any other program. The popups, though, are made by whichever notifications applet is loaded (its `Globals.qml`): without one, notifications are received and nobody shows them. So the Action Center is a fork of Plasma's notifications applet, and every VictoriOS layout has one.

There is only ever one set of popups:

- the notification area never loads Plasma's notifications widget;
- if Plasma's notifications widget is loaded anyway (in a Plasma system tray in another panel, say, or in a removed panel that Plasma keeps until the next login so the removal can be undone), the Action Center stands back: it shows no popups while that widget exists (its button and history still work), and takes over once it's gone.

The C++ keeps Plasma's translation domains, so Plasma's strings stay translated; the new strings are English for now.

## Build and test

Requirements: Plasma 6.6 and its development packages ([`deps.txt`](deps.txt)). The plugins are built against the Plasma and the Qt they run on (the notification area uses Qt's private API, as Plasma's tray does), and the package depends on that Plasma series and that Qt.

```sh
apt-get install $(cat deps.txt)
sh build-deb.sh                      # dist/victorios-taskbar_<version>_amd64.deb

docker run --rm -v "$PWD:/src" -w /src ubuntu:26.04 sh tests/ci-test.sh
```

[`tests/ci-test.sh`](tests/ci-test.sh) builds and installs the package with Plasma in Ubuntu 26.04, then:

- loads every applet in a real Plasma (`plasmawindowed`) under KWin on a virtual display, with a few windows open, and fails on any QML error from them;
- checks the layouts and the quick actions helper;
- runs Plasma sessions ([`tests/session-test.sh`](tests/session-test.sh)): KWin and plasmashell on a virtual display, Plasma's panel replaced by each layout (Windows 10 in light and dark colors, Windows 11, Windows 7, Windows 98) and plasmashell started again as at the next login. Each checks that the panel has the clock, the notification area and the Action Center and none of Plasma's widgets; that plasmashell owns `org.freedesktop.Notifications`; that `notify-send` gives exactly one popup, at the bottom right above the taskbar, which then is in the Action Center's history, unread until the Action Center is opened; that a click on a tray icon opens its popup; and that a middle click on the button turns Focus assist on and off (the server's `Inhibited`). In the Windows 10 session [`tests/drag-test.sh`](tests/drag-test.sh) drags a tray icon onto the "^" with xdotool, then back from the hidden icons onto the taskbar, and checks `hiddenItems`, `shownItems` and `itemOrder` in the saved config, and the order again after plasmashell restarts.

Screenshots go to `shots/`: each applet alone, and for each session the panel, the toast, the clock's flyout, the hidden icons, a tray icon's popup, the Action Center and Focus assist (and the drags).

## Status

- **Tested (CI, X11):** it builds against Plasma 6.6.7 and Qt 6.10; every applet loads; the taskbar lists real windows in the Windows style; in real plasmashell sessions with each layout the notification server, the toasts, the history, Focus assist, the clock's flyout, the hidden icons, the tray icons' popups and dragging tray icons work, in light and dark colors.
- **Not yet tried:** Wayland; the quick actions on real hardware (Wi-Fi, Bluetooth, airplane mode, the brightness slider: the CI machine has no radios or backlight, so only the tiles' presence and the helper's status output are checked); several screens; the menus, the arrange helper (it needs KWin's scripting over D-Bus).
- **Known gaps:** the Action Center's panel opens as a Plasma popup, so it slides in from the taskbar rather than from the screen's side; the new strings aren't translated; the VictoriOS Control Panel's *Notification Area Icons* page edits another tray's settings, not this one's (the keys are the same: `shownItems`, `hiddenItems`, `showAllItems`, `extraItems`).

## License

GPL-2.0-or-later (see [LICENSE](LICENSE)), like the Plasma task manager it is based on. The notification area and the Action Center keep the licenses of the Plasma code they come from (GPL-2.0-or-later, LGPL-2.0-or-later, and GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL; see the SPDX headers and [LICENSES](LICENSES)). No Microsoft icons, fonts, sounds or artwork are used: the Action Center's glyph is drawn by the applet, the rest are the icon theme's. Windows is a trademark of Microsoft Corporation. This project is not affiliated with or endorsed by Microsoft.
