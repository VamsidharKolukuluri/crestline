#include "appmodel.h"

#include <KApplicationTrader>
#include <KIO/ApplicationLauncherJob>
#include <QCollator>

namespace
{
// Apps that never appear in Launchpad: Launchpad itself, and a duplicate System Settings entry.
const QStringList hiddenApps = {QStringLiteral("org.crestline.launchpad"), QStringLiteral("kdesystemsettings")};

// Kept on the main page even though their categories say "System" (like Finder, App Store, Settings).
const QStringList mainPageApps = {QStringLiteral("org.kde.dolphin"), QStringLiteral("org.kde.discover"), QStringLiteral("systemsettings")};

// Categories whose apps belong in Utilities.
const QStringList utilityCategories = {
    QStringLiteral("System"),
    QStringLiteral("Development"),
    QStringLiteral("Monitor"),
    QStringLiteral("Security"),
    QStringLiteral("Settings"),
    QStringLiteral("Accessibility"),
    QStringLiteral("TerminalEmulator"),
    QStringLiteral("X-KDE-Utilities-PIM"),
    QStringLiteral("X-GNOME-Utilities"),
};

// Helpers whose categories don't give them away.
const QStringList utilityApps = {
    QStringLiteral("org.kde.contactprintthemeeditor"),
    QStringLiteral("org.kde.contactthemeeditor"),
    QStringLiteral("org.kde.headerthemeeditor"),
    QStringLiteral("org.kde.akonadiimportwizard"),
    QStringLiteral("org.kde.pimdataexporter"),
    QStringLiteral("org.kde.sieveeditor"),
    QStringLiteral("org.kde.ktnef"),
    QStringLiteral("org.kde.spectacle"),
    QStringLiteral("org.kde.plasma.emojier"),
    QStringLiteral("org.kde.kdeconnect.nonplasma"),
    QStringLiteral("org.kde.qrca"),
};
}

AppModel::AppModel(QObject *parent)
    : QAbstractListModel(parent)
{
    const auto services = KApplicationTrader::query([](const KService::Ptr &service) {
        return !service->noDisplay() && service->showInCurrentDesktop() && !service->exec().isEmpty()
            && !hiddenApps.contains(service->desktopEntryName());
    });
    for (const KService::Ptr &service : services) {
        (isUtility(service) ? m_utilities : m_apps).append(service);
    }

    QCollator collator;
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    collator.setNumericMode(true);
    const auto byName = [&collator](const KService::Ptr &a, const KService::Ptr &b) {
        return collator.compare(a->name(), b->name()) < 0;
    };
    std::sort(m_apps.begin(), m_apps.end(), byName);
    std::sort(m_utilities.begin(), m_utilities.end(), byName);

    refilter();
}

bool AppModel::isUtility(const KService::Ptr &service)
{
    const QString id = service->desktopEntryName();
    if (mainPageApps.contains(id)) {
        return false;
    }
    if (utilityApps.contains(id)) {
        return true;
    }
    const QStringList categories = service->categories();
    return std::any_of(categories.cbegin(), categories.cend(), [](const QString &category) {
        return utilityCategories.contains(category);
    });
}

int AppModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_visible.size();
}

QVariant AppModel::data(const QModelIndex &index, int role) const
{
    if (!checkIndex(index, CheckIndexOption::IndexIsValid)) {
        return {};
    }
    const Entry &entry = m_visible.at(index.row());
    switch (role) {
    case Qt::DisplayRole:
    case NameRole:
        return entry.name;
    case IconRole:
        return entry.service ? entry.service->icon() : QString();
    }
    return {};
}

QHash<int, QByteArray> AppModel::roleNames() const
{
    return {{NameRole, "name"}, {IconRole, "icon"}};
}

QString AppModel::filter() const
{
    return m_filter;
}

void AppModel::setFilter(const QString &filter)
{
    if (filter == m_filter) {
        return;
    }
    m_filter = filter;
    refilter();
    Q_EMIT filterChanged();
}

bool AppModel::utilitiesOnly() const
{
    return m_utilitiesOnly;
}

void AppModel::setUtilitiesOnly(bool utilitiesOnly)
{
    if (utilitiesOnly == m_utilitiesOnly) {
        return;
    }
    m_utilitiesOnly = utilitiesOnly;
    refilter();
    Q_EMIT utilitiesOnlyChanged();
}

int AppModel::count() const
{
    return m_visible.size();
}

int AppModel::revision() const
{
    return m_revision;
}

QVariantMap AppModel::get(int row) const
{
    if (row < 0 || row >= m_visible.size()) {
        return {};
    }
    const Entry &entry = m_visible.at(row);
    QVariantMap map = {{QStringLiteral("name"), entry.name}, {QStringLiteral("row"), row}, {QStringLiteral("isFolder"), !entry.service}};
    if (entry.service) {
        map.insert(QStringLiteral("icon"), entry.service->icon());
    } else {
        QStringList preview;
        for (const KService::Ptr &service : std::as_const(m_utilities)) {
            if (preview.size() == 9) {
                break;
            }
            preview.append(service->icon());
        }
        map.insert(QStringLiteral("preview"), preview);
    }
    return map;
}

void AppModel::launch(int row)
{
    if (row < 0 || row >= m_visible.size()) {
        return;
    }
    const Entry &entry = m_visible.at(row);
    if (!entry.service) {
        Q_EMIT folderRequested();
        return;
    }
    auto *job = new KIO::ApplicationLauncherJob(entry.service);
    connect(job, &KJob::result, this, &AppModel::launched);
    job->start();
}

void AppModel::refilter()
{
    const QString needle = m_filter.trimmed();
    const auto matches = [&needle](const KService::Ptr &service) {
        return service->name().contains(needle, Qt::CaseInsensitive) || service->genericName().contains(needle, Qt::CaseInsensitive)
            || service->keywords().join(QLatin1Char(' ')).contains(needle, Qt::CaseInsensitive);
    };

    beginResetModel();
    m_visible.clear();
    if (m_utilitiesOnly) {
        for (const KService::Ptr &service : std::as_const(m_utilities)) {
            m_visible.append({service, service->name()});
        }
    } else if (!needle.isEmpty()) {
        // Searching looks inside the folder too, so every app can be found by name.
        for (const auto *list : {&m_apps, &m_utilities}) {
            for (const KService::Ptr &service : *list) {
                if (matches(service)) {
                    m_visible.append({service, service->name()});
                }
            }
        }
    } else {
        bool folderPlaced = false;
        const QString folderName = tr("Utilities");
        QCollator collator;
        collator.setCaseSensitivity(Qt::CaseInsensitive);
        for (const KService::Ptr &service : std::as_const(m_apps)) {
            if (!folderPlaced && !m_utilities.isEmpty() && collator.compare(folderName, service->name()) < 0) {
                m_visible.append(Entry{KService::Ptr(), folderName});
                folderPlaced = true;
            }
            m_visible.append({service, service->name()});
        }
        if (!folderPlaced && !m_utilities.isEmpty()) {
            m_visible.append(Entry{KService::Ptr(), folderName});
        }
    }
    ++m_revision;
    endResetModel();
    Q_EMIT countChanged();
}
