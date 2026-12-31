#include "inputdedupfilter.h"

#include <QCoreApplication>
#include <QKeyEvent>
#include <QWindow>
#include <QDebug>

static InputDedupFilter* s_Instance = nullptr;

InputDedupFilter::InputDedupFilter(QObject* parent)
    : QObject(parent)
{
    m_Clock.start();
    m_Debug = debugEnabled();
    m_RecentPresses.reserve(HISTORY_SIZE);
}

bool InputDedupFilter::debugEnabled()
{
    static const bool enabled = qEnvironmentVariableIntValue("MOONLIGHT_INPUT_DEBUG") != 0;
    return enabled;
}

InputDedupFilter* InputDedupFilter::instance()
{
    if (s_Instance == nullptr) {
        // Parent to the application so it lives until shutdown
        s_Instance = new InputDedupFilter(QCoreApplication::instance());
    }
    return s_Instance;
}

void InputDedupFilter::install(QWindow* window)
{
    if (window == nullptr) {
        return;
    }
    window->installEventFilter(instance());
    if (debugEnabled()) {
        qInfo() << "InputDedupFilter installed on" << window;
    }
}

InputDedupFilter::SyntheticScope::SyntheticScope(QEvent::Type type, Qt::Key key)
{
    InputDedupFilter* f = InputDedupFilter::instance();
    f->m_SyntheticDepth++;
    f->noteSynthetic(type, key);
}

InputDedupFilter::SyntheticScope::~SyntheticScope()
{
    InputDedupFilter::instance()->m_SyntheticDepth--;
}

void InputDedupFilter::noteSynthetic(QEvent::Type type, Qt::Key key)
{
    qint64 now = m_Clock.elapsed();
    if (type == QEvent::KeyPress) {
        if (m_RecentPresses.size() >= HISTORY_SIZE) {
            m_RecentPresses.removeFirst();
        }
        m_RecentPresses.append({key, now});
    }
    if (m_Debug) {
        qInfo().nospace() << "input: synthetic " << (type == QEvent::KeyPress ? "press" : "release")
                          << " key=0x" << Qt::hex << int(key) << Qt::dec << " t=" << now;
    }
}

bool InputDedupFilter::matchesRecentSynthetic(Qt::Key key, qint64 nowMs)
{
    for (int i = m_RecentPresses.size() - 1; i >= 0; i--) {
        const SyntheticKey& sk = m_RecentPresses[i];
        if (nowMs - sk.timeMs > DEDUP_WINDOW_MS) {
            break;
        }
        if (sk.key == key) {
            return true;
        }
    }
    return false;
}

bool InputDedupFilter::eventFilter(QObject* watched, QEvent* event)
{
    if (event->type() != QEvent::KeyPress && event->type() != QEvent::KeyRelease) {
        return QObject::eventFilter(watched, event);
    }

    // Our own synthetic events pass straight through
    if (m_SyntheticDepth > 0) {
        return false;
    }

    QKeyEvent* ke = static_cast<QKeyEvent*>(event);
    Qt::Key key = static_cast<Qt::Key>(ke->key());
    qint64 now = m_Clock.elapsed();
    bool drop = false;

    if (event->type() == QEvent::KeyPress) {
        if (!ke->isAutoRepeat() && matchesRecentSynthetic(key, now)) {
            drop = true;
            m_SuppressedKeys.insert(int(key));
        }
        else if (ke->isAutoRepeat() && m_SuppressedKeys.contains(int(key))) {
            // Keep swallowing repeats of a key whose press we dropped
            drop = true;
        }
    }
    else {
        // Drop the release that pairs with a dropped press, however late it arrives
        drop = m_SuppressedKeys.remove(int(key));
    }

    if (m_Debug) {
        qInfo().nospace() << "input: native " << (event->type() == QEvent::KeyPress ? "press" : "release")
                          << " key=0x" << Qt::hex << int(key) << Qt::dec
                          << " repeat=" << ke->isAutoRepeat()
                          << " t=" << now << " dropped=" << drop;
    }

    return drop;
}
