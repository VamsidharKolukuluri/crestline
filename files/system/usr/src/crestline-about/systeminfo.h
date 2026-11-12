#pragma once

#include <QObject>
#include <QString>
#include <qqmlregistration.h>

// What About This Computer shows, read once from the system.
class SystemInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString computer MEMBER m_computer CONSTANT)
    Q_PROPERTY(QString maker MEMBER m_maker CONSTANT)
    Q_PROPERTY(QString processor MEMBER m_processor CONSTANT)
    Q_PROPERTY(QString memory MEMBER m_memory CONSTANT)
    Q_PROPERTY(QString graphics MEMBER m_graphics CONSTANT)
    Q_PROPERTY(QString storage MEMBER m_storage CONSTANT)
    Q_PROPERTY(QString system MEMBER m_system CONSTANT)

public:
    explicit SystemInfo(QObject *parent = nullptr);

    // Opens KDE's Info Center, for everything this window doesn't show.
    Q_INVOKABLE void openInfoCenter() const;

private:
    QString m_computer;
    QString m_maker;
    QString m_processor;
    QString m_memory;
    QString m_graphics;
    QString m_storage;
    QString m_system;
};
