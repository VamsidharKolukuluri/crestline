#pragma once

#include <KRunner/ResultsModel>
#include <QObject>
#include <QRectF>
#include <QWindow>
#include <qqmlregistration.h>

// KRunner's results model (the same search engine and plugins as KRunner), usable from QML.
struct ResultsModelForeign {
    Q_GADGET
    QML_FOREIGN(KRunner::ResultsModel)
    QML_NAMED_ELEMENT(ResultsModel)
};

// Things QML can't do on its own: KWin blur regions and reading Crestline's glass setting.
class SearchHelper : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    // "glossy" or "frosted", from ~/.config/crestlinerc (set by crestline-glass).
    Q_PROPERTY(QString glassStyle READ glassStyle CONSTANT)

public:
    explicit SearchHelper(QObject *parent = nullptr);

    // Asks KWin to blur (and apply glass to) what is behind `rect`, with its corners rounded by `radius`.
    Q_INVOKABLE void setBlurRegion(QWindow *window, const QRectF &rect, int radius);

    QString glassStyle() const;

private:
    QString m_glassStyle;
};
