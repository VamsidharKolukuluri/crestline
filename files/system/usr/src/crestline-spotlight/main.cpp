// Crestline Search: a Spotlight-style search bar over the desktop (Cmd+Space). The results come from
// KRunner, so every KRunner plugin works here: apps, files, settings, calculations, units and so on.
//
// Like Spotlight, it stays running: `crestline-spotlight --background` starts it hidden at login, and
// each `crestline-spotlight` (the shortcut, the menu bar button) shows or hides that one. So it opens
// at once, already taking keys, with KRunner's plugins loaded. If none is running, the first launch
// becomes the running one and shows itself.
#include <LayerShellQt/Window>
#include <QApplication>
#include <QDir>
#include <QLocalServer>
#include <QLocalSocket>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QStandardPaths>

int main(int argc, char *argv[])
{
    // QApplication rather than QGuiApplication: some KRunner plugins use widgets.
    QApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("crestline-spotlight"));
    QGuiApplication::setDesktopFileName(QStringLiteral("org.crestline.spotlight"));
    // Hidden is its usual state, so don't quit when no window is showing, nor when KRunner's
    // background jobs finish (Qt quits windowless apps then).
    QGuiApplication::setQuitOnLastWindowClosed(false);
    QCoreApplication::setQuitLockEnabled(false);
    const bool background = app.arguments().contains(QStringLiteral("--background"));

    const QString socket = QDir(QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation)).filePath(QStringLiteral("crestline-spotlight"));
    QLocalSocket running;
    running.connectToServer(socket);
    if (running.waitForConnected(200)) {
        if (!background) {
            running.write("toggle\n");
            running.waitForBytesWritten(200);
        }
        return 0;
    }
    QLocalServer::removeServer(socket);
    QLocalServer server;
    server.listen(socket);

    QQmlApplicationEngine engine;
    engine.loadFromModule("Crestline.Spotlight", "Main");
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    auto *layer = LayerShellQt::Window::get(window);
    // The glass effect honours a blur area smaller than the window only for "dock" surfaces; for
    // others it blurs the whole screen. searchhelper.cpp rounds the area to match the panel.
    layer->setScope(QStringLiteral("dock"));
    layer->setLayer(LayerShellQt::Window::LayerOverlay);
    layer->setAnchors(LayerShellQt::Window::Anchors(LayerShellQt::Window::AnchorTop | LayerShellQt::Window::AnchorBottom
                                                    | LayerShellQt::Window::AnchorLeft | LayerShellQt::Window::AnchorRight));
    layer->setExclusiveZone(-1); // over the menu bar and dock; a click anywhere outside the panel closes it
    layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityExclusive);

    QObject::connect(&server, &QLocalServer::newConnection, window, [&server, window] {
        while (QLocalSocket *client = server.nextPendingConnection()) {
            QObject::connect(client, &QLocalSocket::readyRead, window, [client, window] {
                if (client->readAll().contains("toggle")) {
                    QMetaObject::invokeMethod(window, "toggle");
                }
            });
            QObject::connect(client, &QLocalSocket::disconnected, client, &QObject::deleteLater);
        }
    });

    if (!background) {
        QMetaObject::invokeMethod(window, "toggle");
    }
    return app.exec();
}
