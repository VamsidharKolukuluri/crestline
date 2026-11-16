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
  "cmake(KF6WindowSystem)" "cmake(KF6IconThemes)" "cmake(KF6Kirigami)" "cmake(KF6Service)" \
  "cmake(Qt6Core)" "cmake(Qt6DBus)" "cmake(Qt6Quick)" "cmake(Qt6Svg)" "cmake(Qt6Widgets)" "cmake(Qt6Xml)"

mkdir "$workdir/source"
curl -fsSL "https://github.com/paulmcauley/klassy/archive/refs/tags/$KLASSY_REF.tar.gz" \
  | tar -xz -C "$workdir/source" --strip-components=1

# Crestline patch, checked to apply exactly: titles show the document or place, not the app, as on
# macOS ("Home", not "Home — Dolphin"). KDE apps and Firefox end captions with " — <app name>"; the
# last such segment is dropped when it's short and something is left. And an app with nothing open,
# which titles its window with its own name ("Okular"), shows the plain name its launcher shows
# ("Document Viewer"). Captions are unchanged otherwise.
python3 - "$workdir/source/kdecoration/breezedecoration.cpp" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
helper = '''static std::mutex g_setGlobalLookAndFeelOptionsMutex;

// Crestline: the caption without a trailing " \\u2014 <app name>" ("Home", not "Home \\u2014 Dolphin").
// And when an app with nothing open titles its window with its own name ("Okular"), the plain name
// its launcher shows ("Document Viewer").
template<typename Window>
static QString shownCaption(const Window &c)
{
    QString caption = c->caption();
    const QString separator = QStringLiteral(" \\u2014 ");
    const int index = caption.lastIndexOf(separator);
    if (index > 0 && caption.size() - index - separator.size() <= 40) {
        caption = caption.left(index);
    }
    const QString appId = c->windowClass().section(QLatin1Char(' '), -1); // "org.kde.okular"
    const QString shortId = appId.section(QLatin1Char('.'), -1); // "okular"
    if (!shortId.isEmpty() && caption.compare(shortId, Qt::CaseInsensitive) == 0) {
        static QHash<QString, QString> names;
        auto it = names.constFind(appId);
        if (it == names.constEnd()) {
            KService::Ptr service = KService::serviceByDesktopName(appId);
            if (!service && appId != shortId) {
                service = KService::serviceByDesktopName(shortId);
            }
            it = names.insert(appId, service ? service->name() : QString());
        }
        if (!it->isEmpty()) {
            return *it;
        }
    }
    return caption;
}
'''
patches = [  # (exact text, replacement, expected count); the call sites first, since the helper has one too
    ("c->caption()", "shownCaption(c)", 2),
    ("static std::mutex g_setGlobalLookAndFeelOptionsMutex;\n", helper, 1),
    ("#include <KWindowSystem>\n", "#include <KWindowSystem>\n#include <KService>\n#include <QHash>\n", 1),
]
for old, new, count in patches:
    if src.count(old) != count:
        sys.exit("build-klassy.sh: patch anchor not found as expected in breezedecoration.cpp; update the patch for this KLASSY_REF:\n" + old)
    src = src.replace(old, new)
open(path, "w").write(src)
PY

# The plain-name lookup above needs KService linked into the decoration.
python3 - "$workdir/source/kdecoration/CMakeLists.txt" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
old = "        KF6::WindowSystem\n        KDecoration3::KDecoration\n"
new = "        KF6::WindowSystem\n        KF6::Service\n        KDecoration3::KDecoration\n"
if src.count(old) != 1:
    sys.exit("build-klassy.sh: link anchor not found once in kdecoration/CMakeLists.txt; update the patch for this KLASSY_REF")
src = src.replace(old, new)
anchor = "target_link_libraries(klassydecoration\n"
if src.count(anchor) != 1:
    sys.exit("build-klassy.sh: target anchor not found once in kdecoration/CMakeLists.txt; update the patch for this KLASSY_REF")
open(path, "w").write(src.replace(anchor, "find_package(KF6Service ${KF6_MIN_VERSION} REQUIRED) # Crestline: plain app names in titles\n" + anchor))
PY

# Crestline patch: menu rows 24px tall, like macOS's, instead of 29. Rows were sized to fit a 20px
# arrow and checkbox even when the menu has neither (the floor becomes the 16px menu-icon size), with
# 4px above and below Inter's 20px text box (now 2; the text is centred, so nothing clips).
python3 - "$workdir/source/kstyle/breezestyle.cpp" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
old = """        size.setHeight(qMax(size.height(), int(Metrics::MenuButton_IndicatorWidth)));
        size.setHeight(qMax(size.height(), int(Metrics::CheckBox_Size)));
        size.setHeight(qMax(size.height(), iconWidth));
        size.setHeight(size.height() + 1); // Make sure to add one pixel here to follow QQC2 style more closely
        return expandSize(size, Metrics::MenuItem_MarginWidth, Metrics::MenuItem_MarginHeight);
"""
new = """        size.setHeight(qMax(size.height(), 16)); // Crestline: 24px rows
        size.setHeight(qMax(size.height(), iconWidth));
        return expandSize(size, Metrics::MenuItem_MarginWidth, 2);
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: menu row anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

# Crestline patch: the Places sidebar (Files, file dialogs) insets its rows 8px from the edges, as
# macOS sidebars do, instead of running them into the window's edge.
old = """    // force side panels as flat, on option
"""
new = """    // Crestline: Places sidebar rows inset like macOS sidebars' (setViewportMargins is protected;
    // contents margins don't reach this view's viewport)
    if (scrollArea->inherits("KFilePlacesView")) {
        struct ViewportMargins : QAbstractScrollArea {
            using QAbstractScrollArea::setViewportMargins;
        };
        static_cast<ViewportMargins *>(scrollArea)->setViewportMargins(10, 4, 10, 4);
        // Crestline: the chosen place sits on a quiet grey, not the accent, with its text unchanged,
        // as the macOS 27 kit draws a sidebar's selected row (black 11%, white 11% in dark).
        // Opaque (the kit's 11% black over the sidebar's background): Klassy outlines a focused
        // selection with the same colour at full alpha, which on a translucent colour is black.
        // Mixed from the application palette, whose colours are opaque (the Places view's own
        // Base is transparent, and a mix inherits that alpha).
        const QPalette app = QApplication::palette();
        QColor quiet = KColorUtils::mix(app.color(QPalette::Window), app.color(QPalette::WindowText), 0.11);
        quiet.setAlphaF(1.0);
        QPalette places = scrollArea->palette();
        places.setColor(QPalette::Highlight, quiet);
#if QT_VERSION >= QT_VERSION_CHECK(6, 6, 0)
        places.setColor(QPalette::Accent, quiet); // what Klassy fills item-view selections with
#endif
        places.setColor(QPalette::HighlightedText, app.color(QPalette::WindowText));
        scrollArea->setPalette(places);
        scrollArea->viewport()->setPalette(places);
    }

    // force side panels as flat, on option
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: side panel anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

