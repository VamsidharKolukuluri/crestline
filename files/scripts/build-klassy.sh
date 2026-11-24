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
new = """        size.setHeight(qMax(size.height(), 20)); // Crestline: 24px rows (20 + 2px above and below)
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
        crestlinePlacesPalette(scrollArea);
        // Wide enough for its names, as Finder's sidebar (Dolphin's panel opens at about 140px and
        // cuts "2.0 GiB Internal Drive" short; 210 fits it with the 10px insets and the 24px icons)
        scrollArea->setMinimumWidth(210);
    }

    // force side panels as flat, on option
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: side panel anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

# The quiet selection colour above, as a function: it is applied when the view is created and again
# whenever the application's palette changes (Dark Mode in Control Center), since a palette set on
# the widget keeps the old scheme's colours otherwise (a light grey pill with white text in dark).
old = """void Style::polish(QWidget *widget)
{
"""
new = """// Crestline: the chosen place in a Places sidebar sits on a quiet grey, not the accent, with its
// text unchanged, as the macOS 27 kit draws a sidebar's selected row (black 11%, white 11% in
// dark). Opaque (the kit's 11% black over the sidebar's background): Klassy outlines a focused
// selection with the same colour at full alpha, which on a translucent colour is black. Mixed
// from the application palette, whose colours are opaque (the Places view's own Base is
// transparent, and a mix inherits that alpha).
static void crestlinePlacesPalette(QAbstractScrollArea *scrollArea)
{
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

void Style::polish(QWidget *widget)
{
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: polish anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

old = """    else if (object == qApp && event->type() == QEvent::ApplicationPaletteChange) {
        loadConfiguration();
"""
new = """    else if (object == qApp && event->type() == QEvent::ApplicationPaletteChange) {
        loadConfiguration();
        // Crestline: the Places sidebars' quiet selection colour follows the new palette
        const auto widgets = QApplication::allWidgets();
        for (QWidget *widget : widgets) {
            if (auto *area = qobject_cast<QAbstractScrollArea *>(widget); area && area->inherits("KFilePlacesView")) {
                crestlinePlacesPalette(area);
            }
        }
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: palette change anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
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
src = src.replace(old, new)

# Crestline patch: Files' status bar says how much space is free in words only, flush right, as
# Finder's does; Dolphin also draws a capacity bar beside the words. Dolphin only ever sets the
# bar's value after creating it, so a hidden bar stays hidden. Other capacity bars (the Properties
# dialog's, which carries its figures) are left alone.
old = """    // scrollarea polishing is somewhat complex. It is moved to a dedicated method
    polishScrollArea(qobject_cast<QAbstractScrollArea *>(widget));
"""
new = """    // Crestline: Files' free-space figure in words only, at the right, without Dolphin's bar
    if (widget->inherits("KCapacityBar") && widget->parentWidget() && widget->parentWidget()->inherits("StatusBarSpaceInfo")) {
        widget->hide();
        if (auto *box = qobject_cast<QBoxLayout *>(widget->parentWidget()->layout()); box && !box->property("crestlineStretch").toBool()) {
            box->insertStretch(0, 1);
            box->setProperty("crestlineStretch", true);
        }
    }

    // scrollarea polishing is somewhat complex. It is moved to a dedicated method
    polishScrollArea(qobject_cast<QAbstractScrollArea *>(widget));
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: polish scroll-area anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)
# Crestline patch: a document tab's close button is a plain × shown on the tab under the pointer,
# as Finder's and Safari's tabs do. Klassy painted its window decoration's round button in every
# tab, a grey disc beside each title.
old = """bool Style::drawIndicatorTabClosePrimitive(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
"""
new = """bool Style::drawIndicatorTabClosePrimitive(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    // Crestline: a plain × on the hovered tab only, as Finder's document tabs
    {
        const State &state(option->state);
        bool shown = (state & State_Raised) || (state & State_Sunken);
        if (!shown && widget) {
            if (auto *tabBar = qobject_cast<const QTabBar *>(widget->parentWidget()); tabBar && tabBar->underMouse()) {
                const int hovered = tabBar->tabAt(tabBar->mapFromGlobal(QCursor::pos()));
                shown = hovered >= 0 && (tabBar->tabButton(hovered, QTabBar::LeftSide) == widget || tabBar->tabButton(hovered, QTabBar::RightSide) == widget);
            }
        }
        if (!shown) {
            return true;
        }
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        QColor color = option->palette.color(QPalette::WindowText);
        color.setAlphaF(!(state & State_Enabled) ? 0.3 : (state & State_Raised) ? 0.9 : 0.55);
        painter->setPen(QPen(color, 1.2));
        const QPointF c = QRectF(option->rect).center();
        const qreal r = 3.5;
        painter->drawLine(QPointF(c.x() - r, c.y() - r), QPointF(c.x() + r, c.y() + r));
        painter->drawLine(QPointF(c.x() - r, c.y() + r), QPointF(c.x() + r, c.y() - r));
        painter->restore();
        return true;
    }
"""
if src.count(old) != 1:
    sys.exit("build-klassy.sh: tab close anchor not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, new)

old = "#include <QApplication>\n"
if src.count(old) != 1:
    sys.exit("build-klassy.sh: QApplication include not found once in breezestyle.cpp; update the patch for this KLASSY_REF")
src = src.replace(old, "#include <QApplication>\n#include <QBoxLayout> // Crestline\n#include <QCursor> // Crestline\n")
open(path, "w").write(src)
PY

# Crestline patch: at least 32px between a menu item's label and its shortcut (Klassy: 16), so
# shortcuts sit clear of the text as in macOS menus.
grep -q "MenuItem_AcceleratorSpace = 16;" "$workdir/source/kstyle/breezemetrics.h" \
  || { echo "build-klassy.sh: MenuItem_AcceleratorSpace anchor not found; update the patch for this KLASSY_REF" >&2; exit 1; }
sed -i 's/MenuItem_AcceleratorSpace = 16;/MenuItem_AcceleratorSpace = 32; \/\/ Crestline: shortcuts clear of the label, as in macOS/' "$workdir/source/kstyle/breezemetrics.h"
# Crestline patch: menu text starts 30px inside the row's highlight (the kit reserves the check
# column in every row), instead of 12.
grep -q "MenuItem_ExtraLeftMargin = 4;" "$workdir/source/kstyle/breezemetrics.h" \
  || { echo "build-klassy.sh: MenuItem_ExtraLeftMargin anchor not found; update the patch for this KLASSY_REF" >&2; exit 1; }
sed -i 's/MenuItem_ExtraLeftMargin = 4;/MenuItem_ExtraLeftMargin = 22; \/\/ Crestline: text 30px inside the highlight, as in the kit/' "$workdir/source/kstyle/breezemetrics.h"

# Crestline patch: form controls as the macOS 27 kit draws them. Checkboxes and radio buttons are
# 16px, filled with the text colour at 10% when off and solid accent with a white mark when on, no
# outline. Buttons and pop-ups are a flat 8% fill with 6px corners (16% pressed, the default button
# solid accent with white text), no outline or shadow, and nothing on hover. Text fields sit under a
# 6% hairline (search fields are capsules) and get a 2px accent ring at 50% when focused; group
# boxes are a 3% platter with 12px corners. Sliders run on a 10% track with a
# 20×16 white capsule knob, and progress bars in an 8% trough. A dialog's tab bar is the kit's
# segmented control over a 3% platter. Klassy drew outlines around all of these and tinted them on
# hover.
python3 - "$workdir/source/kstyle/breezehelper.cpp" "$workdir/source/kstyle/breezestyle.cpp" <<'PY'
import sys
helper_path, style_path = sys.argv[1], sys.argv[2]


def replace_once(src, old, new, what):
    if src.count(old) != 1:
        sys.exit(f"build-klassy.sh: {what} anchor not found once; update the patch for this KLASSY_REF")
    return src.replace(old, new)


def replace_span(src, start, end, new, what):
    # Replaces from the (unique) start marker through the first end marker after it.
    if src.count(start) != 1:
        sys.exit(f"build-klassy.sh: {what} start anchor not found once; update the patch for this KLASSY_REF")
    i = src.index(start)
    j = src.find(end, i)
    if j < 0:
        sys.exit(f"build-klassy.sh: {what} end anchor not found; update the patch for this KLASSY_REF")
    return src[:i] + new + src[j + len(end):]


# ---------------------------------------------------------------- breezehelper.cpp
src = open(helper_path).read()

# Checkbox: the kit's 16px square with 5.5px corners, the text colour at 10% when off (16% while
# pressed), solid accent when on, no outline and nothing on hover.
src = replace_span(src, """    // copy rect
    QRectF frameRect(rect);
    frameRect.adjust(2, 2, -2, -2);
    frameRect = strokedRect(frameRect);

    auto transparent = neutalHighlight ? neutralText(palette) : palette.highlight().color();
""", """    painter->drawRoundedRect(frameRect, radius, radius);
}
""", """    // Crestline: the macOS 27 kit's checkbox, a 16px square with 5.5px corners filled with the
    // text colour at 10% when off (16% while pressed) and solid accent when on; no outline.
    QRectF frameRect(rect);
    frameRect.adjust(2, 2, -2, -2);
    const qreal radius = 5.5;

    QColor off = palette.text().color();
    off.setAlphaF(sunken ? 0.16 : 0.10);
    QColor on = neutalHighlight ? neutralText(palette) : palette.highlight().color();
    if (sunken) {
        on = on.darker(radioCheckSunkenDarkeningFactor);
    }

    painter->setPen(Qt::NoPen);
    painter->setBrush(off);
    painter->drawRoundedRect(frameRect, radius, radius);

    if (state == CheckOff) {
        return;
    }

    painter->setBrush(on);
    if (state == CheckAnimated) {
        painter->setOpacity(animation);
    }
    painter->drawRoundedRect(frameRect, radius, radius);
}
""", "checkbox background")

src = replace_once(src, """    if (mouseOver) {
        painter->save();

        if (hoverAnimation != AnimationData::OpacityInvalid) {
            painter->setOpacity(hoverAnimation);
        }

        painter->setPen(QPen(neutalHighlight ? neutralText(palette).lighter() : focusColor(palette), PenWidth::Frame));
        painter->setBrush(Qt::NoBrush);

        painter->drawRoundedRect(frameRect.adjusted(0.5, 0.5, -0.5, -0.5), Metrics::CheckBox_Radius, Metrics::CheckBox_Radius);

        painter->restore();
    }
""", """    // Crestline: no ring on hover; the kit's checkbox has no hover state.
    Q_UNUSED(mouseOver)
    Q_UNUSED(hoverAnimation)
    Q_UNUSED(neutalHighlight)
""", "checkbox hover")
# A taller check, nearer the kit's 9×9 mark, on the smaller square.
src = replace_once(src, "    leftPoint.setX(frameRect.left() + 4);\n", "    leftPoint.setX(frameRect.left() + 3.5); // Crestline: the kit's 9px check\n", "check left")
src = replace_once(src, "    bottomPoint.setY(frameRect.bottom() - 5);\n", "    bottomPoint.setY(frameRect.bottom() - 4.5);\n", "check bottom")
src = replace_once(src, "    rightPoint.setY(frameRect.top() + 5.5);\n", "    rightPoint.setY(frameRect.top() + 4.5);\n", "check right")
src = replace_once(src, "    auto checkPen = QPen(palette.text(), PenWidth::Frame * 2);\n",
                   "    auto checkPen = QPen(palette.highlightedText(), PenWidth::Frame * 2); // Crestline: white on the accent\n",
                   "check mark colour")
src = replace_once(src, """    case CheckPartial:
        painter->setBrush(palette.text());
        painter->drawRect(leftDot);
""", """    case CheckPartial:
        painter->setBrush(palette.highlightedText()); // Crestline: white on the accent
        painter->drawRect(leftDot);
""", "check partial colour")

# Radio button: the same fills on a 16px circle, with the kit's 5px white dot when on.
src = replace_span(src, """    // copy rect
    QRectF frameRect(rect);
    frameRect.adjust(2, 2, -2, -2);
    frameRect.adjust(0.5, 0.5, -0.5, -0.5);

    auto transparent = neutalHighlight ? neutralText(palette) : palette.highlight().color();
""", """    painter->drawEllipse(frameRect);
}
""", """    // Crestline: the macOS 27 kit's radio button, a 16px circle filled with the text colour at 10%
    // when off (16% while pressed) and solid accent when on; no outline.
    QRectF frameRect(rect);
    frameRect.adjust(2, 2, -2, -2);

    QColor off = palette.text().color();
    off.setAlphaF(sunken ? 0.16 : 0.10);
    QColor on = neutalHighlight ? neutralText(palette) : palette.highlight().color();
    if (sunken) {
        on = on.darker(radioCheckSunkenDarkeningFactor);
    }

    painter->setPen(Qt::NoPen);
    painter->setBrush(off);
    painter->drawEllipse(frameRect);

    if (state == RadioOff) {
        return;
    }

    painter->setBrush(on);
    if (state == RadioAnimated) {
        painter->setOpacity(animation);
    }
    painter->drawEllipse(frameRect);
}
""", "radio background")

src = replace_once(src, """    if (mouseOver) {
        painter->save();

        if (animationHover != AnimationData::OpacityInvalid) {
            painter->setOpacity(animationHover);
        }

        painter->setPen(QPen(neutralHighlight ? neutralText(palette).lighter() : focusColor(palette), PenWidth::Frame));
        painter->setBrush(Qt::NoBrush);

        const QRectF contentRect(frameRect.adjusted(1, 1, -1, -1).adjusted(0.5, 0.5, -0.5, -0.5));
        painter->drawEllipse(contentRect);

        painter->restore();
    }

    painter->setBrush(palette.text());
    painter->setPen(Qt::NoPen);

    const int radius = (std::min(frameRect.width(), frameRect.height()) - 12) / 2;
""", """    // Crestline: no ring on hover, and the kit's 5px white dot when on.
    Q_UNUSED(mouseOver)
    Q_UNUSED(animationHover)
    Q_UNUSED(neutralHighlight)
    painter->setRenderHint(QPainter::Antialiasing, true);
    painter->setBrush(palette.highlightedText());
    painter->setPen(Qt::NoPen);

    const qreal radius = 2.5;
""", "radio mark")

# Slider track: a flat capsule, no outline (the caller passes the kit's 10% for the unfilled part
# and the accent for the filled part).
src = replace_once(src, """        radius = 0.5 * Metrics::Slider_GrooveThickness;
    }

    // content
    // content
    if (fg.isValid()) {
        painter->setPen(QPen(transparentize(fg, frameIntensityBias()), PenWidth::Frame));
        painter->setBrush(KColorUtils::overlayColors(bg, alphaColor(fg, 0.7)));
        painter->drawRoundedRect(baseRect, radius, radius);
    }
""", """        radius = 0.5 * Metrics::Slider_GrooveThickness;
    }

    // content (Crestline: the kit's track is a flat capsule with no outline)
    Q_UNUSED(bg)
    if (fg.isValid()) {
        painter->setPen(Qt::NoPen);
        painter->setBrush(fg);
        painter->drawRoundedRect(baseRect, radius, radius);
    }
""", "slider groove")

# Progress bar: a flat capsule too (the caller passes the kit's 8% for the trough, accent for the bar).
src = replace_once(src, """        radius = 0.5 * Metrics::ProgressBar_Thickness;
    }

    // content
    if (fg.isValid()) {
        painter->setPen(QPen(transparentize(fg, frameIntensityBias()), PenWidth::Frame));
        painter->setBrush(KColorUtils::overlayColors(bg, alphaColor(fg, 0.7)));
        painter->drawRoundedRect(baseRect, radius, radius);
    }
""", """        radius = 0.5 * Metrics::ProgressBar_Thickness;
    }

    // content (Crestline: the kit's bar is a flat capsule with no outline)
    Q_UNUSED(bg)
    if (fg.isValid()) {
        painter->setPen(Qt::NoPen);
        painter->setBrush(fg);
        painter->drawRoundedRect(baseRect, radius, radius);
    }
""", "progress bar groove")

# Slider knob: the kit's white capsule (light grey in dark) with a soft shadow and no outline.
src = replace_span(src, """    // copy rect
    QRectF frameRect(rect);
    if (Metrics::Frame_FrameRadius >= 0.4) {
        frameRect.adjust(1, 1, -1, -1);
    }
    // shadow
    if (!sunken) {
        renderEllipseShadow(painter, frameRect, shadow);
    }
""", """    // render
    painter->drawEllipse(frameRect);
}
""", """    // Crestline: the macOS 27 kit's knob, a white capsule (#dedede in dark) under a soft shadow,
    // with no outline. The caller trims the 20px control square to 20×16 across the track.
    Q_UNUSED(outline)
    Q_UNUSED(sunken)
    const QRectF frameRect(rect);
    const qreal radius = std::min(frameRect.width(), frameRect.height()) / 2;
    const QColor knob = color.lightnessF() < 0.5 ? QColor(0xde, 0xde, 0xde) : QColor(Qt::white);

    renderRoundedRectShadow(painter, frameRect, shadow, radius);
    painter->setPen(Qt::NoPen);
    painter->setBrush(knob);
    painter->drawRoundedRect(frameRect.adjusted(0.5, 0.5, -0.5, -0.5), radius - 0.5, radius - 0.5);
}
""", "slider handle")

# Push buttons, pop-ups and tool buttons: a flat fill of the text colour at 8% (16% while pressed,
# 5% disabled), no outline and no shadow, 6px corners; the default button solid accent; a toggle
# that's on, accent at 6%. Nothing changes on hover, as in the kit; keyboard focus draws a ring.
src = replace_span(src, """    QRectF shadowedRect = this->shadowedRect(rect);
    QRectF frameRect = strokedRect(shadowedRect);
    // setting color group to work around KColorScheme feature
""", """    const qreal radius = roundButton ? roundRadius : frameRadius(PenWidth::Frame);
    painter->drawRoundedRect(frameRect, radius, radius);
}
""", """    // Crestline: the macOS 27 kit's buttons. A flat fill of the text colour at 8% (16% while
    // pressed, 5% disabled), no outline and no shadow, 6px corners. The default button is solid
    // accent (its label turns white), a toggle that's on is accent at 6% (its label turns accent).
    // Nothing changes on hover, as in the kit; keyboard focus draws an accent ring.
    Q_UNUSED(penAnimation)
    const QRectF frameRect = this->shadowedRect(rect);
    const QColor highlightColor = palette.color(!enabled ? QPalette::Disabled : QPalette::Active, QPalette::Highlight);
    const QColor accent = hasNeutralHighlight ? neutralText(palette) : highlightColor;
    const QColor ink = palette.color(flat ? QPalette::WindowText : QPalette::ButtonText);
    const auto tint = [](QColor c, qreal alpha) {
        c.setAlphaF(alpha);
        return c;
    };

    QColor bg;
    if (flat) {
        if (down && enabled) {
            bg = tint(ink, 0.16);
        } else if (checked) {
            bg = tint(ink, 0.12);
        } else if (hovered && enabled) {
            bg = tint(ink, 0.08);
        } else {
            bg = Qt::transparent;
        }
    } else if (isActiveWindow && defaultButton && enabled && !checked) {
        bg = down ? accent.darker(110) : accent;
    } else if (checked) {
        bg = tint(accent, down && enabled ? 0.12 : 0.06);
    } else if (!enabled) {
        bg = tint(ink, 0.05);
    } else {
        bg = tint(ink, down ? 0.16 : 0.08);
    }
    if (bgAnimation != AnimationData::OpacityInvalid && enabled && !(flat || checked || defaultButton)) {
        bg = KColorUtils::mix(tint(ink, 0.08), tint(ink, 0.16), bgAnimation);
    }

    const qreal roundRadius = std::max(rect.width(), rect.height()) / 2;
    const qreal radius = roundButton ? roundRadius : std::min<qreal>(frameRadius(PenWidth::NoPen), 6.0);
    painter->setRenderHint(QPainter::Antialiasing, true);
    painter->setPen(Qt::NoPen);
    painter->setBrush(bg);
    painter->drawRoundedRect(frameRect, radius, radius);

    if (visualFocus && enabled) {
        painter->setBrush(Qt::NoBrush);
        painter->setPen(QPen(tint(accent, 0.5), 2));
        painter->drawRoundedRect(frameRect.adjusted(1, 1, -1, -1), std::max(radius - 1, 0.0), std::max(radius - 1, 0.0));
    }
}
""", "button frame")

# Scrollbar slider: the kit's grey capsule, the text colour at 50% (70% under the pointer). Klassy
# turned it accent-blue whenever the view had keyboard focus, which Files' view always has.
src = replace_span(src, """QColor Helper::scrollBarHandleColor(const QPalette &palette, bool mouseOver, bool hasFocus, qreal opacity, AnimationMode mode) const
{
""", """    return color;
}
""", """QColor Helper::scrollBarHandleColor(const QPalette &palette, bool mouseOver, bool hasFocus, qreal opacity, AnimationMode mode) const
{
    // Crestline: never the accent, focused or not; 50% at rest, 70% under the pointer.
    Q_UNUSED(hasFocus)
    const QColor rest(alphaColor(palette.color(QPalette::WindowText), 0.5));
    const QColor hover(alphaColor(palette.color(QPalette::WindowText), 0.7));
    if (mode == AnimationHover) {
        return KColorUtils::mix(rest, hover, opacity);
    }
    return mouseOver ? hover : rest;
}
""", "scrollbar handle colour")

# Scrollbar slider: one solid capsule, as the kit's. Klassy drew a 1px rim in the full colour around
# a fill at half of it.
src = replace_once(src, """    painter->setPen(Qt::NoPen);
    painter->setPen(QPen(fg, 1.001));
    painter->setBrush(KColorUtils::overlayColors(bg, alphaColor(fg, 0.5)));
    painter->drawRoundedRect(strokedRect(baseRect), radius, radius);
""", """    Q_UNUSED(bg)
    painter->setPen(Qt::NoPen); // Crestline: a solid capsule, no rim
    painter->setBrush(fg);
    painter->drawRoundedRect(baseRect, radius, radius);
""", "scrollbar handle")

open(helper_path, "w").write(src)

# ---------------------------------------------------------------- breezestyle.cpp
src = open(style_path).read()

# The default button's label is white on the accent; a toggle that's on has accent text.
src = replace_once(src, """    } else if (hasFocus) {
        textRole = QPalette::ButtonText;
    } else {
        textRole = QPalette::ButtonText;
    }

    // menu arrow
    if (buttonOption->features & QStyleOptionButton::HasMenu) {
""", """    } else if (state & State_On) {
        textRole = QPalette::Highlight; // Crestline: accent text on a toggle that's on, as in the kit
    } else if ((buttonOption->features & QStyleOptionButton::DefaultButton) && enabled && (widget ? widget->isActiveWindow() : true)) {
        textRole = QPalette::HighlightedText; // Crestline: white on the solid-accent default button
    } else {
        textRole = QPalette::ButtonText;
    }

    // menu arrow
    if (buttonOption->features & QStyleOptionButton::HasMenu) {
""", "button label")

# Text fields (also spin boxes and editable pop-ups): Base under a hairline of the text colour at
# 6%, 6px corners, nothing on hover, and a 2px accent ring at 50% while focused.
src = replace_span(src, """    // make sure there is enough room to render frame
    if (rect.height() < 2 * Metrics::LineEdit_FrameWidth + option->fontMetrics.height()) {
""", """        _helper->renderFrame(painter, rect, background, outline);
    }

    return true;
}
""", """    // make sure there is enough room to render frame
    if (rect.height() < 2 * Metrics::LineEdit_FrameWidth + option->fontMetrics.height()) {
        const auto &background = palette.color(QPalette::Base);

        painter->setPen(Qt::NoPen);
        painter->setBrush(background);
        painter->drawRect(rect);
        return true;

    } else {
        // Crestline: the macOS 27 kit's text field. Base under a hairline of the text colour at 6%,
        // 6px corners, nothing on hover, and a 2px accent ring at 50% while focused.
        const State &state(option->state);
        const bool enabled(state & State_Enabled);
        const bool hasFocus(enabled && (state & State_HasFocus));

        _animations->inputWidgetEngine().updateState(widget, AnimationFocus, hasFocus);
        const AnimationMode mode(_animations->inputWidgetEngine().frameAnimationMode(widget));
        const qreal opacity(_animations->inputWidgetEngine().frameOpacity(widget));

        const auto &background = palette.color(QPalette::Base);
        const QColor accent = hasHighlightNeutral(widget, option, false, hasFocus) ? _helper->neutralText(palette) : palette.color(QPalette::Highlight);
        QColor hairline = palette.color(QPalette::Text);
        hairline.setAlphaF(0.06);

        painter->setRenderHint(QPainter::Antialiasing, true);
        painter->setPen(QPen(hairline, 1));
        painter->setBrush(background);
        // Search fields (KDE gives them a clear button) are capsules in the kit.
        const auto lineEdit = qobject_cast<const QLineEdit *>(widget);
        const bool capsule = lineEdit && lineEdit->isClearButtonEnabled();
        const qreal radius = capsule ? rect.height() / 2.0 - 1.0 : 6.0;
        painter->drawRoundedRect(QRectF(rect).adjusted(1.5, 1.5, -1.5, -1.5), radius - 0.5, radius - 0.5);

        const qreal ring = mode == AnimationFocus ? opacity : (hasFocus ? 1.0 : 0.0);
        if (ring > 0) {
            QColor ringColor = accent;
            ringColor.setAlphaF(0.5 * ring);
            painter->setBrush(Qt::NoBrush);
            painter->setPen(QPen(ringColor, 2));
            painter->drawRoundedRect(QRectF(rect).adjusted(1, 1, -1, -1), radius, radius);
        }
    }

    return true;
}
""", "line edit frame")

# Progress bar trough: the kit's 6% fill under a 7% hairline, as one 8% tint.
src = replace_once(src, """    const auto color(_helper->alphaColor(palette.color(QPalette::WindowText), 0.2));
    _helper->renderProgressBarGroove(painter, option->rect, color, palette.color(QPalette::Window));
""", """    const auto color(_helper->alphaColor(palette.color(QPalette::WindowText), 0.08)); // Crestline: the kit's trough
    _helper->renderProgressBarGroove(painter, option->rect, color, palette.color(QPalette::Window));
""", "progress bar trough colour")

# Group boxes: the kit's quiet platter, the text colour at 3% with 12px corners and no outline.
src = replace_once(src, """    // normal frame
    const auto &palette(option->palette);
    const auto background(_helper->frameBackgroundColor(palette));
    const auto outline(_helper->frameOutlineColor(palette));

    /*
     * need to reset painter's clip region in order to paint behind textbox label
     * (was taken out in QCommonStyle)
     */

    painter->setClipRegion(option->rect);
    _helper->renderFrame(painter, option->rect, background, outline);
""", """    // normal frame (Crestline: the kit's group box, the text colour at 3% with 12px corners, no outline)
    const auto &palette(option->palette);
    QColor background = palette.color(QPalette::WindowText);
    background.setAlphaF(0.03);

    painter->setClipRegion(option->rect);
    painter->setRenderHint(QPainter::Antialiasing, true);
    painter->setPen(Qt::NoPen);
    painter->setBrush(background);
    painter->drawRoundedRect(QRectF(option->rect), 12, 12);
""", "group box frame")

# Slider: the kit's track is the text colour at 10%, and its knob 20×16, a capsule across the track.
src = replace_once(src, """    // groove
    if (sliderOption->subControls & SC_SliderGroove) {
        // base color
        const auto grooveColor(_helper->alphaColor(palette.color(QPalette::WindowText), 0.2));
""", """    // groove
    if (sliderOption->subControls & SC_SliderGroove) {
        // base color (Crestline: the kit's 10%)
        const auto grooveColor(_helper->alphaColor(palette.color(QPalette::WindowText), 0.1));
""", "slider groove colour")
src = replace_once(src, """        const auto shadow(_helper->shadowColor(palette));

        // render
        _helper->renderSliderHandle(painter, handleRect, background, outline, shadow, sunken);
    }

    return true;
}

//______________________________________________________________
bool Style::drawDialComplexControl""", """        const auto shadow(_helper->shadowColor(palette));

        // render (Crestline: the kit's knob is 20×16, a capsule across the track)
        const QRectF knobRect = horizontal ? QRectF(handleRect).adjusted(0, 2, 0, -2) : QRectF(handleRect).adjusted(2, 0, -2, 0);
        _helper->renderSliderHandle(painter, knobRect, background, outline, shadow, sunken);
    }

    return true;
}

//______________________________________________________________
bool Style::drawDialComplexControl""", "slider handle rect")

# Dialog tab bars (neither closable nor movable, unlike Files' and Terminal's document tabs, which
# KDE also puts in document mode) as the kit's segmented control: the text colour at 8% with
# 6px outer corners, the chosen segment solid accent with white text, 1px separators at 10%
# between the rest, nothing on hover. The tab view below it sits on the kit's 3% platter.
src = replace_once(src, "#include <QLineEdit>\n", "#include <QLineEdit>\n#include <QTabBar>\n#include <QTabWidget>\n", "tab includes")
src = replace_once(src, """    // store rect
    auto rect(option->rect);

    // update mouse over animation state
    _animations->tabBarEngine().updateState(widget, rect.topLeft(), AnimationHover, hovered && !selected && enabled);
""", """    // store rect
    auto rect(option->rect);

    // Crestline: a dialog's tab bar (not closable or movable, as document tabs are) is the macOS 27
    // kit's segmented control.
    if (const auto tabBar = qobject_cast<const QTabBar *>(widget); tabBar && !tabBar->tabsClosable() && !tabBar->isMovable() && (north || south)) {
        const bool single = tabOption->position == QStyleOptionTab::OnlyOneTab;
        const bool rtl = option->direction == Qt::RightToLeft;
        const bool first = single || tabOption->position == (rtl ? QStyleOptionTab::End : QStyleOptionTab::Beginning);
        const bool last = single || tabOption->position == (rtl ? QStyleOptionTab::Beginning : QStyleOptionTab::End);
        QRectF segment(rect);
        segment.adjust(0, north ? 0 : Metrics::TabBar_BaseOverlap, 0, north ? -Metrics::TabBar_BaseOverlap : 0);

        painter->setRenderHint(QPainter::Antialiasing, true);
        painter->setPen(Qt::NoPen);
        QColor fill = option->palette.color(QPalette::WindowText);
        fill.setAlphaF(down && !selected ? 0.16 : 0.08);
        painter->setBrush(fill);
        painter->drawRoundedRect(segment, 6, 6);
        // Only the bar's outer ends are rounded: square off the corners between segments.
        if (!first) {
            painter->drawRect(QRectF(segment.left(), segment.top(), 6, segment.height()));
        }
        if (!last) {
            painter->drawRect(QRectF(segment.right() - 6, segment.top(), 6, segment.height()));
        }

        if (selected) {
            QColor accent = option->palette.color(enabled ? QPalette::Active : QPalette::Disabled, QPalette::Highlight);
            painter->setBrush(accent);
            painter->drawRoundedRect(segment, 6, 6);
        } else if (!first && tabOption->selectedPosition != QStyleOptionTab::PreviousIsSelected) {
            // A 1px separator on this segment's leading edge (segments paint in order, so the
            // following one would cover a separator on the trailing edge), on whole pixels.
            QColor separator = option->palette.color(QPalette::WindowText);
            separator.setAlphaF(0.10);
            painter->setRenderHint(QPainter::Antialiasing, false);
            const int x = rtl ? int(segment.right()) - 1 : int(segment.left());
            painter->fillRect(QRect(x, int(segment.center().y()) - 7, 1, 14), separator);
        }
        return true;
    }

    // update mouse over animation state
    _animations->tabBarEngine().updateState(widget, rect.topLeft(), AnimationHover, hovered && !selected && enabled);
""", "segmented tab shape")

src = replace_once(src, """    auto old = option->state;
    // clear the State_HasFocus bit
    const_cast<QStyleOption *>(option)->state &= ~State_HasFocus;
    ParentStyleClass::drawControl(CE_TabBarTabLabel, option, painter, widget);
    const_cast<QStyleOption *>(option)->state = old;
""", """    auto old = option->state;
    // clear the State_HasFocus bit
    const_cast<QStyleOption *>(option)->state &= ~State_HasFocus;
    // Crestline: white text on the chosen segment of a dialog's tab bar
    const auto segmentedBar = qobject_cast<const QTabBar *>(widget);
    const auto segmentOption = qstyleoption_cast<const QStyleOptionTab *>(option);
    if (segmentOption && segmentedBar && !segmentedBar->tabsClosable() && !segmentedBar->isMovable() && (option->state & State_Selected) && (option->state & State_Enabled)) {
        QStyleOptionTab copy(*segmentOption);
        copy.palette.setColor(QPalette::WindowText, option->palette.color(QPalette::HighlightedText));
        ParentStyleClass::drawControl(CE_TabBarTabLabel, &copy, painter, widget);
    } else {
        ParentStyleClass::drawControl(CE_TabBarTabLabel, option, painter, widget);
    }
    const_cast<QStyleOption *>(option)->state = old;
""", "segmented tab label")

src = replace_once(src, """    _helper->renderTabWidgetFrame(painter, rect, background, outline, corners);

    return true;
}
""", """    // Crestline: a dialog's tab view sits on the kit's 3% platter with 12px corners, under the
    // segmented control, instead of a frame the chosen tab merges into.
    if (const auto tabWidget = qobject_cast<const QTabWidget *>(widget); tabWidget && !tabWidget->tabsClosable() && !tabWidget->isMovable()) {
        QColor platter = palette.color(QPalette::WindowText);
        platter.setAlphaF(0.03);
        painter->setRenderHint(QPainter::Antialiasing, true);
        painter->setPen(Qt::NoPen);
        painter->setBrush(platter);
        painter->drawRoundedRect(QRectF(rect), 12, 12);
        return true;
    }
    _helper->renderTabWidgetFrame(painter, rect, background, outline, corners);

    return true;
}
""", "tab view platter")

# App menus laid out as the kit's: text 30px inside the highlight (the check column's width, so
# every row aligns whether or not the menu has checkable items), shortcuts 11px inside its right
# edge unless the row opens a submenu, separators 16px in from the menu's edges, and a bare check
# mark instead of a boxed checkbox.
src = replace_once(src, """        // add icon width
        if (iconWidth > 0) {
            leftColumnWidth += iconWidth + Metrics::MenuItem_ItemSpacing;
        }
""", """        // add icon width
        if (iconWidth > 0) {
            leftColumnWidth += iconWidth + Metrics::MenuItem_ItemSpacing;
        } else {
            leftColumnWidth += Metrics::MenuItem_ExtraLeftMargin; // Crestline: the drawing adds it; the size must too
        }
""", "menu left column size")
src = replace_once(src, """        const int rightColumnWidth = Metrics::MenuButton_IndicatorWidth + Metrics::MenuItem_ItemSpacing;
""", """        // Crestline: only a submenu row needs the arrow column; the rest end 11px inside the highlight
        const int rightColumnWidth = menuItemOption->menuItemType == QStyleOptionMenuItem::SubMenu ? Metrics::MenuButton_IndicatorWidth + Metrics::MenuItem_ItemSpacing : 11;
""", "menu right column size")
src = replace_once(src, """    contentsRect.setRight(arrowRect.left() - Metrics::MenuItem_ItemSpacing - 1);
""", """    if (menuItemOption->menuItemType == QStyleOptionMenuItem::SubMenu) {
        contentsRect.setRight(arrowRect.left() - Metrics::MenuItem_ItemSpacing - 1);
    } else {
        contentsRect.setRight(contentsRect.right() - 11); // Crestline: the kit's shortcut ends 11px inside the highlight
    }
""", "menu shortcut edge")
src = replace_once(src, """    // deal with separators
    if (menuItemOption->menuItemType == QStyleOptionMenuItem::Separator) {
        auto contentsRect = rect.adjusted(Metrics::MenuItem_MarginWidth, 0, -Metrics::MenuItem_MarginWidth, 0);
""", """    // deal with separators
    if (menuItemOption->menuItemType == QStyleOptionMenuItem::Separator) {
        auto contentsRect = rect.adjusted(12, 0, -12, 0); // Crestline: the kit's separator runs from 16px in (the menu's own margin is 4)
""", "menu separator inset")
src = replace_once(src, """        CheckBoxState state(menuItemOption->checked ? CheckOn : CheckOff);
        _helper->renderCheckBoxBackground(painter, checkBoxRect, palette, state, false, sunken);
        _helper->renderCheckBox(painter, checkBoxRect, palette, selected, state, state, false, sunken);
""", """        CheckBoxState state(menuItemOption->checked ? CheckOn : CheckOff);
        // Crestline: a bare check mark in the text colour (white on the highlighted row), as in
        // macOS menus; no box behind it.
        QPalette mark(palette);
        mark.setColor(QPalette::HighlightedText, palette.color(selected ? QPalette::HighlightedText : QPalette::WindowText));
        _helper->renderCheckBox(painter, checkBoxRect, mark, selected, state, state, false, sunken);
""", "menu check mark")
src = replace_once(src, """        const bool active(menuItemOption->checked);
        _helper->renderRadioButtonBackground(painter, checkBoxRect, palette, active ? RadioOn : RadioOff, false, sunken);
        _helper->renderRadioButton(painter, checkBoxRect, palette, selected, active ? RadioOn : RadioOff, false, sunken);
""", """        const bool active(menuItemOption->checked);
        // Crestline: a bare dot in the text colour, as above; no circle behind it.
        QPalette mark(palette);
        mark.setColor(QPalette::HighlightedText, palette.color(selected ? QPalette::HighlightedText : QPalette::WindowText));
        _helper->renderRadioButton(painter, checkBoxRect, mark, selected, active ? RadioOn : RadioOff, false, sunken);
""", "menu radio mark")

# Scrollbar slider: draw the colour as given (50%, 70% under the pointer). Klassy scaled its alpha by
# 0.7 unless the pointer was over the scrollbar, which made the kit's 50% about 35%.
src = replace_once(src, """    if (StyleConfigData::animationsEnabled()) {
        color.setAlphaF(color.alphaF() * (0.7 + Metrics::Blend_Value * grooveAnimationOpacity));
    }
""", """    Q_UNUSED(grooveAnimationOpacity) // Crestline: the slider's colour as the kit's, no extra fade
""", "scrollbar handle alpha")

open(style_path, "w").write(src)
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
  # Only automoc's own output directories: the object directories under CMakeFiles share the name.
  find "$workdir/build" -type d \( -name CMakeFiles -prune \) -o \( -type d -name '*_autogen' -prune -exec rm -rf {} + \)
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
