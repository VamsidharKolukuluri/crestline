#include "dockhelper.h"

#include <KIconLoader>
#include <KWindowEffects>
#include <QDir>
#include <QProcess>
#include <QRegion>
#include <QSettings>
#include <QStandardPaths>

DockHelper::DockHelper(QObject *parent)
    : QObject(parent)
    , m_trashFiles(QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/Trash/files"))
    , m_configFile(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/crestlinerc"))
{
    // Watch the data dir too, so a Trash folder that doesn't exist yet is picked up once created.
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &DockHelper::updateTrash);
    updateTrash();

    // kwriteconfig6 replaces the file rather than editing it, so watch the config dir as well.
    m_configWatcher.addPath(QFileInfo(m_configFile).path());
    connect(&m_configWatcher, &QFileSystemWatcher::directoryChanged, this, &DockHelper::updateGlassStyle);
    connect(&m_configWatcher, &QFileSystemWatcher::fileChanged, this, &DockHelper::updateGlassStyle);
    updateGlassStyle();

    // Dark Mode switches the icon theme (Crestline <-> Crestline-Dark). Touching the global loader
    // here subscribes this process to the change notice; the dock's icons reload on each one.
    const auto bump = [this] {
        ++m_iconEpoch;
        Q_EMIT iconEpochChanged();
    };
    connect(KIconLoader::global(), &KIconLoader::iconChanged, this, bump);
    connect(KIconLoader::global(), &KIconLoader::iconLoaderSettingsChanged, this, bump);
}

int DockHelper::iconEpoch() const
{
    return m_iconEpoch;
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

void DockHelper::emptyTrashNow()
{
    QProcess::startDetached(QStringLiteral("ktrash6"), {QStringLiteral("--empty")});
}

QString DockHelper::glassStyle() const
{
    return m_glassStyle;
}

void DockHelper::updateGlassStyle()
{
    if (QFileInfo::exists(m_configFile) && !m_configWatcher.files().contains(m_configFile)) {
        m_configWatcher.addPath(m_configFile);
    }
    const QString style = QSettings(m_configFile, QSettings::IniFormat).value(QStringLiteral("Appearance/Glass"), QStringLiteral("glossy")).toString();
    if (style != m_glassStyle) {
        m_glassStyle = style;
        Q_EMIT glassStyleChanged();
    }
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
