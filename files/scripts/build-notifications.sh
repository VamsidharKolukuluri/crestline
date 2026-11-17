#!/usr/bin/env bash
# Rebuilds Plasma's notifications applet with Crestline's banner layout, like macOS's: the icon large
# at the leading edge, the title and text beside it, no app-name header or divider. Only the applet is
# built, from the plasma-workspace source matching the installed version, and its plugin replaces the
# stock one.
# KEEP_BUILD_DEPS=1 leaves the compilers and -devel packages installed (handy on a dev machine).
set -euo pipefail

version="$(rpm -q --qf '%{VERSION}' plasma-workspace)"
echo "==> Building the notifications applet (plasma-workspace $version)"

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
# PLASMA_SOURCE=<tarball> uses a local copy of the source instead of downloading it.
source_tarball="${PLASMA_SOURCE:-$workdir/plasma-workspace.tar.xz}"
if [[ -z "${PLASMA_SOURCE:-}" ]] && ! curl -fsSL --retry 3 --connect-timeout 30 --max-time 600 -o "$source_tarball" \
    "https://download.kde.org/stable/plasma/$version/plasma-workspace-$version.tar.xz"; then
  echo "WARNING: couldn't download plasma-workspace $version; keeping KDE's notification banner." >&2
  rm -rf /usr/share/crestline/notifications
  exit 0
fi
tar -xJf "$source_tarball" -C "$workdir" "plasma-workspace-$version/applets/notifications" \
  "plasma-workspace-$version/applets/appmenu" "plasma-workspace-$version/libdbusmenuqt"
applet="$workdir/plasma-workspace-$version/applets/notifications"
appmenu="$workdir/plasma-workspace-$version/applets/appmenu"

# Crestline: banner titles Semibold, the kit's Bold one step lighter for Inter (the applet's
# Summary heading is Bold through Kirigami's level 4).
if grep -q "^    level: 4$" "$applet/components/Summary.qml"; then
  sed -i "s|^    level: 4$|    level: 4\n    font.weight: Font.DemiBold // Crestline: Semibold, the kit's Bold one step lighter for Inter|" "$applet/components/Summary.qml"
else
  echo "WARNING: notifications' Summary.qml changed; banner titles keep Kirigami's weight. Update build-notifications.sh." >&2
fi

# The menu bar's menu titles are Semibold in the macOS 27 kit (the app name is bolder still, which
# Crestline's own app-name widget draws). Plasma's app-menu applet sets them in the plain font, and
# its QML is compiled into the plugin, so it's rebuilt here with the weight changed. Padding and the
# open-title pill come from the Crestline Plasma style's widgets/menubaritem.svg (install-themes.sh).
appmenu_sha256=b908642ed13fae5b7f23b05f7e23d5d22d9551f84cf1a948eb6f8f378b79693c # qml/MenuDelegate.qml, 6.8.2
build_appmenu=1
if ! echo "$appmenu_sha256  $appmenu/qml/MenuDelegate.qml" | sha256sum --check --status; then
  echo "WARNING: plasma-workspace $version changed appmenu/qml/MenuDelegate.qml; keeping KDE's menu-bar titles." \
    "Update the patch and appmenu_sha256 in build-notifications.sh." >&2
  build_appmenu=0
else
  python3 - "$appmenu/qml/MenuDelegate.qml" <<'PY2'
import sys
path = sys.argv[1]
src = open(path).read()
old = """    contentItem: PC3.Label {
        text: controlRoot.Kirigami.MnemonicData.richTextLabel
"""
new = """    contentItem: PC3.Label {
        font.weight: Font.Medium // Crestline: menu titles one step lighter than the kit's Semibold (Inter renders heavier than SF Pro)
        text: controlRoot.Kirigami.MnemonicData.richTextLabel
"""
if src.count(old) != 1:
    sys.exit("build-notifications.sh: appmenu label anchor not found once")
src = src.replace(old, new)
# The open title's pill reaches 9px past the title on each side, as macOS 26's does (measured
# from a real menu bar: the pill is the title plus 18px, while titles sit 18px apart).
old = """        imagePath: "widgets/menubaritem"
"""
new = """        imagePath: "widgets/menubaritem"
        // Crestline: the open title's pill reaches 9px past the title on each side, as macOS 26's
        anchors.fill: parent
        anchors.leftMargin: controlRoot.menuState === MenuDelegate.State.Rest ? 0 : -9
        anchors.rightMargin: controlRoot.menuState === MenuDelegate.State.Rest ? 0 : -9
"""
if src.count(old) != 1:
    sys.exit("build-notifications.sh: appmenu background anchor not found once")
src = src.replace(old, new)
# A title keeps its colour under the pointer and while its menu is open, as on macOS (the pill
# marks the open one). Plasma turns it to the highlighted-text colour, and since the open menu
# grabs the pointer the hover never clears: a white title left on the bar after the menu closes.
old = """        color: controlRoot.menuState === MenuDelegate.State.Rest ? Kirigami.Theme.textColor : Kirigami.Theme.highlightedTextColor
"""
new = """        color: Kirigami.Theme.textColor // Crestline: no colour change on hover or open, as on macOS
"""
if src.count(old) != 1:
    sys.exit("build-notifications.sh: appmenu label colour anchor not found once")
open(path, "w").write(src.replace(old, new))
PY2
fi

