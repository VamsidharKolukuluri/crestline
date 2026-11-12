// Crestline Search: a Spotlight-style search bar over the desktop (Cmd+Space). The results come from
// KRunner, so every KRunner plugin works here: apps, files, settings, calculations, units and so on.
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

    // The shortcut toggles: launching again while Search is open closes it, as Cmd+Space does on macOS.
    const QString socket = QDir(QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation)).filePath(QStringLiteral("crestline-spotlight"));
    QLocalSocket running;
    running.connectToServer(socket);
    if (running.waitForConnected(200)) {
        return 0; // the open one closes when we connect
    }
    QLocalServer::removeServer(socket);
    QLocalServer server;
    server.listen(socket);
    QObject::connect(&server, &QLocalServer::newConnection, &app, &QCoreApplication::quit);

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

    window->show();
    return app.exec();
}
