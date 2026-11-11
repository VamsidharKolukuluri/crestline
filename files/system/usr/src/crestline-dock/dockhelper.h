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

public:
    explicit DockHelper(QObject *parent = nullptr);

    // Only `rect` receives clicks; the rest of the window passes them through. An empty rect means the whole window.
    Q_INVOKABLE void setInputRegion(QWindow *window, const QRectF &rect);
    // Asks KWin to blur (and apply glass to) what is behind `rect`.
    Q_INVOKABLE void setBlurRegion(QWindow *window, const QRectF &rect);
    // Starts `program` (e.g. crestline-launchpad) as an independent process.
    Q_INVOKABLE bool startDetached(const QString &program);
    // Asks for confirmation, then permanently deletes everything in the Trash.
    Q_INVOKABLE void emptyTrash();

    bool trashFull() const;

Q_SIGNALS:
    void trashFullChanged();

private:
    void updateTrash();

    QString m_trashFiles;
    QFileSystemWatcher m_watcher;
    bool m_trashFull = false;
};
