#!/usr/bin/env bash
# Builds Crestline's own apps from /usr/src (put there by the files module) and installs them:
# Crestline Dock, Launchpad, Search and About This Computer. One install/remove cycle of build tools for all of them.
# KEEP_BUILD_DEPS=1 leaves the compilers and -devel packages installed (handy on a dev machine).
set -euo pipefail

apps=(crestline-dock crestline-launchpad crestline-spotlight crestline-about)

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
# Package names, not versions: installing -devel packages can upgrade libraries the image already
# has (when the repos are ahead of the base image), and those must stay.
rpm -qa --qf '%{NAME}\n' | sort -u > "$workdir/before"

dnf install -y --setopt=install_weak_deps=False \
  cmake gcc-c++ extra-cmake-modules \
  qt6-qtbase-devel qt6-qtdeclarative-devel layer-shell-qt-devel \
  kf6-kwindowsystem-devel kf6-kservice-devel kf6-kio-devel kf6-krunner-devel kf6-kiconthemes-devel

for app in "${apps[@]}"; do
  echo "==> Building $app"
  cmake -S "/usr/src/$app" -B "$workdir/build-$app" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
  cmake --build "$workdir/build-$app" -j"$(nproc)"
  cmake --install "$workdir/build-$app"
done

if [[ "${KEEP_BUILD_DEPS:-0}" != 1 ]]; then
  # Remove exactly the packages this script added, nothing else.
  rpm -qa --qf '%{NAME}\n' | sort -u > "$workdir/after"
  added="$(comm -13 "$workdir/before" "$workdir/after")"
  if [[ -n "$added" ]]; then
    # shellcheck disable=SC2086
    dnf remove -y --setopt=clean_requirements_on_remove=False $added
  fi
fi

echo "==> Crestline apps installed"
