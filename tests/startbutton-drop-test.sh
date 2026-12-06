#!/bin/sh
# The Start button takes drags (inside xvfb-run and a D-Bus session; run by tests/ci-test.sh):
# a file from another program held over the button opens the Start menu
# (winnux-startmenu --show --anchor ...), and dropped there is pinned to it
# (winnux-startmenu --pin URL). A stand-in winnux-startmenu records how it was called; the
# file's name has a space and a quote, which must reach it intact.
set -u
fail() { echo "FAIL: startbutton drop: $*"; exit 1; }
CALLS=/tmp/startmenu.calls
mkdir -p /tmp/fakebin
cat > /tmp/fakebin/winnux-startmenu <<'EOF'
#!/bin/sh
for a in "$@"; do printf '[%s]' "$a"; done >> /tmp/startmenu.calls
echo >> /tmp/startmenu.calls
EOF
chmod +x /tmp/fakebin/winnux-startmenu
: > "$CALLS"
FILE="/tmp/drop me's.txt"
echo x > "$FILE"

cat > /tmp/drag-source.py <<'EOF'
import sys
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, Gio, GLib, Gtk
w = Gtk.Window(title="drag-source")
w.set_default_size(200, 150)
w.move(700, 300)
box = Gtk.EventBox()
box.add(Gtk.Label(label="drag me"))
w.add(box)
box.drag_source_set(Gdk.ModifierType.BUTTON1_MASK, [Gtk.TargetEntry.new("text/uri-list", 0, 0)],
                    Gdk.DragAction.COPY | Gdk.DragAction.MOVE)
box.connect("drag-data-get", lambda _w, ctx, data, i, t: data.set_uris([Gio.File.new_for_path(sys.argv[1]).get_uri()]))
box.connect("drag-begin", lambda *_: print("drag started", flush=True))
box.connect("drag-data-delete", lambda *_: print("deleted", flush=True))
w.connect("destroy", Gtk.main_quit)
w.show_all()


def where():
    # where the window manager put it (the label's middle, on the screen)
    _ok, x, y = box.get_window().get_origin()
    a = box.get_allocation()
    with open("/tmp/drag-source.pos", "w") as f:
        print(x + a.width // 2, y + a.height // 2, file=f)
    return False


GLib.timeout_add(2500, where)
Gtk.main()
EOF

kwin_x11 --replace >/tmp/kwin-drop.log 2>&1 &
sleep 4
PATH=/tmp/fakebin:$PATH QT_QPA_PLATFORM=xcb plasmawindowed org.victorios.startbutton >/tmp/startbutton-drop.log 2>&1 &
pw=$!
python3 /tmp/drag-source.py "$FILE" >/tmp/drag-source.log 2>&1 &
src=$!
sleep 8

# the Start button's window, and the drag source's
win=$(xdotool search --pid "$pw" 2>/dev/null | while read -r w; do
    eval "$(xdotool getwindowgeometry --shell "$w")"
    [ "$WIDTH" -gt 20 ] && [ "$HEIGHT" -gt 20 ] && { echo "$w"; break; }
done)
[ -n "$win" ] || fail "no Start button window"
# clear of the drag source (KWin may have put it under that window)
xdotool windowmove "$win" 80 80
sleep 1
eval "$(xdotool getwindowgeometry --shell "$win")"
bx=$((X + WIDTH / 2)); by=$((Y + HEIGHT / 2))
[ -s /tmp/drag-source.pos ] || fail "no drag source window"
read -r sx sy < /tmp/drag-source.pos
echo "button at $bx,$by; source at $sx,$sy"

xdotool mousemove "$sx" "$sy" mousedown 1
sleep 0.3
i=1
while [ "$i" -le 12 ]; do
    xdotool mousemove $((sx + (bx - sx) * i / 12)) $((sy + (by - sy) * i / 12))
    sleep 0.1
    i=$((i + 1))
done
xdotool mousemove $((bx + 1)) "$by"
sleep 1.5          # resting on the button opens the menu (after half a second)
xdotool mouseup 1
sleep 2
kill "$pw" "$src" 2>/dev/null
kill %1 2>/dev/null

echo "calls:"; cat "$CALLS"
echo "source:"; cat /tmp/drag-source.log
grep -q '^\[--show\]\[--anchor\]\[{"x":' "$CALLS" || fail "resting on the button didn't open the Start menu"
grep -Eq "^\[--pin\]\[file:///tmp/drop( |%20)me('|%27)s.txt\]$" "$CALLS" || fail "the dropped file wasn't pinned (or its name was mangled)"
grep -q deleted /tmp/drag-source.log && fail "the dropped file was moved"
if grep -E "org[./]victorios[^ ]*\.(qml|js)" /tmp/startbutton-drop.log | grep -Eiq "error|is not|cannot|failed"; then
    grep -E "org[./]victorios" /tmp/startbutton-drop.log | head; fail "QML errors"
fi
echo "ok   Start button: a drag opens the Start menu, a drop pins"
