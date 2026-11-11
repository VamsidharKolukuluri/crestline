// Crestline Launchpad: a full-screen grid of apps over the blurred desktop, like macOS Launchpad.
#include <KWindowEffects>
#include <LayerShellQt/Window>
#include <QDir>
#include <QGuiApplication>
#include <QLockFile>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QStandardPaths>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("crestline-launchpad"));
    QGuiApplication::setDesktopFileName(QStringLiteral("org.crestline.launchpad"));

    // One Launchpad at a time: a second launch (dock click, shortcut) while it is open does nothing.
    QLockFile lock(QDir(QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation)).filePath(QStringLiteral("crestline-launchpad.lock")));
    if (!lock.tryLock(0)) {
        return 0;
    }

    QQmlApplicationEngine engine;
    engine.loadFromModule("Crestline.Launchpad", "Main");
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    auto *layer = LayerShellQt::Window::get(window);
    layer->setScope(QStringLiteral("launchpad"));
    layer->setLayer(LayerShellQt::Window::LayerOverlay);
    layer->setAnchors(LayerShellQt::Window::Anchors(LayerShellQt::Window::AnchorTop | LayerShellQt::Window::AnchorBottom
                                                    | LayerShellQt::Window::AnchorLeft | LayerShellQt::Window::AnchorRight));
    layer->setExclusiveZone(-1); // cover the menu bar and dock too
    layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityExclusive);

    window->show();
    KWindowEffects::enableBlurBehind(window, true); // whole screen: the desktop shows through frosted
    return app.exec();
}
