#include "searchhelper.h"

#include <KWindowEffects>
#include <QRegion>
#include <QSettings>
#include <QStandardPaths>
#include <algorithm>
#include <cmath>

namespace
{
// A rounded rectangle as a region: one-pixel rows through the corners, a plain rectangle between.
QRegion roundedRegion(const QRect &rect, int radius)
{
    radius = std::min({radius, rect.width() / 2, rect.height() / 2});
    QRegion region(rect.adjusted(0, radius, 0, -radius));
    for (int i = 0; i < radius; ++i) {
        const double dy = radius - i - 0.5;
        const int inset = radius - int(std::lround(std::sqrt(double(radius * radius) - dy * dy)));
        region += QRect(rect.left() + inset, rect.top() + i, rect.width() - 2 * inset, 1);
        region += QRect(rect.left() + inset, rect.bottom() - i, rect.width() - 2 * inset, 1);
    }
    return region;
}
}

SearchHelper::SearchHelper(QObject *parent)
    : QObject(parent)
{
    // Search is open for seconds at a time, so the setting is read once rather than watched.
    const QString configFile = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/crestlinerc");
    m_glassStyle = QSettings(configFile, QSettings::IniFormat).value(QStringLiteral("Appearance/Glass"), QStringLiteral("glossy")).toString();
}

void SearchHelper::setBlurRegion(QWindow *window, const QRectF &rect, int radius)
{
    if (window) {
        KWindowEffects::enableBlurBehind(window, !rect.isEmpty(), roundedRegion(rect.toAlignedRect(), radius));
    }
}

QString SearchHelper::glassStyle() const
{
    return m_glassStyle;
}
