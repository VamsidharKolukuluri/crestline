#include "appmodel.h"

#include <KApplicationTrader>
#include <KIO/ApplicationLauncherJob>
#include <QCollator>

AppModel::AppModel(QObject *parent)
    : QAbstractListModel(parent)
{
    m_all = KApplicationTrader::query([](const KService::Ptr &service) {
        return !service->noDisplay() && service->showInCurrentDesktop() && !service->exec().isEmpty();
    });

    QCollator collator;
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    collator.setNumericMode(true);
    std::sort(m_all.begin(), m_all.end(), [&collator](const KService::Ptr &a, const KService::Ptr &b) {
        return collator.compare(a->name(), b->name()) < 0;
    });

    refilter();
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
    const KService::Ptr &service = m_visible.at(index.row());
    switch (role) {
    case Qt::DisplayRole:
    case NameRole:
        return service->name();
    case IconRole:
        return service->icon();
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
    const KService::Ptr &service = m_visible.at(row);
    return {{QStringLiteral("name"), service->name()}, {QStringLiteral("icon"), service->icon()}, {QStringLiteral("row"), row}};
}

void AppModel::launch(int row)
{
    if (row < 0 || row >= m_visible.size()) {
        return;
    }
    auto *job = new KIO::ApplicationLauncherJob(m_visible.at(row));
    connect(job, &KJob::result, this, &AppModel::launched);
    job->start();
}

void AppModel::refilter()
{
    const QString needle = m_filter.trimmed();
    beginResetModel();
    if (needle.isEmpty()) {
        m_visible = m_all;
    } else {
        m_visible.clear();
        for (const KService::Ptr &service : std::as_const(m_all)) {
            const bool matches = service->name().contains(needle, Qt::CaseInsensitive)
                || service->genericName().contains(needle, Qt::CaseInsensitive)
                || service->keywords().join(QLatin1Char(' ')).contains(needle, Qt::CaseInsensitive);
            if (matches) {
                m_visible.append(service);
            }
        }
    }
    ++m_revision;
    endResetModel();
    Q_EMIT countChanged();
}
