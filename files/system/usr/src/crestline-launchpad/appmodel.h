#pragma once

#include <KService>
#include <QAbstractListModel>
#include <qqmlregistration.h>

// Installed apps (as shown in menus), sorted by name and filtered by the search text.
// System and developer tools are gathered into a Utilities folder, as on macOS: the main view shows
// one folder tile for them, and a second instance with utilitiesOnly set lists the folder's contents.
class AppModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString filter READ filter WRITE setFilter NOTIFY filterChanged)
    Q_PROPERTY(bool utilitiesOnly READ utilitiesOnly WRITE setUtilitiesOnly NOTIFY utilitiesOnlyChanged)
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
    bool utilitiesOnly() const;
    void setUtilitiesOnly(bool utilitiesOnly);
    int count() const;
    int revision() const;

    // {name, icon, row, isFolder, preview} for `row`; preview lists up to 9 icons inside a folder.
    Q_INVOKABLE QVariantMap get(int row) const;
    // Launches the app at `row`; for the folder tile, emits folderRequested instead.
    Q_INVOKABLE void launch(int row);

Q_SIGNALS:
    void filterChanged();
    void utilitiesOnlyChanged();
    void countChanged();
    // Emitted once the launch request has been handed off, so Launchpad can close.
    void launched();
    void folderRequested();

private:
    struct Entry {
        KService::Ptr service; // null for the folder tile
        QString name;
    };

    static bool isUtility(const KService::Ptr &service);
    void refilter();

    QList<KService::Ptr> m_apps;
    QList<KService::Ptr> m_utilities;
    QList<Entry> m_visible;
    QString m_filter;
    bool m_utilitiesOnly = false;
    int m_revision = 0;
};
