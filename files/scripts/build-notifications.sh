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
tar -xJf "$source_tarball" -C "$workdir" "plasma-workspace-$version/applets/notifications"
applet="$workdir/plasma-workspace-$version/applets/notifications"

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
include(ECMQmlModule)
include(ECMQtDeclareLoggingCategory)
find_package(Qt6 REQUIRED COMPONENTS Quick Widgets DBus WaylandClient)
find_package(KF6 REQUIRED COMPONENTS ConfigWidgets CoreAddons GlobalAccel I18n KIO Notifications Service)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(LibNotificationManager REQUIRED)
find_package(PlasmaWaylandProtocols REQUIRED)
find_package(Wayland REQUIRED COMPONENTS Client)
add_definitions(-DQT_NO_URL_CAST_FROM_STRING)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin) # plasma_add_applet builds under it
add_subdirectory(notifications)
CMAKE
mv "$applet" "$workdir/notifications"

cmake -S "$workdir" -B "$workdir/build" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release \
  -DKDE_INSTALL_USE_QT_SYS_PATHS=ON -DBUILD_TESTING=OFF
cmake --build "$workdir/build" -j"$(nproc)"
plugin="$(find "$workdir/build" -name 'org.kde.plasma.notifications.so' -print -quit)"
target="$(rpm -ql plasma-workspace-libs | grep '/plasma/applets/org.kde.plasma.notifications.so$')"
install -m 755 -s "$plugin" "$target"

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
