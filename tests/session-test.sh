#!/bin/sh
# A Plasma session with a VictoriOS taskbar layout, run by tests/ci-test.sh inside xvfb-run and
# dbus-run-session, after the package is installed:
#   session-test.sh LAYOUT NAME [dark] [drag] [order] [menu]
# LAYOUT is windows10 | windows11 | windows7 | windows95 | windows98; NAME prefixes the screenshots ($SHOTS/NAME-*.png).
# It starts KWin and plasmashell, puts the layout in place of Plasma's panel, starts plasmashell
# again (as at the next login), then checks that:
# - the panel has the VictoriOS clock, notification area and Action Center, and none of
#   Plasma's system tray, clock or notifications;
# - plasmashell owns org.freedesktop.Notifications, and a notification pops up once, at the
#   bottom right above the taskbar, and stays in the Action Center's history;
# - (drag) dragging a tray icon onto the "^" hides it, dragging it from the hidden icons onto
#   the taskbar shows it at the place it's dropped, and both are saved in the applet's config.
# Screenshots: the panel, the toast, the clock's flyout, the hidden icons, the Action Center.
set -u
LAYOUT=$1; NAME=$2; shift 2
DARK=0; DRAG=0; ORDER=0; MENU=0
for a in "$@"; do case "$a" in dark) DARK=1 ;; drag) DRAG=1 ;; order) ORDER=1 ;; menu) MENU=1 ;; esac; done
HERE=$(cd "$(dirname "$0")" && pwd)
SHOTS=${SHOTS:-shots}
LOG=/tmp/$NAME
mkdir -p "$SHOTS" "$LOG"
fails=0
fail() { echo "FAIL [$NAME] $*" >&2; fails=$((fails + 1)); }
ok() { echo "ok   [$NAME] $*"; }
shot() { import -window root "$SHOTS/$NAME-$1.png" 2>/dev/null || true; }
script() {   # run a Plasma shell script, print what it prints
    dbus-send --session --print-reply=literal --dest=org.kde.plasmashell /PlasmaShell \
        org.kde.PlasmaShell.evaluateScript "string:$1" 2>&1
}
owner_pid() {
    dbus-send --session --print-reply=literal --dest=org.freedesktop.DBus / \
        org.freedesktop.DBus.GetConnectionUnixProcessID "string:$1" 2>/dev/null | awk '{ print $NF }'
}
wait_for() {   # seconds, command...
    t=$1; shift
    while [ "$t" -gt 0 ]; do "$@" >/dev/null 2>&1 && return 0; sleep 1; t=$((t - 1)); done
    return 1
}
shell_up() {
    dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.freedesktop.DBus.Peer.Ping
}
start_shell() {   # log file
    plasmashell --no-respawn >"$1" 2>&1 &
    shell=$!
    wait_for 60 shell_up || { fail "plasmashell didn't start"; tail -30 "$1"; exit 1; }
    sleep 10
}
plasma_windows() { xdotool search --onlyvisible --class plasmashell 2>/dev/null | sort; }

# English (United States) formats when the locale is there, as on a fresh VictoriOS
locale -a 2>/dev/null | grep -qix 'en_US.utf8' && export LANG=en_US.UTF-8
# as startplasma sets them
export XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_MENU_PREFIX=plasma- QT_QPA_PLATFORM=xcb
# where the tray icons are on the screen: the notification area logs it for tests
# and the Action Center its history's counts
export QT_LOGGING_RULES="org.victorios.notificationarea.debug=true;org.victorios.actioncenter.debug=true"

if [ "$DARK" = 1 ]; then
    plasma-apply-colorscheme BreezeDark >/dev/null 2>&1
    plasma-apply-desktoptheme breeze-dark >/dev/null 2>&1
fi

# the app database (a real session builds it at login), so notifications find their app
kbuildsycoca6 --noincremental >/dev/null 2>&1
kwin_x11 --replace >"$LOG/kwin.log" 2>&1 &
sleep 3

