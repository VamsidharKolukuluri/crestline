#!/usr/bin/env bash
# Builds the Crestline Glass KWin effect (kwin-effects-glass) against the exact KWin installed here.
# KWin refuses effects built for any other version, so prebuilt packages break after Plasma updates;
# building during the image build keeps the two in lockstep.
# KEEP_BUILD_DEPS=1 leaves the compilers and -devel packages installed (handy on a dev machine).
set -euo pipefail

GLASS_REF="${GLASS_REF:-20261016-6.8.0-support}"
kwin_version="$(rpm -q --qf '%{VERSION}-%{RELEASE}' kwin)"
echo "==> Building glass effect ($GLASS_REF) for KWin $kwin_version"

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
# Package names, not versions: installing -devel packages can upgrade libraries the image already
# has (when the repos are ahead of the base image), and those must stay.
rpm -qa --qf '%{NAME}\n' | sort -u > "$workdir/before"

dnf install -y --setopt=install_weak_deps=False \
  "kwin-devel-$kwin_version" \
  cmake extra-cmake-modules gcc-c++ gettext \
  qt6-qtbase-devel qt6-qtbase-private-devel libplasma-devel libepoxy-devel wayland-devel libdrm-devel \
  kdecoration-devel kf6-kwindowsystem-devel kf6-knotifications-devel kf6-kio-devel kf6-kcrash-devel \
  kf6-ki18n-devel kf6-kguiaddons-devel kf6-kglobalaccel-devel kf6-kcmutils-devel kf6-kconfigwidgets-devel

mkdir "$workdir/source"
curl -fsSL "https://github.com/4v3ngR/kwin-effects-glass/archive/$GLASS_REF.tar.gz" \
  | tar -xz -C "$workdir/source" --strip-components=1

# Small Crestline patches to the glass effect, each checked to apply exactly once:
# - The menu bar is clear, like Tahoe's: no glass behind it. Plasma always asks for blur behind its
#   panels (an empty area means the whole panel), so the effect skips Plasma's panels; the menu bar is
#   the only one. The dock, menus and popups keep their glass.
# - Crestline Search gets glass without refraction: its corner glints read as glitches over text.
#   (It's a "dock" surface, so the dock's refraction settings would otherwise apply.)
# - Surfaces that fill their screen (App Grid, the login screen) get no rounded corners and no rim
#   highlight, which drew a frame around the screen. (KWin doesn't count a full-screen layer surface as
#   a full-screen window.)
python3 - "$workdir/source/src/blur.cpp" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
# Not App Grid, and not a surface covering exactly its screen.
framed = ('(w->window()->resourceClass() != QLatin1String("crestline-launchpad") && '
          '!(w->window()->resourceClass() == QLatin1String("crestline-dock") && !w->isDock()) && ' # the dock's own alert card
          'QRectF(effects->clientArea(FullScreenArea, w)) != QRectF(w->frameGeometry()))')
patches = [  # (exact text, replacement)
    ("    if (w->isDesktop()) {\n        return false;\n    }\n",
     "    if (w->isDesktop()) {\n        return false;\n    }\n"
     "\n    if (w->isDock() && w->window()->resourceClass() == QLatin1String(\"plasmashell\")) {\n"
     "        return false; // Crestline: the menu bar stays clear\n    }\n"
     "\n    if (w->window()->resourceClass() == QLatin1String(\"crestline-dock\") && !w->isDock()) {\n"
     "        return false; // Crestline: the dock's own alert card draws itself\n    }\n"),
    ("        (m_settings.refraction.excludeDocks && w->isDock()) ||\n",
     "        (m_settings.refraction.excludeDocks && w->isDock()) ||\n"
     "        w->window()->resourceClass() == QLatin1String(\"crestline-spotlight\") || // Crestline Search\n"
     "        (w->window()->resourceClass() == QLatin1String(\"crestline-dock\") && !w->isDock()) || // the dock's alert card\n"),
    ("    const bool roundWindowCorners = !w->isFullScreen() &&\n",
     "    const bool roundWindowCorners = !w->isFullScreen() &&\n"
     "        " + framed + " && // Crestline: Launchpad, login screen\n"),
    ("m_roundedOnscreenPass.rimSpecularLocation, m_settings.general.rimSpecular ? 1 : 0);",
     "m_roundedOnscreenPass.rimSpecularLocation, (m_settings.general.rimSpecular && " + framed + ") ? 1 : 0);"),
]
for old, new in patches:
    if src.count(old) != 1:
        sys.exit("build-glass.sh: patch anchor not found once in blur.cpp; update the patches for this GLASS_REF:\n" + old)
    src = src.replace(old, new)
open(path, "w").write(src)
PY

cmake -S "$workdir/source" -B "$workdir/build" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build "$workdir/build" -j"$(nproc)"
cmake --install "$workdir/build"

if [[ "${KEEP_BUILD_DEPS:-0}" != 1 ]]; then
  # Remove exactly the packages this script added, nothing else.
  rpm -qa --qf '%{NAME}\n' | sort -u > "$workdir/after"
  added="$(comm -13 "$workdir/before" "$workdir/after")"
  if [[ -n "$added" ]]; then
    # shellcheck disable=SC2086
    dnf remove -y --setopt=clean_requirements_on_remove=False $added
  fi
fi

echo "==> Glass effect installed"
