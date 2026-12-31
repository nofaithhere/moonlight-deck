#pragma once

#include "computermanager.h"
#include <atomic>
#include <QHash>
#include <QPair>
#include <QSet>
#include <QString>
#include <QThreadPool>
#include <QUrl>

class BoxArtManager : public QObject
{
    Q_OBJECT

    friend class NetworkBoxArtLoadTask;

public:
    explicit BoxArtManager(QObject *parent = nullptr);
    ~BoxArtManager();

    QUrl
    loadBoxArt(QSharedPointer<NvComputer> computer, NvApp& app);

    // True when the art we would show for this app is a generic placeholder
    // (our own no_app_image.png, a pending fetch, or a known GFE placeholder).
    // Lets QML overlay the app name and position badges without inspecting
    // Image.sourceSize, which no longer reflects the file once scaled decoding is on.
    bool
    isPlaceholder(QSharedPointer<NvComputer> computer, const NvApp& app);

    static
    void
    deleteBoxArt(QSharedPointer<NvComputer> computer);

signals:
    void
    boxArtLoadComplete(QSharedPointer<NvComputer> computer, NvApp app, QUrl image);

public slots:

private slots:
    void
    handleBoxArtLoadComplete(QSharedPointer<NvComputer> computer, NvApp app, QUrl image);

private:
    QUrl
    loadBoxArtFromNetwork(QSharedPointer<NvComputer> computer, int appId);

    QString
    getFilePathForBoxArt(QSharedPointer<NvComputer> computer, int appId) const;

    QString m_BoxArtDir;
    std::atomic<bool> m_Abort{false};
    QThreadPool m_ThreadPool;
    QSet<QPair<QString, int>> m_PendingFetches;
    QHash<QString, bool> m_PlaceholderCache; // cached file path -> is placeholder
};
