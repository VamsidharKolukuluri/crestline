#!/usr/bin/env bash
# Builds Crestline's own apps from /usr/src (put there by the files module) and installs them:
# Crestline Dock and Crestline Launchpad. One install/remove cycle of build tools for both.
# KEEP_BUILD_DEPS=1 leaves the compilers and -devel packages installed (handy on a dev machine).
set -euo pipefail

apps=(crestline-dock crestline-launchpad)

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
rpm -qa | sort > "$workdir/before"

dnf install -y --setopt=install_weak_deps=False \
  cmake gcc-c++ extra-cmake-modules \
  qt6-qtbase-devel qt6-qtdeclarative-devel layer-shell-qt-devel \
  kf6-kwindowsystem-devel kf6-kservice-devel kf6-kio-devel

for app in "${apps[@]}"; do
  echo "==> Building $app"
  cmake -S "/usr/src/$app" -B "$workdir/build-$app" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
  cmake --build "$workdir/build-$app" -j"$(nproc)"
  cmake --install "$workdir/build-$app"
done

if [[ "${KEEP_BUILD_DEPS:-0}" != 1 ]]; then
  # Remove exactly what this script installed, nothing else.
  rpm -qa | sort > "$workdir/after"
  added="$(comm -13 "$workdir/before" "$workdir/after")"
  if [[ -n "$added" ]]; then
    # shellcheck disable=SC2086
    dnf remove -y --setopt=clean_requirements_on_remove=False $added
  fi
fi

echo "==> Crestline apps installed"