# Plasma's default panel out, the layout in; then plasmashell again, as at the next login
# (a removed panel lingers until then, so it can be brought back)
start_shell "$LOG/plasmashell-first.log"
script "panels().forEach(function (p) { p.remove(); }); loadTemplate('org.victorios.taskbar.$LAYOUT');" >"$LOG/load.txt"
sleep 5
kill "$shell"; wait "$shell" 2>/dev/null
start_shell "$LOG/plasmashell.log"

widgets=$(script "var w = panels()[0].widgets(); var out = []; for (var i = 0; i < w.length; ++i) out.push(w[i].type); print(out.join(' '));")
echo "panel:$widgets"
for w in org.victorios.clock org.victorios.notificationarea org.victorios.actioncenter; do
    case " $widgets " in *" $w "*) ;; *) fail "the panel lacks $w" ;; esac
done
for w in org.kde.plasma.systemtray org.kde.plasma.digitalclock org.kde.plasma.notifications; do
    case " $widgets " in *" $w "*) fail "the panel still has Plasma's $w" ;; esac
done
shot panel

# where things are: the panel window, and the icons as the notification area reports them
panel=$(plasma_windows | while read -r w; do
    eval "$(xdotool getwindowgeometry --shell "$w")"
    [ "$HEIGHT" -lt 80 ] && [ "$WIDTH" -gt 600 ] && echo "$w"; done | head -1)
[ -n "$panel" ] || { fail "no panel window"; exit 1; }
eval "$(xdotool getwindowgeometry --shell "$panel")"
PX=$X; PY=$Y; PW=$WIDTH; PH=$HEIGHT; MIDY=$((PY + PH / 2))
geometry() { grep "geometry $1 " "$LOG/plasmashell.log" | tail -1 | awk '{ print $(NF-3), $(NF-2), $(NF-1), $NF }'; }
center() { set -- $(geometry "$1"); [ $# = 4 ] && echo "$(($1 + $3 / 2)) $(($2 + $4 / 2))"; }
trayright=$(grep "geometry \(visible:\|expander\)" "$LOG/plasmashell.log" | awk '{ print $(NF-3) + $(NF-1) }' | sort -n | tail -1)
echo "panel ${PW}x$PH at $PX,$PY; the notification area ends at x=${trayright:-?}"
[ -n "$trayright" ] || { fail "the notification area didn't report where it is"; trayright=$((PX + PW - 200)); }
# after the notification area: the clock, then the Action Center (Windows 10, 11); the Action
# Center's tray icon, then the clock (Windows 7)
case $LAYOUT in
windows7|windows9*) acx=$((trayright + 14)); clockx=$((trayright + 60)) ;;
*) clockx=$((trayright + 30)); acx=$((PX + PW - 30)) ;;
esac

# the notification server: plasmashell, through the Action Center
pid=$(owner_pid org.freedesktop.Notifications)
[ "$pid" = "$shell" ] && ok "plasmashell owns org.freedesktop.Notifications" \
    || fail "org.freedesktop.Notifications is owned by pid '$pid', not plasmashell ($shell)"

# a toast: one new window, at the bottom right above the taskbar
before=$(plasma_windows)
# (from an app with a desktop file: Plasma keeps no history for "other applications" by default)
notify-send -a "Info Center" -h string:desktop-entry:org.kde.kinfocenter -i dialog-information \
    "Toast from the session test" "The Action Center keeps it in its history."
sleep 2
new=$(plasma_windows | grep -vxF "$before" | grep . || true)
count=$(printf '%s' "$new" | grep -c . || true)
if [ "$count" = 1 ]; then
    eval "$(xdotool getwindowgeometry --shell "$new")"
    if [ $((X + WIDTH)) -gt $((PX + PW - 60)) ] && [ $((Y + HEIGHT)) -le "$PY" ] && [ $((Y + HEIGHT)) -gt $((PY - 60)) ]; then
        ok "one popup, at the bottom right above the taskbar (${WIDTH}x$HEIGHT at $X,$Y)"
    else
        fail "the popup isn't at the bottom right above the taskbar (${WIDTH}x$HEIGHT at $X,$Y)"
    fi
