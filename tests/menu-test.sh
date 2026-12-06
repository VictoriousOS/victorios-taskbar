# The taskbar menu (right-click on an empty part of the taskbar), sourced by tests/session-test.sh
# (which has the session, fail/ok, shot, plasma_windows and the panel's middle, MIDY): its
# first item, Search, opens a submenu (Hidden, Show search icon, Show search box) as on Windows 10.
new_window() {   # the windows in $2 that aren't in $1, the first one
    echo "$2" | while read -r w; do
        echo "$1" | grep -qx "$w" || { echo "$w"; break; }
    done
}
before=$(plasma_windows)
xdotool mousemove 640 "$MIDY" click 3
sleep 2
menu_win=$(new_window "$before" "$(plasma_windows)")
if [ -z "$menu_win" ]; then
    fail "menu: no taskbar menu on a right-click"
else
    eval "$(xdotool getwindowgeometry --shell "$menu_win")"
    with_menu=$(plasma_windows)
    xdotool mousemove $((X + WIDTH / 2)) $((Y + 14))     # the first item: Search
    sleep 2
    shot taskbar-menu-search
    sub=$(new_window "$with_menu" "$(plasma_windows)")
    [ -n "$sub" ] && ok "menu: Search opens a submenu" || fail "menu: Search has no submenu"
fi
xdotool key Escape; sleep 0.5; xdotool key Escape; sleep 1
