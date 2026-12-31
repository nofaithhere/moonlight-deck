#pragma once

#include <QObject>
#include <QEvent>
#include <QElapsedTimer>
#include <QSet>
#include <QVector>

class QWindow;

// Drops native keyboard events that duplicate a synthetic key the gamepad
// navigator just sent. Under Steam Input (gamescope / Big Picture) a gamepad
// button can arrive twice: once via SDL (which we translate to a Qt key) and
// once as an emulated keyboard key. Without this, one press of B pops two
// views and lands in the quit dialog.
//
// Set MOONLIGHT_INPUT_DEBUG=1 to log every key event with its source.
class InputDedupFilter : public QObject
{
    Q_OBJECT

public:
    // Install on the root window. Safe to call once per window.
    static void install(QWindow* window);

    // Called by SdlGamepadKeyNavigation around its synthetic sendEvent().
    class SyntheticScope
    {
    public:
        SyntheticScope(QEvent::Type type, Qt::Key key);
        ~SyntheticScope();
    };

    static bool debugEnabled();

protected:
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    explicit InputDedupFilter(QObject* parent);

    struct SyntheticKey {
        Qt::Key key;
        qint64 timeMs;
    };

    static InputDedupFilter* instance();
    void noteSynthetic(QEvent::Type type, Qt::Key key);
    bool matchesRecentSynthetic(Qt::Key key, qint64 nowMs);

    static constexpr qint64 DEDUP_WINDOW_MS = 100;
    static constexpr int HISTORY_SIZE = 16;

    QElapsedTimer m_Clock;
    QVector<SyntheticKey> m_RecentPresses;
    QSet<int> m_SuppressedKeys;
    int m_SyntheticDepth = 0;
    bool m_Debug = false;
};