else
    fail "expected one notification popup, got $count"
fi
shot toast
sleep 6   # the toast times out and stays in the history
grep -q "history 1 unread 1" "$LOG/plasmashell.log" && ok "the notification is in the Action Center's history, unread" \
    || fail "the Action Center's history didn't get the notification"
shot toast-gone

# the clock's flyout
xdotool mousemove "$clockx" "$MIDY" click 1; sleep 2
shot clock
xdotool key Escape; sleep 1

# the hidden icons
if set -- $(center expander) && [ $# = 2 ]; then
    xdotool mousemove "$1" "$2" click 1; sleep 2
    shot hidden-icons
    xdotool key Escape; sleep 1
else
    echo "(no hidden icons)"
fi

# an icon's own popup (the last icon on show: network or volume, say)
last=$(grep "geometry visible:" "$LOG/plasmashell.log" | tail -1 | awk '{ print $3 }')
if [ -n "$last" ] && set -- $(center "$last") && [ $# = 2 ]; then
    before=$(plasma_windows)
    xdotool mousemove "$1" "$2" click 1; sleep 2
    # a new window taller than a tooltip
    popup=$(plasma_windows | grep -vxF "$before" | while read -r w; do
        eval "$(xdotool getwindowgeometry --shell "$w")"; [ "$HEIGHT" -gt 150 ] && echo "$w"; done)
    [ -n "$popup" ] && ok "a click on ${last#visible:} opens its popup" || fail "a click on ${last#visible:} opened nothing"
    shot tray-popup
    xdotool mousemove 640 300 click 1; sleep 1
fi

# the Action Center, with the notification in its history
xdotool mousemove "$acx" "$MIDY" click 1; sleep 3
shot actioncenter
grep -q "history 1 unread 0" "$LOG/plasmashell.log" && ok "opening the Action Center marks it read" \
    || fail "the notification is still unread after opening the Action Center"
xdotool key Escape; sleep 1

# Focus assist (Do not disturb): a middle click on the Action Center button, as in Plasma;
# the server reports it (org.freedesktop.Notifications Inhibited) and the button shows a moon
inhibited() {
    dbus-send --session --print-reply=literal --dest=org.freedesktop.Notifications /org/freedesktop/Notifications \
        org.freedesktop.DBus.Properties.Get string:org.freedesktop.Notifications string:Inhibited 2>/dev/null | awk '{ print $NF }'
}
xdotool mousemove "$acx" "$MIDY" click 2 mousemove 640 300; sleep 2
[ "$(inhibited)" = true ] && ok "Focus assist on (notifications inhibited)" || fail "Focus assist didn't turn on ($(inhibited))"
shot focus-assist
xdotool mousemove "$acx" "$MIDY" click 2; sleep 2
[ "$(inhibited)" = false ] && ok "Focus assist off again" || fail "Focus assist didn't turn off ($(inhibited))"
xdotool mousemove 640 300; sleep 1

[ "$DRAG" = 1 ] && . "$HERE/drag-test.sh"
[ "$ORDER" = 1 ] && . "$HERE/order-test.sh"
[ "$MENU" = 1 ] && . "$HERE/menu-test.sh"

# QML errors from our applets in the session
if grep -E "org[./]victorios[^ ]*\.(qml|js)" "$LOG/plasmashell.log" \
        | grep -Eiq "error|is not a type|is not defined|cannot assign|unavailable|non-existent|failed|undefined|cannot read"; then
    grep -E "org[./]victorios[^ ]*\.(qml|js)" "$LOG/plasmashell.log" | head -20
    fail "QML errors in the session"
fi

kill "$shell" 2>/dev/null; wait "$shell" 2>/dev/null
exit "$fails"
