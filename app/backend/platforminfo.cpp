#include "platforminfo.h"

#include <QFile>
#include <QString>
#include <QByteArray>
#include <QtGlobal>

namespace {

#ifdef Q_OS_LINUX
QByteArray readSysFile(const char* path)
{
    QFile f(QString::fromLatin1(path));
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return QByteArray();
    }
    return f.readAll().trimmed();
}
#endif

bool detectSteamDeck()
{
#ifdef Q_OS_LINUX
    if (qEnvironmentVariableIsSet("SteamDeck")) {
        return true;
    }
    QByteArray product = readSysFile("/sys/devices/virtual/dmi/id/product_name");
    return product == "Jupiter" || product == "Galileo";
#else
    return false;
#endif
}

bool detectGamescope()
{
#ifdef Q_OS_LINUX
    if (!qEnvironmentVariableIsEmpty("GAMESCOPE_WAYLAND_DISPLAY")) {
        return true;
    }
    return qgetenv("XDG_CURRENT_DESKTOP").toLower() == "gamescope";
#else
    return false;
#endif
}

bool detectSteamOS()
{
#ifdef Q_OS_LINUX
    QByteArray osRelease = readSysFile("/etc/os-release");
    for (const QByteArray& line : osRelease.split('\n')) {
        if (line.startsWith("ID=")) {
            QByteArray id = line.mid(3).trimmed();
            if (id.startsWith('"') && id.endsWith('"') && id.size() >= 2) {
                id = id.mid(1, id.size() - 2);
            }
            return id == "steamos";
        }
    }
    return false;
#else
    return false;
#endif
}

} // namespace

bool PlatformInfo::isSteamDeck()
{
    static const bool value = detectSteamDeck();
    return value;
}

bool PlatformInfo::isGamescope()
{
    static const bool value = detectGamescope();
    return value;
}

bool PlatformInfo::isSteamOS()
{
    static const bool value = detectSteamOS();
    return value;
}

bool PlatformInfo::isConsoleSession()
{
    return isSteamDeck() || isGamescope();
}
