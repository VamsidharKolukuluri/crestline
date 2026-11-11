#pragma once

#include <QObject>
#include <QRectF>
#include <QWindow>
#include <qqmlregistration.h>

// Window plumbing QML can't do on its own: input masks and KWin blur regions.
class DockHelper : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    using QObject::QObject;

    // Only `rect` receives clicks; the rest of the window passes them through. An empty rect means the whole window.
    Q_INVOKABLE void setInputRegion(QWindow *window, const QRectF &rect);
    // Asks KWin to blur (and apply glass to) what is behind `rect`.
    Q_INVOKABLE void setBlurRegion(QWindow *window, const QRectF &rect);
    // Starts `program` (e.g. crestline-launchpad) as an independent process.
    Q_INVOKABLE bool startDetached(const QString &program);
};
