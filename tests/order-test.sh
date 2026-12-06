# The taskbar remembers where each program's button goes; sourced by tests/session-test.sh
# (which has the session, fail/ok, shot and script). Two programs, A (xeyes) and B (xlogo),
# open in that order; B's button dragged in front of A's stays there when B is closed and
# opened again. With "Remember where each program's button goes" off, B opens at the end again.
# Buttons are found by where the taskbar tells each window its button is (_NET_WM_ICON_GEOMETRY).
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc
# two different programs (two windows of one program share a button)
prog() { if [ "$1" = A ]; then echo xeyes; else echo xlogo; fi; }
class() { if [ "$1" = A ]; then echo XEyes; else echo XLogo; fi; }

open_app() {   # A | B: open it and wait for its button
    "$(prog "$1")" >/dev/null 2>&1 &
    eval "pid_$1=\$!"
    sleep 4
}
close_app() { eval "kill \$pid_$1" 2>/dev/null; sleep 3; }
button_x() {   # A | B: the middle of its button, from the window's icon geometry
    w=$(xdotool search --class "^$(class "$1")\$" 2>/dev/null | head -1)
    [ -n "$w" ] || return 1
    xprop -id "$w" _NET_WM_ICON_GEOMETRY 2>/dev/null \
        | sed -n 's/.*= *\([0-9]*\), *\([0-9]*\), *\([0-9]*\), *\([0-9]*\).*/\1 \2 \3 \4/p' \
        | awk '{ print $1 + int($3 / 2), $2 + int($4 / 2) }'
}
order() {   # "AB" or "BA": which button is first
    # shellcheck disable=SC2046
    set -- $(button_x A) $(button_x B)
    [ $# = 4 ] || { echo "?"; return; }
    if [ "$1" -lt "$3" ]; then echo AB; elif [ "$1" -gt "$3" ]; then echo BA; else echo "same button"; fi
}
saved_order() { grep "^taskOrder=" "$CONFIG" | tail -1; }
drag() {   # x1 y1 x2 y2
    xdotool mousemove "$1" "$2" mousedown 1
    sleep 0.3
    i=1
    while [ "$i" -le 10 ]; do
        xdotool mousemove $(($1 + ($3 - $1) * i / 10)) $(($2 + ($4 - $2) * i / 10))
        sleep 0.15
        i=$((i + 1))
    done
    sleep 0.5
    xdotool mouseup 1
    sleep 2
}
set_option() {   # true | false
    script "panels().forEach(function (p) { p.widgets().forEach(function (w) { if (w.type == 'org.victorios.taskbar') { w.currentConfigGroup = ['General']; w.writeConfig('rememberTaskOrder', $1); } }); });" >/dev/null
    sleep 1
}

open_app A
open_app B
[ "$(order)" = AB ] || fail "order: A and B didn't open in order ($(order); A at $(button_x A), B at $(button_x B))"
# shellcheck disable=SC2046
set -- $(button_x B) $(button_x A)
if [ $# = 4 ]; then
    drag "$1" "$2" "$(($3 - 8))" "$4"
    shot order-dragged
    if [ "$(order)" = BA ]; then ok "order: B dragged in front of A"; else fail "order: the drag didn't move B in front of A ($(order))"; fi
    if saved_order | grep -qi "xlogo.*xeyes"; then ok "order: saved ($(saved_order))"; else fail "order: not saved ($(saved_order))"; fi
    close_app B
    open_app B
    shot order-reopened
    if [ "$(order)" = BA ]; then ok "order: B opened again in front of A"; else fail "order: B opened again at $(order)"; fi

    set_option false
    close_app B
    open_app B
    if [ "$(order)" = AB ]; then ok "order: with the option off, B opens at the end"; else fail "order: option off, still $(order)"; fi
    set_option true
else
    fail "order: no buttons for A and B (A: $(button_x A), B: $(button_x B))"
fi
close_app A
close_app B
