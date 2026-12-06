#!/bin/sh
# Build and install victorios-taskbar in Ubuntu 26.04 with Plasma, then:
# - load each applet in a real Plasma (plasmawindowed) under KWin on a virtual display, with a
#   few windows open, and fail on any QML error from them;
# - run Plasma sessions (plasmashell) with each panel layout (tests/session-test.sh): the
#   notification server, a toast, the clock, the notification area and the Action Center, in
#   light and dark colors, and dragging tray icons (tests/drag-test.sh).
# Screenshots go to shots/.
#   docker run --rm -v "$PWD:/src" -w /src ubuntu:26.04 sh tests/ci-test.sh
set -eu
export DEBIAN_FRONTEND=noninteractive
step() { printf '\n== %s\n' "$*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
HERE=$(pwd)
APPLETS="org.victorios.taskbar org.victorios.startbutton org.victorios.search org.victorios.taskview
         org.victorios.showdesktop org.victorios.clock org.victorios.actioncenter org.victorios.notificationarea"

step "build"
apt-get update -qq >/dev/null
# shellcheck disable=SC2046
apt-get install -y -qq $(cat deps.txt) >/tmp/apt.log 2>&1 || { tail -20 /tmp/apt.log; fail "build deps"; }
sh build-deb.sh /tmp/dist >/tmp/build.log 2>&1 || { tail -40 /tmp/build.log; fail "build"; }

step "install with Plasma"
apt-get install -y -qq /tmp/dist/victorios-taskbar_*_amd64.deb plasma-workspace plasma-desktop kwin-x11 \
    xvfb xauth x11-apps x11-utils xterm xdotool imagemagick dbus-x11 libnotify-bin breeze-icon-theme fonts-noto-core locales \
    python3-gi gir1.2-gtk-3.0 \
    >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; fail "install"; }
locale-gen en_US.UTF-8 >/dev/null 2>&1 || true
for a in startbutton search taskview showdesktop clock; do
    [ -f "/usr/share/plasma/plasmoids/org.victorios.$a/metadata.json" ] || fail "applet $a missing"
done
for p in taskbar actioncenter notificationarea; do
    find /usr/lib -name "org.victorios.$p.so" | grep -q . || fail "$p plugin missing"
done
for h in arrange quick-actions; do
    [ -x "/usr/libexec/victorios-taskbar/$h" ] || fail "$h helper"
    sh -n "/usr/libexec/victorios-taskbar/$h" || fail "$h helper syntax"
done
status=$(/usr/libexec/victorios-taskbar/quick-actions status) || fail "quick-actions status"
for k in wifi bluetooth airplane nightlight brightness snip; do
    echo "$status" | grep -q "^$k=" || fail "quick-actions status lacks $k"
done
echo "quick actions here: $(echo "$status" | tr '\n' ' ')"

step "load each applet in Plasma (plasmawindowed, KWin on a virtual display)"
mkdir -p "$HERE/shots"
cat > /tmp/session.sh <<EOF
#!/bin/sh
# inside xvfb-run and a D-Bus session
kwin_x11 --replace >/tmp/kwin.log 2>&1 &
sleep 4
xclock -geometry 300x200+600+100 & xeyes -geometry 300x200+650+350 & xlogo -geometry 200x200+200+120 &
sleep 2
for applet in $(echo $APPLETS); do
    QT_QPA_PLATFORM=xcb plasmawindowed "\$applet" >"/tmp/\$applet.log" 2>&1 &
    pid=\$!
    sleep 8
    import -window root "/tmp/\$applet.png" 2>/dev/null || true
    kill "\$pid" 2>/dev/null || true
    wait "\$pid" 2>/dev/null || true
