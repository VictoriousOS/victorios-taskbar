# VictoriOS Taskbar

The Windows 10 taskbar for KDE Plasma 6, made for [VictoriOS](../victorios): Start, search, Task View, pinned and running apps, the notification area, the clock and the Show desktop strip. It also has Windows 7 and Windows 11 versions of the panel.

## What's in it

| Part | What it does |
|---|---|
| **VictoriOS Taskbar** (`org.victorios.taskbar`) | A fork of Plasma's own task manager (plasma-desktop 6.6.7; see [`taskbar/UPSTREAM`](taskbar/UPSTREAM)) with Windows' behaviour. Details below. |
| **Start** (`org.victorios.startbutton`) | The Start icon (with the Victorious themes, the star from the Victorious Ten wallpaper). Click: the VictoriOS Start menu (`winnux-startmenu`), or Plasma's launcher if it isn't installed. Right-click: Windows 10's quick links (Win+X) menu, mapped to VictoriOS tools. |
| **Search box** (`org.victorios.search`) | "Type here to search": opens the Start menu, whose search takes the typing. It shrinks to an icon on vertical panels, or when the taskbar menu says *Show search icon*. |
| **Task View** (`org.victorios.taskview`) | KWin's Overview: every window and the virtual desktops. |
| **Show desktop** (`org.victorios.showdesktop`) | The thin strip at the very end. |
| **Panel layouts** | *Windows 10 taskbar*, *Windows 7 taskbar* and *Windows 11 taskbar* (centered). They appear in the desktop's *Add Panel* menu, and the Victorious themes set them up for new users. |

The notification area and the clock are Plasma's own. The clock shows the date under the time.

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
  - *Search: hidden / show search icon / show search box*, and *Show Task View button*: these add, change or remove those widgets on the panel, through Plasma's panel scripting;
  - *Cascade windows, Show windows stacked, Show windows side by side* (every window that isn't minimized), *Show the desktop*;
  - *Task Manager* (System Monitor);
  - *Lock the taskbar* (Plasma's panel lock) and *Taskbar settings*;
  - then Plasma's own items (edit mode, add widgets).
- **Clicks:**
  - A click on a group shows its window thumbnails.
  - A middle click or Shift+click opens a new window.
  - Clicking the active app minimizes it.
- **Pinned by default:** File Explorer (the default file manager), the browser and Discover.

## Build and test

Requirements: Plasma 6.6 and its development packages ([`deps.txt`](deps.txt)). The plugin is built against the Plasma it runs on, and the package depends on that Plasma series.

```sh
apt-get install $(cat deps.txt)
sh build-deb.sh                      # dist/victorios-taskbar_<version>_amd64.deb

docker run --rm -v "$PWD:/src" -w /src ubuntu:26.04 sh tests/ci-test.sh
```

`tests/ci-test.sh` builds and installs the package with Plasma in Ubuntu 26.04. It then loads every applet in a real Plasma (`plasmawindowed`) under KWin on a virtual display, with a few windows open, and fails on any QML error from them. Screenshots go to `shots/`.

## Status

- **Tested:** it builds against Plasma 6.6.7, and every applet loads, with the taskbar listing real windows in the Windows style.
- **Not yet tried in a full Plasma session:** the panel layouts, the menus, the arrange helper (it needs KWin's scripting over D-Bus) and Wayland.

## License

GPL-2.0-or-later (see [LICENSE](LICENSE)), like the Plasma task manager it is based on. Windows is a trademark of Microsoft Corporation. This project is not affiliated with or endorsed by Microsoft.
