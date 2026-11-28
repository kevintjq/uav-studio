#include "appearance_manager.h"
#include "clip_preview.h"
#include "replay_controller.h"
#include "video_reader.h"

#include <QElapsedTimer>
#include <QEventLoop>
#include <QGuiApplication>
#include <QPersistentModelIndex>
#include <QPointer>
#include <QProcess>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QThread>
#include <cmath>
#include <iostream>
#include <stdexcept>

namespace {
void check(bool value, const char *message) { if (!value) throw std::runtime_error(message); }
void wait(const std::function<bool()> &done)
{
    if (done()) return;
    QEventLoop loop; QTimer poll, deadline; poll.setInterval(1); deadline.setSingleShot(true);
    QObject::connect(&poll, &QTimer::timeout, &loop, [&] { if (done()) loop.quit(); });
    QObject::connect(&deadline, &QTimer::timeout, &loop, &QEventLoop::quit);
    poll.start(); deadline.start(8000); loop.exec();
    check(done(), "Video layer lifecycle operation did not settle");
}
void advanceEvents(int milliseconds)
{
    QEventLoop loop; QTimer::singleShot(milliseconds, &loop, &QEventLoop::quit); loop.exec();
}
ClipPreview *output(QObject &root, const QString &id)
{
    // Repeater owns its delegates through the visual tree, whose QObject
    // ownership can differ from parentItem(). Follow the actual item hierarchy.
    const auto find = [](QQuickItem *parent, const QString &name, const auto &self) -> QQuickItem * {
        if (!parent) return nullptr;
        if (parent->objectName() == name) return parent;
        for (auto *child : parent->childItems()) if (auto *match = self(child, name, self)) return match;
        return nullptr;
    };
    auto *layer = find(qobject_cast<QQuickItem *>(&root), "clip-" + id, find);
    return qobject_cast<ClipPreview *>(find(layer, "flightClipOutput", find));
}
QString idAt(const ReplayController &controller, int row)
{
    return controller.videoLayers().at(row).toMap().value("id").toString();
}
void fixture(const QString &path)
{
    QProcess process;
    process.start(QStandardPaths::findExecutable("ffmpeg"), {"-v", "error", "-y", "-f", "lavfi", "-i",
        "testsrc2=size=128x96:rate=24:duration=4", "-c:v", "libx264", "-crf", "0", path});
    check(process.waitForStarted() && process.waitForFinished(10000) && process.exitCode() == 0,
        "Cannot generate decodable lifecycle video fixture");
}

void synchronizationWorkflow(const QString &source, const QTemporaryDir &directory)
{
    // These clocks are controlled test inputs, not a claim of experimental event matching.
    const auto row = [](const QString &name, double ros, double video) {
        return QVariantMap{{"name", name}, {"ros", ros}, {"video", video}};
    };
    const auto near = [](double first, double second) { return std::abs(first - second) < 1.e-9; };
    const auto url = QUrl::fromLocalFile(source);
    ReplayController sync;
    sync.addVideo(url); sync.addVideo(url);
    const auto firstId = idAt(sync, 0), secondId = idAt(sync, 1);
    check(!firstId.isEmpty() && firstId != secondId, "Synchronization cameras need independent stable IDs");
    const QVariantList single{row("Takeoff · 起飞", 7.2, 12.5)};
    const auto beforePreview = sync.videoLayers();
    const auto singleFit = sync.previewVideoSync(single);
    check(singleFit.value("valid").toBool() && near(singleFit.value("intercept").toDouble(), 5.3) &&
        near(singleFit.value("scale").toDouble(), 1.) && sync.videoLayers() == beforePreview,
        "Fit preview must report +5.3 seconds without applying pending anchors");
    check(sync.applyVideoSync(0, single) && near(sync.rawVideoSeconds(0, 10.), 15.3) &&
        near(sync.rawVideoSeconds(1, 10.), 10.), "Applying one camera's anchor must not change another camera");
    sync.undo();
    check(near(sync.rawVideoSeconds(0, 10.), 10.), "Undo did not restore the original camera clock");
    sync.redo();
    check(near(sync.rawVideoSeconds(0, 10.), 15.3), "Redo did not restore the visual synchronization fit");
    const QVariantList dual{row("Start", 0., .1), row("End", 3., 3.106)};
    check(sync.applyVideoSync(0, dual) && near(sync.rawVideoSeconds(0, 1.5), 1.603),
        "Two-anchor controller synchronization did not correct drift");
    const QVariantList multi{row("Start", 0., .102), row("Turn · 转向", 1., 1.098), row("Land", 3., 3.104)};
    check(sync.applyVideoSync(0, multi), "Cannot apply a valid multi-anchor fit");
    const auto fitted = sync.videoLayers()[0].toMap();
    const auto names = fitted.value("anchorRows").toList();
    check(names.size() == 3 && names[1].toMap().value("name").toString() == "Turn · 转向" &&
        near(fitted.value("rate").toDouble(), 1.001) && near(fitted.value("syncIntercept").toDouble(), .1) &&
        near(fitted.value("syncRmse").toDouble(), std::sqrt(14. / 3.) * .001) &&
        near(fitted.value("syncMaxResidual").toDouble(), .003) &&
        near(sync.rawVideoSeconds(0, 1.5), 1.6015),
        "Controller metadata lost named anchors or fitted drift/residuals");
    const auto beforeInvalid = sync.videoLayers();
    const QVariantList duplicate{row("One", 1., 1.), row("Duplicate", 1., 2.)};
    check(!sync.previewVideoSync(duplicate).value("valid").toBool() &&
        !sync.applyVideoSync(0, duplicate) && sync.videoLayers() == beforeInvalid,
        "Invalid anchors must not modify live timing or camera metadata");
    check(sync.applyVideoSync(1, QVariantList{row("Other camera", 0., .7)}),
        "Cannot independently synchronize the second camera");
    sync.shiftVideoSync(0, .001);
    check(near(sync.rawVideoSeconds(0, 1.5), 1.6025) && near(sync.rawVideoSeconds(1, 1.5), 2.2),
        "Fine tuning has the wrong sign or changes another camera");
    sync.undo();
    check(near(sync.rawVideoSeconds(0, 1.5), 1.6015) && near(sync.rawVideoSeconds(1, 1.5), 2.2),
        "Undo fine tuning must retain the other camera's independent fit");
    sync.redo();
    check(near(sync.rawVideoSeconds(0, 1.5), 1.6025), "Redo fine tuning lost the fitted clock scale");

    sync.setVideoTrim(0, ".5", "3.5", "-.101");
    sync.seek(0.);
    check(sync.videoSeconds(0) < 0. && near(sync.rawVideoSeconds(0, 0.), .101),
        "Raw synchronization preview must be independent of editor trim visibility");
    sync.splitVideo(0, 1.);
    check(sync.videoClips()[0].timing.spans().size() == 2 && near(sync.rawVideoSeconds(0, 1.5), 1.6025),
        "Splitting video must not rewrite the raw source time mapping");
    sync.seek(1.5);
    ClipPreview preview;
    preview.setSource(url); preview.setSourceSeconds(sync.rawVideoSeconds(0, sync.position()));
    wait([&] { return preview.ready() && !preview.busy(); });
    replay::VideoReader reference(source);
    check(reference.select(sync.rawVideoSeconds(0, 1.5)) &&
        preview.sourcePts() == QString::number(reference.pts()) &&
        near(preview.actualSeconds(), reference.seconds),
        "Applied synchronization must select the exact shared-decoder PTS in real video bytes");

    const QVariantMap settings{{"selectedVideoId", secondId}, {"linked", true}, {"timelineZoom", 4.},
        {"timelineStart", -.2}, {"splitRatio", .45}};
    sync.setSynchronizationSettings(settings);
    sync.setVideoDuration(0, url, reference.duration());
    advanceEvents(20);
    check(sync.synchronizationSettings().value("selectedVideoId").toString() == secondId &&
        near(sync.rawVideoSeconds(0, 1.5), 1.6025) &&
        sync.videoLayers()[0].toMap().value("anchorRows").toList()[1].toMap().value("name").toString() == "Turn · 转向",
        "Asynchronous duration discovery must retain anchors and workspace preferences");
    const auto projectUrl = QUrl::fromLocalFile(directory.filePath("synchronized.uavstudio"));
    sync.saveProjectAs(projectUrl);
    ReplayController reloaded;
    reloaded.openProject(projectUrl);
    check(!reloaded.loading() && reloaded.videoLayers().size() == 2 &&
        idAt(reloaded, 0) == firstId && idAt(reloaded, 1) == secondId &&
        near(reloaded.rawVideoSeconds(0, 1.5), 1.6025) && near(reloaded.rawVideoSeconds(1, 1.5), 2.2) &&
        reloaded.videoClips()[0].timing.spans().size() == 2,
        "Saved project did not recover independent clock mappings and source clip ranges");
    const auto restoredSettings = reloaded.synchronizationSettings();
    for (auto it = settings.begin(); it != settings.end(); ++it)
        check(restoredSettings.value(it.key()) == it.value(), "Synchronization workspace preferences were not restored");
    check(reloaded.videoLayers()[0].toMap().value("anchorRows").toList()[1].toMap().value("name").toString() == "Turn · 转向",
        "Project reopening lost bilingual synchronization anchor names");
    reloaded.setVideoDuration(0, url, reference.duration());
    advanceEvents(20);
    check(near(reloaded.rawVideoSeconds(0, 1.5), 1.6025) &&
        reloaded.synchronizationSettings().value("selectedVideoId").toString() == secondId,
        "Metadata discovery after project reopening must preserve synchronization state");
    reloaded.resetVideoSync(0);
    check(near(reloaded.rawVideoSeconds(0, 1.5), 1.5) &&
        reloaded.videoLayers()[0].toMap().value("anchorRows").toList().isEmpty() &&
        near(reloaded.rawVideoSeconds(1, 1.5), 2.2),
        "Reset synchronization must clear one mapping without affecting the other camera or trims");
    reloaded.undo();
    check(near(reloaded.rawVideoSeconds(0, 1.5), 1.6025) &&
        reloaded.videoLayers()[0].toMap().value("anchorRows").toList().size() == 3,
        "Undo reset must recover all synchronization anchors and fitted drift");
    std::cout << "Controller synchronization: controlled single/dual/multi-anchor fits, invalid-edit protection, "
                 "independent cameras, trim/split separation, exact decoded PTS, undo/redo and project recovery verified.\n";
}
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    try {
        QTemporaryDir directory; check(directory.isValid(), "Cannot create lifecycle directory");
        // Model move/data changes must preserve identity, including during Undo insertion.
        VideoLayerListModel model; int resets = 0;
        QObject::connect(&model, &QAbstractItemModel::modelReset, &app, [&] { ++resets; });
        const QVariantMap first{{"id", "first"}}, second{{"id", "second"}}, third{{"id", "third"}};
        model.setLayers({first, second}); const QPersistentModelIndex retainedIndex(model.index(1));
        model.setLayers({second, third});
        check(retainedIndex.isValid() && retainedIndex.row() == 0 && resets == 0,
            "Adding/removing another video reset the retained model identity");
        auto changed = second; changed["offset"] = .5;
        model.setLayers({first, third, changed});
        check(retainedIndex.isValid() && retainedIndex.row() == 2 &&
            retainedIndex.data(VideoLayerListModel::VideoLayer).toMap() == changed && resets == 0,
            "Reordering/updating a video reset its model identity");

        const auto source = directory.filePath("lifecycle.mp4"); fixture(source);
        synchronizationWorkflow(source, directory);
        ReplayController controller;
        controller.addVideo(QUrl::fromLocalFile(source)); controller.addVideo(QUrl::fromLocalFile(source));
        const auto removedId = idAt(controller, 0), retainedId = idAt(controller, 1);
        controller.setVideoTrim(1, "0", "", "0.5"); controller.seek(1.5);
        AppearanceManager appearance(nullptr, directory.filePath("appearance.ini"));
        qmlRegisterType<ClipPreview>("UAVStudio", 1, 0, "ClipPreview");
        QQmlEngine engine; engine.rootContext()->setContextProperty("testReplay", &controller);
        engine.rootContext()->setContextProperty("appearance", &appearance);
        QQmlComponent component(&engine);
        const auto qmlDirectory = QUrl::fromLocalFile(QStringLiteral(NATIVE_QML_DIRECTORY) + '/').toString();
        component.setData((QStringLiteral(R"qml(
            import QtQuick
            import "%1" as Studio
            Item {
                id: host
                width: 640; height: 360
                property bool interactive: false
                property var layerItems: ({})
                function registerLayer(id, item) { layerItems[id] = item }
                function unregisterLayer(id, item) { if (layerItems[id] === item) delete layerItems[id] }
                Repeater {
                    model: testReplay.videoLayerModel
                    delegate: Studio.FlightClip {
                        required property int index
                        required property var videoLayer
                        objectName: "clip-" + videoLayer.id
                        controller: testReplay
                        footage: videoLayer
                        clipIndex: index
                        layout: testReplay.activeLayout
                        videoOnly: false; cloudOnly: false
                        sceneCanvas: host
                    }
                }
            }
        )qml").arg(qmlDirectory)).toUtf8(), QUrl("test:/video-layer-lifecycle.qml"));
        wait([&] { return component.status() != QQmlComponent::Loading; });
        std::unique_ptr<QObject> root(component.create());
        if (!root) std::cerr << component.errorString().toStdString();
        check(bool(root), "Cannot instantiate production FlightClip QML");
        wait([&] { return output(*root, retainedId) && output(*root, removedId); });
        QPointer<ClipPreview> retained = output(*root, retainedId), removed = output(*root, removedId);
        check(retained && removed, "Production video delegate has no decoder item");
        wait([&] { return retained->ready() && !retained->busy() && removed->ready() && !removed->busy(); });
        replay::VideoReader reference(source);
        check(reference.select(controller.videoSeconds(1)) && retained->sourcePts() == QString::number(reference.pts()),
            "Initial second-video preview does not match its exact timing/PTS");
        int blankFrames = 0, sourceChanges = 0;
        QObject::connect(retained, &ClipPreview::frameChanged, &app, [&] { if (retained && !retained->ready()) ++blankFrames; });
        QObject::connect(retained, &ClipPreview::sourceChanged, &app, [&] { ++sourceChanges; });
        auto *liveModel = controller.videoLayerModel(); int liveResets = 0;
        QObject::connect(liveModel, &QAbstractItemModel::modelReset, &app, [&] { ++liveResets; });
        const QPersistentModelIndex liveIndex(liveModel->index(1, 0));

        controller.togglePlayback(); const double beforeDelete = controller.position();
        controller.removeLayers({removedId});
        advanceEvents(140);
        if (!(controller.playing() && controller.position() > beforeDelete && removed.isNull() && retained &&
              output(*root, retainedId) == retained && liveIndex.isValid() && liveIndex.row() == 0 &&
              blankFrames == 0 && sourceChanges == 0 && liveResets == 0))
            std::cerr << "After deletion: playing=" << controller.playing() << " time=" << beforeDelete << "->" << controller.position()
                      << " removedDestroyed=" << removed.isNull() << " retained=" << bool(retained)
                      << " same=" << (output(*root, retainedId) == retained) << " indexValid=" << liveIndex.isValid()
                      << " row=" << liveIndex.row() << " blank=" << blankFrames << " sourceChanges=" << sourceChanges << " resets=" << liveResets << '\n';
        check(controller.playing() && controller.position() > beforeDelete && removed.isNull() && retained &&
            output(*root, retainedId) == retained && liveIndex.isValid() && liveIndex.row() == 0 &&
            blankFrames == 0 && sourceChanges == 0 && liveResets == 0,
            "Deleting another video recreated/blanked the retained decoder or interrupted playback");
        controller.pause();
        wait([&] { return retained->ready() && !retained->busy() && reference.select(controller.videoSeconds(0)) &&
            retained->sourcePts() == QString::number(reference.pts()); });
        check(reference.select(controller.videoSeconds(0)) && retained->sourcePts() == QString::number(reference.pts()),
            "Retained video uses the deleted row's timing after its index changed");

        controller.addVideo(QUrl::fromLocalFile(source));
        advanceEvents(80);
        check(output(*root, retainedId) == retained && liveIndex.isValid() && liveIndex.row() == 0 &&
            blankFrames == 0 && sourceChanges == 0 && liveResets == 0,
            "Adding another video recreated or blanked an existing decoder");
        auto *canvas = controller.canvas(); canvas->beginEdit();
        canvas->edit(retainedId, {{"x", .2}, {"y", .3}, {"width", .4}, {"height", .35}, {"rotation", 17.}, {"opacity", .7}});
        canvas->endEdit(); advanceEvents(30);
        check(output(*root, retainedId) == retained && blankFrames == 0 && sourceChanges == 0,
            "Canvas transform recreated or blanked the retained video decoder");

        controller.setVideoTrim(0, "0", "", "0.25");
        wait([&] { return !retained->busy() && reference.select(controller.videoSeconds(0)) &&
            retained->sourcePts() == QString::number(reference.pts()); });
        controller.undo();
        wait([&] { return !retained->busy() && reference.select(controller.videoSeconds(0)) &&
            retained->sourcePts() == QString::number(reference.pts()); });
        controller.undo(); controller.undo(); // Transform, then inserted clip.
        advanceEvents(30);
        controller.undo(); // Restore deleted first clip before the retained one.
        wait([&] { return liveModel->rowCount() == 2 && retained->ready() && !retained->busy() &&
            reference.select(controller.videoSeconds(1)) && retained->sourcePts() == QString::number(reference.pts()); });
        check(output(*root, retainedId) == retained && liveIndex.isValid() && liveIndex.row() == 1 &&
            reference.select(controller.videoSeconds(1)) && retained->sourcePts() == QString::number(reference.pts()) &&
            blankFrames == 0 && sourceChanges == 0 && liveResets == 0,
            "Undo insertion recreated a retained decoder or failed to synchronize its shifted index");
        std::cout << "Production FlightClip QML: exact generated-video PTS, stable decoder QObject/frames across add/remove, "
                     "active playback continuity, canvas transform, timing edit and Undo insertion verified.\n";
        return 0;
    } catch (const std::exception &error) { std::cerr << error.what() << '\n'; return 1; }
}