# Crestline's banner layout (files/system/usr/share/crestline/notifications/DelegatePopup.qml)
# replaces the popup delegate. It was written against this exact upstream file. When a Plasma update
# changes that file, the stock banner stays (a warning in the build log says to update Crestline's
# copy) rather than holding back the whole image.
crestline_qml=/usr/share/crestline/notifications
upstream_sha256=8cc09fa70787f5803e8df3122045b0c2621a839f36e5ca4e81fa8634ae65cfed # 6.8.2
if ! echo "$upstream_sha256  $applet/delegates/DelegatePopup.qml" | sha256sum --check --status; then
  echo "WARNING: plasma-workspace $version changed delegates/DelegatePopup.qml; keeping KDE's banner." \
    "Update $crestline_qml/DelegatePopup.qml and upstream_sha256 in build-notifications.sh." >&2
  rm -rf "$crestline_qml"
  exit 0
fi
cp "$crestline_qml/DelegatePopup.qml" "$applet/delegates/DelegatePopup.qml"

# Package names, not versions: installing -devel packages can upgrade libraries the image already
# has (when the repos are ahead of the base image), and those must stay.
rpm -qa --qf '%{NAME}\n' | sort -u > "$workdir/before"

dnf install -y --setopt=install_weak_deps=False \
  cmake extra-cmake-modules gcc-c++ gettext \
  plasma-workspace-devel libplasma-devel plasma-wayland-protocols-devel wayland-devel \
  "cmake(Qt6Quick)" "cmake(Qt6WaylandClient)" "cmake(Qt6Widgets)" "cmake(Qt6DBus)" \
  "cmake(KF6ConfigWidgets)" "cmake(KF6CoreAddons)" "cmake(KF6GlobalAccel)" "cmake(KF6I18n)" \
  "cmake(KF6KIO)" "cmake(KF6Notifications)" "cmake(KF6Service)" "cmake(KF6Config)" "cmake(KF6ItemModels)"

# Just enough of plasma-workspace's top-level CMake for this one directory.
cat > "$workdir/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(crestline-notifications)
set(QT_MAJOR_VERSION 6)
find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs6)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
set(CMAKE_CXX_STANDARD 23) # as plasma-workspace's own build (the app-menu model uses std::ranges)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
include(ECMQmlModule)
include(ECMQtDeclareLoggingCategory)
find_package(Qt6 REQUIRED COMPONENTS Quick Widgets DBus WaylandClient)
find_package(KF6 REQUIRED COMPONENTS ConfigWidgets CoreAddons GlobalAccel I18n KIO Notifications Service WindowSystem)
find_package(LibTaskManager REQUIRED) # the menu-bar titles applet
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(LibNotificationManager REQUIRED)
find_package(PlasmaWaylandProtocols REQUIRED)
find_package(Wayland REQUIRED COMPONENTS Client)
add_definitions(-DQT_NO_URL_CAST_FROM_STRING)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin) # plasma_add_applet builds under it
add_subdirectory(notifications)
if(EXISTS ${CMAKE_SOURCE_DIR}/appmenu)
    # The applet's private D-Bus menu library, as plasma-workspace builds it (static, no tests).
    include_directories(${CMAKE_SOURCE_DIR}/libdbusmenuqt ${CMAKE_BINARY_DIR}/libdbusmenuqt)
    add_subdirectory(libdbusmenuqt)
    add_subdirectory(appmenu)
endif()
CMAKE
mv "$applet" "$workdir/notifications"
if [[ "$build_appmenu" == 1 ]]; then
  mv "$appmenu" "$workdir/appmenu"
  mv "$workdir/plasma-workspace-$version/libdbusmenuqt" "$workdir/libdbusmenuqt"
  # plasma-workspace's own build gets <ranges> through a precompiled header this wrapper lacks.
  sed -i '0,/^#include <algorithm>$/s//#include <algorithm>\n#include <ranges>/' "$workdir/appmenu/appmenumodel.cpp"
  sed -i '/^add_subdirectory(test)$/d' "$workdir/libdbusmenuqt/CMakeLists.txt"
  sed -i '/^add_test(/,/^)$/d; /^set_tests_properties(/,/^)$/d' "$workdir/appmenu/CMakeLists.txt"
fi

cmake -S "$workdir" -B "$workdir/build" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release \
  -DKDE_INSTALL_USE_QT_SYS_PATHS=ON -DBUILD_TESTING=OFF
cmake --build "$workdir/build" -j"$(nproc)"
plugin="$(find "$workdir/build" -name 'org.kde.plasma.notifications.so' -print -quit)"
target="$(rpm -ql plasma-workspace-libs | grep '/plasma/applets/org.kde.plasma.notifications.so$')"
install -m 755 -s "$plugin" "$target"
if [[ "$build_appmenu" == 1 ]]; then
  plugin="$(find "$workdir/build" -name 'org.kde.plasma.appmenu.so' -print -quit)"
  target="$(rpm -ql plasma-workspace-libs | grep '/plasma/applets/org.kde.plasma.appmenu.so$')"
  install -m 755 -s "$plugin" "$target"
  echo "==> Menu-bar titles applet installed"
fi

if [[ "${KEEP_BUILD_DEPS:-0}" != 1 ]]; then
  # Remove exactly the packages this script added, nothing else.
  rpm -qa --qf '%{NAME}\n' | sort -u > "$workdir/after"
  added="$(comm -13 "$workdir/before" "$workdir/after")"
  if [[ -n "$added" ]]; then
    # shellcheck disable=SC2086
    dnf remove -y --setopt=clean_requirements_on_remove=False $added
  fi
fi

rm -rf "$crestline_qml" # only needed for the build

echo "==> Notifications applet installed"