done
EOF
chmod +x /tmp/session.sh
xvfb-run -a -s "-screen 0 1280x720x24" dbus-run-session /tmp/session.sh || true
bad=0
for applet in $APPLETS; do
    log=/tmp/$applet.log
    # QML errors in our own files (Plasma itself may warn about other things in a bare session)
    if grep -E "org[./]victorios[^ ]*\.(qml|js)" "$log" | grep -Eiq "error|is not a type|is not defined|cannot assign|unavailable|non-existent|failed"; then
        echo "--- $applet"; grep -E "org[./]victorios" "$log" | head -20
        bad=1
    else
        echo "ok   $applet"
    fi
    [ -s "/tmp/$applet.png" ] && cp "/tmp/$applet.png" "$HERE/shots/$applet.png"
done
[ "$bad" = 0 ] || fail "QML errors in the applets"

step "drag and drop on the Start button"
xvfb-run -a -s "-screen 0 1280x720x24" dbus-run-session sh "$HERE/tests/startbutton-drop-test.sh" \
    | tee /tmp/startbutton-drop.out
grep -q "^ok   Start button" /tmp/startbutton-drop.out || fail "Start button drag and drop"
grep -q "TaskbarMenu" /tmp/org.victorios.taskbar.log && { grep TaskbarMenu /tmp/org.victorios.taskbar.log; fail "taskbar menu"; }

step "the layout templates"
for l in windows10 windows11 windows7 windows95 windows98; do
    f=/usr/share/plasma/layout-templates/org.victorios.taskbar.$l/contents/layout.js
    [ -f "$f" ] || fail "layout $l not installed"
    python3 -c "import json; json.load(open('/usr/share/plasma/layout-templates/org.victorios.taskbar.$l/metadata.json'))" \
        || fail "layout $l metadata"
    for w in org.victorios.startbutton org.victorios.taskbar org.victorios.notificationarea org.victorios.clock \
             org.victorios.actioncenter; do
        grep -q "\"$w\"" "$f" || fail "layout $l lacks $w"
    done
    case $l in
    windows9*)
        grep -q 'writeConfig("classic", true)' "$f" || fail "layout $l: not the classic Start button"
        grep -q 'writeConfig("showDate", false)' "$f" || fail "layout $l: the clock should show the time alone"
        grep -q '"org.victorios.showdesktop"' "$f" && fail "layout $l: Windows 9x had no Show desktop button" ;;
    *)
        grep -q '"org.victorios.showdesktop"' "$f" || fail "layout $l lacks org.victorios.showdesktop" ;;
    esac
    for w in org.kde.plasma.systemtray org.kde.plasma.digitalclock org.kde.plasma.notifications; do
        grep -q "\"$w\"" "$f" && fail "layout $l still has Plasma's $w"
    done
    # (Windows 95 had no Quick Launch: nothing pinned)
    [ "$l" = windows95 ] || grep -q 'applications:victorios-hub.desktop' "$f" || fail "layout $l doesn't pin the VictoriOS Hub"
done
for w in org.victorios.search org.victorios.taskview; do
    grep -q "\"$w\"" /usr/share/plasma/layout-templates/org.victorios.taskbar.windows10/contents/layout.js \
        || fail "the Windows 10 layout lacks $w"
done

step "Plasma sessions with each layout (plasmashell, KWin on a virtual display)"
bad=0
run_session() {   # layout name [dark] [drag]
    rm -rf "/tmp/home-$2"; mkdir -p "/tmp/home-$2"
    HOME=/tmp/home-$2 SHOTS="$HERE/shots" xvfb-run -a -s "-screen 0 1280x720x24" \
        dbus-run-session sh "$HERE/tests/session-test.sh" "$@" >/tmp/session-$2.log 2>&1 || bad=1
    grep -E "^(FAIL|ok|panel)" /tmp/session-$2.log || tail -20 /tmp/session-$2.log
}
run_session windows10 windows10 drag order menu
run_session windows10 windows10-dark dark
run_session windows11 windows11
run_session windows7 windows7
run_session windows98 windows98 order
[ "$bad" = 0 ] || fail "the Plasma sessions"

printf '\nALL OK\n'
