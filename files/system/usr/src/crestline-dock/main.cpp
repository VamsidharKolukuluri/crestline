// Crestline Dock: a macOS-style dock for KDE Plasma (Wayland), drawn as a layer-shell surface.
#include <LayerShellQt/Window>
#include <QApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>

int main(int argc, char *argv[])
{
    // QApplication rather than QGuiApplication: the right-click menu is a QMenu (PlasmaExtras.Menu).
    QApplication app(argc, argv);
    // Settings (pinned apps) live in ~/.config/Crestline/crestline-dock.conf.
    QGuiApplication::setOrganizationName(QStringLiteral("Crestline"));
    QGuiApplication::setApplicationName(QStringLiteral("crestline-dock"));
    // Must match org.crestline.dock.desktop: KWin grants the window-management protocol based on it.
    QGuiApplication::setDesktopFileName(QStringLiteral("org.crestline.dock"));

    QQmlApplicationEngine engine;
    engine.loadFromModule("Crestline.Dock", "Main");
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    auto *layer = LayerShellQt::Window::get(window);
    layer->setScope(QStringLiteral("dock")); // KWin treats the "dock" scope as a dock (blur, glass)
    layer->setLayer(LayerShellQt::Window::LayerTop);
    layer->setAnchors(LayerShellQt::Window::AnchorBottom);
    layer->setExclusiveZone(window->property("exclusiveZone").toInt());
    layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);

    window->show();
    return app.exec();
}
