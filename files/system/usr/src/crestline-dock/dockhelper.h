#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QRectF>
#include <QWindow>
#include <qqmlregistration.h>

// Things QML can't do on its own: input masks, KWin blur regions, starting programs, watching the Trash.
class DockHelper : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    // Whether the home Trash has anything in it (drives the full/empty Trash icon).
    Q_PROPERTY(bool trashFull READ trashFull NOTIFY trashFullChanged)
    // "glossy" or "frosted", from ~/.config/crestlinerc (set by crestline-glass).
    Q_PROPERTY(QString glassStyle READ glassStyle NOTIFY glassStyleChanged)
    // Counts icon theme changes (Dark Mode swaps Crestline for Crestline-Dark); the dock reloads its icons on each.
    Q_PROPERTY(int iconEpoch READ iconEpoch NOTIFY iconEpochChanged)

public:
    explicit DockHelper(QObject *parent = nullptr);

    // Only `rect` receives clicks; the rest of the window passes them through. An empty rect means the whole window.
    Q_INVOKABLE void setInputRegion(QWindow *window, const QRectF &rect);
    // Asks KWin to blur (and apply glass to) what is behind `rect`.
    Q_INVOKABLE void setBlurRegion(QWindow *window, const QRectF &rect);
    // Starts `program` (e.g. crestline-launchpad) as an independent process.
    Q_INVOKABLE bool startDetached(const QString &program);
    // Permanently deletes everything in the Trash. TrashAlert.qml asks first.
    Q_INVOKABLE void emptyTrashNow();

    bool trashFull() const;
    QString glassStyle() const;
    int iconEpoch() const;

Q_SIGNALS:
    void trashFullChanged();
    void glassStyleChanged();
    void iconEpochChanged();

private:
    void updateTrash();
    void updateGlassStyle();

    QString m_trashFiles;
    QFileSystemWatcher m_watcher;
    bool m_trashFull = false;
    QString m_configFile;
    QFileSystemWatcher m_configWatcher;
    QString m_glassStyle = QStringLiteral("glossy");
    int m_iconEpoch = 0;
};
