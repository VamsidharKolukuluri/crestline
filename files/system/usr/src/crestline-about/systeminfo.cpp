#include "systeminfo.h"

#include <QFile>
#include <QOffscreenSurface>
#include <QOpenGLContext>
#include <QOpenGLFunctions>
#include <QProcess>
#include <QRegularExpression>
#include <QStorageInfo>
#include <QThread>
#include <cmath>

namespace
{
QString readFile(const QString &path)
{
    QFile file(path);
    return file.open(QIODevice::ReadOnly) ? QString::fromUtf8(file.readAll()).trimmed() : QString();
}

// The first "key: value" (or key=value) line in `text` whose key is `key`.
QString field(const QString &text, const QString &key, QChar separator = QLatin1Char(':'))
{
    for (const QString &line : text.split(QLatin1Char('\n'))) {
        const int at = line.indexOf(separator);
        if (at > 0 && line.left(at).trimmed() == key) {
            QString value = line.mid(at + 1).trimmed();
            if (value.startsWith(QLatin1Char('"')) && value.endsWith(QLatin1Char('"'))) {
                value = value.mid(1, value.size() - 2);
            }
            return value;
        }
    }
    return {};
}

// "1.2 TB" / "512 GB": decimal units, as disk makers (and macOS) count them.
QString decimalSize(qint64 bytes)
{
    const double gb = bytes / 1e9;
    return gb >= 1000 ? QStringLiteral("%1 TB").arg(gb / 1000, 0, 'f', 1) : QStringLiteral("%1 GB").arg(std::lround(gb));
}

QString processorName()
{
    const QString cpuinfo = readFile(QStringLiteral("/proc/cpuinfo"));
    QString name = field(cpuinfo, QStringLiteral("model name"));
    if (name.isEmpty()) { // ARM: /proc/cpuinfo has no model name; lscpu knows the core names
        QProcess lscpu;
        lscpu.start(QStringLiteral("lscpu"), {});
        lscpu.waitForFinished(2000);
        name = field(QString::fromUtf8(lscpu.readAllStandardOutput()), QStringLiteral("Model name"));
    }
    // Trademark clutter and clock speeds read as noise: "Intel(R) Core(TM) i7 CPU @ 2.1GHz" -> "Intel Core i7".
    name.remove(QRegularExpression(QStringLiteral(R"(\((R|TM|tm|r)\)|\s+CPU|\s*@.*$|\s+with .*$)")));
    name = name.simplified();
    const int cores = QThread::idealThreadCount();
    if (name.isEmpty() || name == QLatin1String("-")) {
        return QStringLiteral("%1-core processor").arg(cores);
    }
    return QStringLiteral("%1 · %2 cores").arg(name).arg(cores);
}

QString graphicsName()
{
    QOffscreenSurface surface;
    surface.create();
    QOpenGLContext context;
    if (!context.create() || !context.makeCurrent(&surface)) {
        return QStringLiteral("Unknown");
    }
    QString renderer = QString::fromUtf8(reinterpret_cast<const char *>(context.functions()->glGetString(GL_RENDERER)));
    context.doneCurrent();
    // Drop driver detail in parentheses: "AMD Radeon 780M (radeonsi, gfx1103, LLVM 19...)" -> "AMD Radeon 780M".
    renderer.remove(QRegularExpression(QStringLiteral(R"(\s*\(.*\)\s*$)")));
    if (renderer.startsWith(QLatin1String("llvmpipe"))) {
        return QStringLiteral("Software rendering (no graphics driver)");
    }
    return renderer.simplified();
}
}

SystemInfo::SystemInfo(QObject *parent)
    : QObject(parent)
{
    m_computer = readFile(QStringLiteral("/sys/class/dmi/id/product_name"));
    m_maker = readFile(QStringLiteral("/sys/class/dmi/id/sys_vendor"));
    if (m_computer.isEmpty()) { // ARM laptops describe themselves in the device tree instead
        m_computer = readFile(QStringLiteral("/proc/device-tree/model")).remove(QChar(0));
    }
    if (m_computer.isEmpty() || m_computer.contains(QLatin1String("To be filled"), Qt::CaseInsensitive)) {
        m_computer = QStringLiteral("This Computer");
    }
    if (m_maker.contains(QLatin1String("To be filled"), Qt::CaseInsensitive)) {
        m_maker.clear();
    }

    m_processor = processorName();

    // Installed memory: MemTotal is a little under it (the kernel keeps some), so round up.
    const double kib = field(readFile(QStringLiteral("/proc/meminfo")), QStringLiteral("MemTotal")).split(QLatin1Char(' ')).value(0).toDouble();
    m_memory = QStringLiteral("%1 GB").arg(std::ceil(kib / 1024 / 1024));

    m_graphics = graphicsName();

    const QStorageInfo root = QStorageInfo::root();
    m_storage = QStringLiteral("%1 · %2 available").arg(decimalSize(root.bytesTotal()), decimalSize(root.bytesAvailable()));

    const QString osRelease = readFile(QStringLiteral("/etc/os-release"));
    const QString name = field(osRelease, QStringLiteral("NAME"), QLatin1Char('='));
    const QString version = field(osRelease, QStringLiteral("VERSION_ID"), QLatin1Char('='));
    m_system = QStringLiteral("%1 %2").arg(name.isEmpty() ? QStringLiteral("Crestline") : name, version).trimmed();
}

void SystemInfo::openInfoCenter() const
{
    QProcess::startDetached(QStringLiteral("kinfocenter"), {});
}
