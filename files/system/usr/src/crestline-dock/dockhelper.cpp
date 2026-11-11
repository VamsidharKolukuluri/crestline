#include "dockhelper.h"

#include <KWindowEffects>
#include <QDir>
#include <QProcess>
#include <QRegion>
#include <QStandardPaths>

DockHelper::DockHelper(QObject *parent)
    : QObject(parent)
    , m_trashFiles(QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/Trash/files"))
{
    // Watch the data dir too, so a Trash folder that doesn't exist yet is picked up once created.
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &DockHelper::updateTrash);
    updateTrash();
}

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

bool DockHelper::trashFull() const
{
    return m_trashFull;
}

void DockHelper::updateTrash()
{
    const QStringList paths = {QFileInfo(m_trashFiles).path(), m_trashFiles};
    for (const QString &path : paths) {
        if (QFileInfo::exists(path) && !m_watcher.directories().contains(path)) {
            m_watcher.addPath(path);
        }
    }

    const bool full = !QDir(m_trashFiles).isEmpty(QDir::AllEntries | QDir::NoDotAndDotDot | QDir::Hidden | QDir::System);
    if (full != m_trashFull) {
        m_trashFull = full;
        Q_EMIT trashFullChanged();
    }
}
