#!/usr/bin/env bash
# Builds Klassy (window decoration and application style, a Breeze fork) against this system's
# Plasma and installs it. Crestline uses it for macOS-style windows: traffic-light buttons, a title bar
# that merges with the toolbar, soft shadows; and it follows light/dark like Breeze.
# KEEP_BUILD_DEPS=1 leaves the compilers and -devel packages installed (handy on a dev machine).
set -euo pipefail

KLASSY_REF="${KLASSY_REF:-v6.7.3}"  # for Plasma 6.6.1+
echo "==> Building Klassy ($KLASSY_REF)"

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
# Package names, not versions: installing -devel packages can upgrade libraries the image already
# has (when the repos are ahead of the base image), and those must stay.
rpm -qa --qf '%{NAME}\n' | sort -u > "$workdir/before"

dnf install -y --setopt=install_weak_deps=False \
  cmake extra-cmake-modules gcc-c++ gettext \
  "cmake(KDecoration3)" "cmake(KF6ColorScheme)" "cmake(KF6Config)" "cmake(KF6CoreAddons)" \
  "cmake(KF6FrameworkIntegration)" "cmake(KF6GuiAddons)" "cmake(KF6I18n)" "cmake(KF6KCMUtils)" \
  "cmake(KF6WindowSystem)" "cmake(KF6IconThemes)" "cmake(KF6Kirigami)" \
  "cmake(Qt6Core)" "cmake(Qt6DBus)" "cmake(Qt6Quick)" "cmake(Qt6Svg)" "cmake(Qt6Widgets)" "cmake(Qt6Xml)"

mkdir "$workdir/source"
curl -fsSL "https://github.com/paulmcauley/klassy/archive/refs/tags/$KLASSY_REF.tar.gz" \
  | tar -xz -C "$workdir/source" --strip-components=1

# Crestline patch, checked to apply exactly: titles show the document or place, not the app, as on
# macOS ("Home", not "Home — Dolphin"). KDE apps and Firefox end captions with " — <app name>"; the
# last such segment is dropped when it's short and something is left. Captions are unchanged otherwise.
python3 - "$workdir/source/kdecoration/breezedecoration.cpp" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
helper = '''static std::mutex g_setGlobalLookAndFeelOptionsMutex;

// Crestline: the caption without a trailing " \\u2014 <app name>".
static QString shownCaption(const QString &caption)
{
    const QString separator = QStringLiteral(" \\u2014 ");
    const int index = caption.lastIndexOf(separator);
    if (index > 0 && caption.size() - index - separator.size() <= 40) {
        return caption.left(index);
    }
    return caption;
}
'''
patches = [  # (exact text, replacement, expected count)
    ("static std::mutex g_setGlobalLookAndFeelOptionsMutex;\n", helper, 1),
    ("c->caption()", "shownCaption(c->caption())", 2),
]
for old, new, count in patches:
    if src.count(old) != count:
        sys.exit("build-klassy.sh: patch anchor not found as expected in breezedecoration.cpp; update the patch for this KLASSY_REF:\n" + old)
    src = src.replace(old, new)
open(path, "w").write(src)
PY

cmake -S "$workdir/source" -B "$workdir/build" \
  -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
  -DBUILD_QT5=OFF -DKDE_INSTALL_USE_QT_SYS_PATHS=ON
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

echo "==> Klassy installed"
