#!/bin/sh
# Build victorios-taskbar_<version>_amd64.deb: sh build-deb.sh [outdir]
# On Ubuntu 26.04 / Kubuntu with the build dependencies installed (see deps.txt):
#   apt-get install $(cat deps.txt)
# The plugin is built against the Plasma on the build machine and depends on that
# Plasma series (6.6.x on Kubuntu 26.04).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/dist}
VERSION=$(sed -n 's/^project(victorios-taskbar VERSION \([0-9.]*\)).*/\1/p' "$HERE/CMakeLists.txt")
BUILD=$(mktemp -d)
PKG=$(mktemp -d)
trap 'rm -rf "$BUILD" "$PKG"' EXIT

cmake -S "$HERE" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
    -DKDE_INSTALL_USE_QT_SYS_PATHS=ON -DBUILD_TESTING=OFF >/dev/null
cmake --build "$BUILD" -j "$(nproc)"
DESTDIR=$PKG cmake --install "$BUILD" >/dev/null
install -D -m 644 "$HERE/LICENSE" "$PKG/usr/share/doc/victorios-taskbar/copyright"

# library dependencies of the plugins, from dpkg-shlibdeps
sos=""
for p in taskbar actioncenter notificationarea; do
    so=$(find "$PKG" -name "org.victorios.$p.so" | head -1)
    [ -n "$so" ] || { echo "the $p plugin wasn't built" >&2; exit 1; }
    sos="$sos $so"
done
work=$(mktemp -d)
mkdir -p "$work/debian"
printf 'Source: victorios-taskbar\n\nPackage: victorios-taskbar\nArchitecture: any\n' > "$work/debian/control"
# shellcheck disable=SC2086
shlibs=$(cd "$work" && dpkg-shlibdeps -O $sos 2>/dev/null | sed -n 's/^shlibs:Depends=//p')
rm -rf "$work"
plasma=$(dpkg-query -W -f '${Version}' plasma-workspace-dev | sed 's/^\([0-9]*:[0-9]*\.[0-9]*\).*/\1/')
next=$(echo "$plasma" | awk -F'[:.]' '{ printf "%s:%s.%s", $1, $2, $3 + 1 }')
# the notification area uses Qt's private API, as Plasma's system tray does: that exact Qt
qtabi=$(dpkg-query -W -f '${Provides}\n' 2>/dev/null | grep -o 'qt6-base-private-abi (= [^)]*)' | head -1)

mkdir -p "$PKG/DEBIAN"
size=$(du -sk "$PKG/usr" | cut -f1)
cat > "$PKG/DEBIAN/control" <<EOF
Package: victorios-taskbar
Version: $VERSION
Architecture: amd64
Maintainer: VictoriOS contributors <noreply@victorios.invalid>
Section: kde
Priority: optional
Installed-Size: $size
Depends: ${shlibs:+$shlibs, }${qtabi:+$qtabi, }plasma-workspace (>= $plasma), plasma-workspace (<< $next), plasma-desktop (>= $plasma), plasma-desktop (<< $next), dbus-bin | dbus, qml6-module-qtquick-shapes, qml6-module-org-kde-quickcharts
Recommends: winnux-startmenu, network-manager, rfkill, spectacle
Description: VictoriOS taskbar for KDE Plasma
 A taskbar like Windows 10's for Plasma: the VictoriOS Taskbar (a fork of Plasma's
 task manager with Windows-style buttons, jump lists and Shift+right-click window
 menus), Start, search, Task View and Show desktop buttons, the notification area
 (a fork of Plasma's system tray), the clock with its calendar, the Action Center
 (a fork of Plasma's notifications: popups, history, Focus assist, quick actions),
 and Windows 10, 11 and 7 panel layouts.
EOF

mkdir -p "$OUT"
dpkg-deb --root-owner-group --build "$PKG" "$OUT/victorios-taskbar_${VERSION}_amd64.deb" >/dev/null
echo "built $OUT/victorios-taskbar_${VERSION}_amd64.deb"