# Crestline patch: the menu row under the pointer is solid blue with white text and icons, as on
# macOS. Klassy drew a pale tint on hover and went solid only while the button was held.
old = """    const bool sunken = enabled && (state & (State_Sunken));
    const bool reverseLayout = option->direction == Qt::RightToLeft;
    const bool useStrongFocus = StyleConfigData::menuItemDrawStrongFocus();
"""
new = """    const bool sunken = enabled && (state & (State_Sunken | State_Selected)); // Crestline: hover too
    const bool reverseLayout = option->direction == Qt::RightToLeft;
    const bool useStrongFocus = StyleConfigData::menuItemDrawStrongFocus();
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: menu highlight anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

# Crestline patch: no small arrow on toolbar buttons whose menu opens on a long press (Back and
# Forward's history), as on macOS. The menu still opens on a long press.
old = """    if (hasDelayedMenu) {
        return ToolButtonMenuArrowStyle::InlineSmall;
    }
"""
new = """    if (hasDelayedMenu) {
        return ToolButtonMenuArrowStyle::None; // Crestline: no arrow, as on macOS
    }
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: delayed menu anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

# Crestline patch: no tint under the pointer in lists and icon views. macOS (and the kit) highlight
# nothing on hover there; Klassy drew the accent at 30% with an outline on every row the pointer
# crossed.
old = """    const bool mouseOver((state & State_MouseOver) && (!abstractItemView || abstractItemView->selectionMode() != QAbstractItemView::NoSelection));
    const bool selected(state & State_Selected);
    const bool enabled(state & State_Enabled);
    const bool active(state & State_Active);
"""
new = """    const bool mouseOver(false); // Crestline: nothing on hover in views, as on macOS
    Q_UNUSED(abstractItemView)
    const bool selected(state & State_Selected);
    const bool enabled(state & State_Enabled);
    const bool active(state & State_Active);
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: item view hover anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

# Crestline patch: no outline around the current item in Files' views. Finder draws none; the
# selection shows where you are, and the outline sat on the first folder in every fresh window.
old = """    // Dolphin uses these
    if (qobject_cast<const QGraphicsWidget *>(option->styleObject)) {
        drawItemViewFocus();
        return true;
    }
"""
new = """    // Dolphin uses these
    if (qobject_cast<const QGraphicsWidget *>(option->styleObject)) {
        return true; // Crestline: no current-item outline, as in Finder
    }
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: Dolphin focus anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
open(path, "w").write(src.replace(old, new))
PY

# The settings module's moc reads two generated headers through breezestyleconfigmodule.h (the kcfg
# data class and the uic form). Nothing made automoc wait for them, so a parallel build could moc a
# half-written copy and fail with "Klassy::Klassy has not been declared". This makes it wait.
cat >> "$workdir/source/kstyle/config/CMakeLists.txt" <<'CMAKE'

# Crestline: automoc must wait for the generated headers breezestyleconfigmodule.h pulls in.
set_property(TARGET klassystyleconfig APPEND PROPERTY AUTOGEN_TARGET_DEPENDS
    "${CMAKE_CURRENT_BINARY_DIR}/breezestyleconfigdata.h"
    "${CMAKE_CURRENT_BINARY_DIR}/ui_breezestyleconfig.h")
CMAKE

cmake -S "$workdir/source" -B "$workdir/build" \
  -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
  -DBUILD_QT5=OFF -DKDE_INSTALL_USE_QT_SYS_PATHS=ON
# Belt and braces for the race above: if the build still fails, throw away automoc's output (a bad
# moc file is otherwise reused as up to date) and build once more.
cmake --build "$workdir/build" -j"$(nproc)" || {
  echo "==> Klassy build failed once; clearing automoc output and retrying" >&2
  find "$workdir/build" -type d -name '*_autogen' -prune -exec rm -rf {} +
  cmake --build "$workdir/build" -j"$(nproc)"
}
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

# Klassy's standalone settings app showed up in Launchpad as "Klassy Settings" on a blank tile. macOS
# has no such app; its options are still under System Settings > Window Decorations (Configure) and
# Application Style, and `klassy-settings` still runs from a terminal.
if [[ -f /usr/share/applications/klassy-settings.desktop ]] && ! grep -q '^NoDisplay=' /usr/share/applications/klassy-settings.desktop; then
  echo "NoDisplay=true" >> /usr/share/applications/klassy-settings.desktop
fi

echo "==> Klassy installed"
