# Dragging notification area icons, sourced by tests/session-test.sh (which has the session,
# fail/ok, shot, geometry/center and the panel's place): an icon on the taskbar dragged onto
# the "^" is hidden; dragged back from the hidden icons onto the taskbar (before the first
# icon) it is shown there, first. Both are checked in the applet's saved config, and the order
# again after plasmashell restarts.
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc

drag() {   # x1 y1 x2 y2: press, move there in steps (so the drag starts and follows), release
    xdotool mousemove "$1" "$2" mousedown 1
    sleep 0.3
    i=1
    while [ "$i" -le 12 ]; do
        xdotool mousemove $(($1 + ($3 - $1) * i / 12)) $(($2 + ($4 - $2) * i / 12))
        sleep 0.15
        i=$((i + 1))
    done
    sleep 0.8   # the hidden icons open while an icon is held over the "^"
    xdotool mousemove "$3" "$4"
    sleep 0.3
    xdotool mouseup 1
    sleep 2
}
config_list() {   # key: its value in the notification area's config
    grep "^$1=" "$CONFIG" | tail -1 | cut -d= -f2-
}
has() { case ",$1," in *",$2,"*) return 0 ;; esac; return 1; }

icon=$(grep "geometry visible:" "$LOG/plasmashell.log" | tail -1 | awk '{ print $3 }' | sed 's/^visible://')
if [ -z "$icon" ] || ! set -- $(center expander) || [ $# != 2 ]; then
    fail "drag: no icon on the taskbar, or no \"^\" (hidden icons) to drag it to"
else
    ex=$1; ey=$2
    set -- $(center "visible:$icon"); ix=$1; iy=$2
    echo "drag: $icon ($ix,$iy) onto the \"^\" ($ex,$ey)"
    drag "$ix" "$iy" "$ex" "$ey"
    # (holding it over the "^" opened the hidden icons: a click on the desktop closes them)
    xdotool mousemove 640 300 click 1; sleep 1
    hidden=$(config_list hiddenItems)
    has "$hidden" "$icon" && ok "drag onto the \"^\": $icon hidden (hiddenItems=$hidden)" \
        || fail "drag onto the \"^\": $icon not in hiddenItems ($hidden)"
    shot drag-hidden

    # open the hidden icons, drag it from there to before the first icon on the taskbar
    set -- $(center expander); xdotool mousemove "$1" "$2" click 1; sleep 2
    set -- $(center "hidden:$icon")
    if [ $# != 2 ]; then
        fail "drag: $icon isn't among the hidden icons"
    else
        hx=$1; hy=$2
        # just after the "^": before the first icon
        set -- $(geometry expander); tx=$(($1 + $3 + 3))
        shot drag-flyout
        echo "drag: $icon from the hidden icons ($hx,$hy) to the taskbar ($tx,$MIDY)"
        drag "$hx" "$hy" "$tx" "$MIDY"
        xdotool mousemove 640 300 click 1; sleep 2
        shown=$(config_list shownItems); hidden=$(config_list hiddenItems); order=$(config_list itemOrder)
        has "$shown" "$icon" && ! has "$hidden" "$icon" && ok "drag onto the taskbar: $icon shown (shownItems=$shown)" \
            || fail "drag onto the taskbar: $icon not shown (shownItems=$shown, hiddenItems=$hidden)"
        [ "${order%%,*}" = "$icon" ] && ok "drag onto the taskbar: $icon first (itemOrder=$order)" \
            || fail "drag onto the taskbar: $icon isn't first in itemOrder ($order)"
        shot drag-shown

        # the order after a restart
        kill "$shell"; wait "$shell" 2>/dev/null
        start_shell "$LOG/plasmashell-again.log"
        # (the icons may be laid out a little after plasmashell answers)
        wait_for 30 grep -q "geometry visible:" "$LOG/plasmashell-again.log"
        firstid=$(grep "geometry visible:" "$LOG/plasmashell-again.log" | awk '{ print $(NF-3), $3 }' \
            | sort -n | head -1 | awk '{ print $2 }' | sed 's/^visible://')
        [ "$firstid" = "$icon" ] && ok "after a restart: $icon is still the first icon" \
            || fail "after a restart: the first icon is ${firstid:-?}, not $icon"
        LOG_AGAIN=1
    fi
fi
