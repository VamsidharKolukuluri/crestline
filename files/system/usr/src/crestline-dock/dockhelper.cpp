#include "dockhelper.h"

#include <KWindowEffects>
#include <QProcess>
#include <QRegion>

void DockHelper::setInputRegion(QWindow *window, const QRectF &rect)
{
    if (window) {
        window->setMask(rect.isEmpty() ? QRegion() : QRegion(rect.toAlignedRect()));
    }
}

void DockHelper::setBlurRegion(QWindow *window, const QRectF &rect)
{
    if (window) {
        KWindowEffects::enableBlurBehind(window, !rect.isEmpty(), QRegion(rect.toAlignedRect()));
    }
}

bool DockHelper::startDetached(const QString &program)
{
    return QProcess::startDetached(program, {});
}
