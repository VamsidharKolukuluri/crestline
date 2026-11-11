#pragma once

#include <KService>
#include <QAbstractListModel>
#include <qqmlregistration.h>

// Installed apps (as shown in menus), sorted by name and filtered by the search text.
class AppModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString filter READ filter WRITE setFilter NOTIFY filterChanged)
    // Changes whenever the visible list changes, so QML can rebuild tiles that read rows with get().
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(int revision READ revision NOTIFY countChanged)

public:
    enum Roles {
        NameRole = Qt::UserRole + 1,
        IconRole,
    };

    explicit AppModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString filter() const;
    void setFilter(const QString &filter);
    int count() const;
    int revision() const;

    // {name, icon, row} for the app at `row`, or an empty map.
    Q_INVOKABLE QVariantMap get(int row) const;
    Q_INVOKABLE void launch(int row);

Q_SIGNALS:
    void filterChanged();
    void countChanged();
    // Emitted once the launch request has been handed off, so Launchpad can close.
    void launched();

private:
    void refilter();

    QList<KService::Ptr> m_all;
    QList<KService::Ptr> m_visible;
    QString m_filter;
    int m_revision = 0;
};
