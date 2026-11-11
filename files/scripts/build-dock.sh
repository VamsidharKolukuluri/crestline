#!/usr/bin/env bash
# Builds Crestline Dock from /usr/src/crestline-dock (put there by the files module) and installs it.
# KEEP_BUILD_DEPS=1 leaves the compilers and -devel packages installed (handy on a dev machine).
set -euo pipefail

src=/usr/src/crestline-dock
echo "==> Building Crestline Dock"

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
rpm -qa | sort > "$workdir/before"

dnf install -y --setopt=install_weak_deps=False \
  cmake gcc-c++ extra-cmake-modules \
  qt6-qtbase-devel qt6-qtdeclarative-devel layer-shell-qt-devel kf6-kwindowsystem-devel

cmake -S "$src" -B "$workdir/build" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build "$workdir/build" -j"$(nproc)"
cmake --install "$workdir/build"

if [[ "${KEEP_BUILD_DEPS:-0}" != 1 ]]; then
  # Remove exactly what this script installed, nothing else.
  rpm -qa | sort > "$workdir/after"
  added="$(comm -13 "$workdir/before" "$workdir/after")"
  if [[ -n "$added" ]]; then
    # shellcheck disable=SC2086
    dnf remove -y --setopt=clean_requirements_on_remove=False $added
  fi
fi

echo "==> Crestline Dock installed"
