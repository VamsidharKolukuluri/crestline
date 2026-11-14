// About This Computer: a small window with the computer's name and main specs, like macOS's
// About This Mac. "More Info…" opens KDE's Info Center for everything else.
#include <QDir>
#include <QGuiApplication>
#include <QLockFile>
#include <QQmlApplicationEngine>
#include <QStandardPaths>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("crestline-about"));
    // No display name: Qt would append it to the window title, which stays blank like About This Mac's.
    // The menu bar and dock take the name from the desktop file.
    QGuiApplication::setDesktopFileName(QStringLiteral("org.crestline.about"));

    // One window at a time.
    QLockFile lock(QDir(QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation)).filePath(QStringLiteral("crestline-about.lock")));
    if (!lock.tryLock(0)) {
        return 0;
    }

    QQmlApplicationEngine engine;
    engine.loadFromModule("Crestline.About", "Main");
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    return app.exec();
}
