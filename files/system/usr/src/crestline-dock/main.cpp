// Crestline Dock: a macOS-style dock for KDE Plasma (Wayland), drawn as a layer-shell surface.
#include <LayerShellQt/Window>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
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
