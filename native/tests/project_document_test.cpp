#include "project_document.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QTemporaryDir>
#include <cmath>
#include <iostream>
#include <stdexcept>

namespace {
void expect(bool condition, const char *message)
{
    if (!condition)
        throw std::runtime_error(message);
}

void write(const QString &path, const QByteArray &data)
{
    QFile file(path);
    expect(file.open(QIODevice::WriteOnly), "fixture open");
    expect(file.write(data) == data.size(), "fixture write");
}

QByteArray read(const QString &path)
{
    QFile file(path);
    expect(file.open(QIODevice::ReadOnly), "read fixture");
    return file.readAll();
}
}

int main(int argc, char **argv)
{
    try {
        // The optional path lets developers exercise the same round trip on a real workspace.
        QTemporaryDir temporary;
        expect(temporary.isValid(), "temporary directory");
        QDir directory(temporary.path());
        if (argc == 2) {
            const auto original = replay::ProjectDocument::load(QString::fromLocal8Bit(argv[1]));
            const auto copy = replay::ProjectDocument::load(original.exportFolder(directory.filePath("package")));
            expect(copy.media().size() == original.media().size(), "workspace media count mismatch");
            expect(copy.values() == original.values(), "workspace settings mismatch");
            const auto oldClips = original.videos();
            const auto packedClips = copy.videos();
            expect(oldClips.size() == packedClips.size(), "workspace videos lost");
            for (size_t i = 0; i < oldClips.size(); ++i) {
                expect(packedClips[i].timing.anchors == oldClips[i].timing.anchors, "workspace anchors lost");
                expect(packedClips[i].timing.segments == oldClips[i].timing.segments, "workspace segments lost");
            }
            for (qsizetype i = 0; i < copy.media().size(); ++i)
                expect(read(copy.media()[i]) == read(original.media()[i]), "workspace asset bytes mismatch");
            return 0;
        }

        expect(directory.mkdir("素材") && directory.mkdir("other") && directory.mkdir("relocated"), "fixture folders");
        const auto manifest = directory.filePath("科研项目.uavstudio");
        const auto videoPath = directory.filePath("素材/fpv.mp4");
        write(videoPath, "fpv material");
        write(directory.filePath("other/fpv.mp4"), "second camera");
        write(directory.filePath("素材/run.bag"), "recording");
        write(directory.filePath("素材/marker.png"), "picture");
        write(directory.filePath("素材/extrinsics.json"), "{}");
        write(manifest, R"json({
          "version": 1,
          "source": "bag",
          "bag": "素材/run.bag",
          "extrinsics": "素材/extrinsics.json",
          "values": {"cloud_topic": "/cloud_registered", "world": "map"},
          "enabled": {"scan": true},
          "metadata": {"producer": "existing project"},
          "composition": {
            "main_view": {"id": "main", "kind": "rear", "width": 1.0},
            "videos": [
              {"path": "素材/fpv.mp4", "id": "one", "edit": {"anchors": [[0, 2], [3, 5.2]], "crop": [0, 0, 0.9, 1]}},
              {"path": "other/fpv.mp4", "id": "two"},
              {"path": "素材/./fpv.mp4", "id": "again"}
            ],
            "images": [{"path": "素材/marker.png", "id": "logo"}],
            "views": [],
            "texts": [],
            "layouts": [{"time": 3, "mode": "inset", "video_id": "one"}],
            "topic_displays": [{"id": "odometry", "topic": "/odom", "kind": "position"}]
          }
        })json");

        auto project = replay::ProjectDocument::load(manifest);
        expect(project.renderBackend() == "independent", "a version 1 project without a backend must default to the independent backend");
        for (const auto &suffix : {"slamfpv", "json"}) {
            const auto unsupported = directory.filePath(QStringLiteral("unsupported.") + suffix);
            const auto bytes = read(manifest); write(unsupported, bytes);
            bool rejected = false;
            try { replay::ProjectDocument::load(unsupported); } catch (const std::exception &) { rejected = true; }
            expect(rejected, "non-UAV Studio extension must be rejected by the document loader");
            rejected = false;
            try { project.saveAs(unsupported); } catch (const std::exception &) { rejected = true; }
            expect(rejected && read(unsupported) == bytes, "unsupported Save As must preserve the existing file");
        }
        for (const auto &identity : {"slamfpv.project", "Planner Replay Studio"}) {
            for (const auto &key : {"format", "schema", "$schema", "magic", "application", "product", "project_format"}) {
                auto root = project.json(); root[key] = identity;
                const auto incompatible = directory.filePath("incompatible.uavstudio");
                write(incompatible, QJsonDocument(root).toJson());
                bool rejected = false;
                try { replay::ProjectDocument::load(incompatible); } catch (const std::exception &) { rejected = true; }
                expect(rejected, "renaming a branded incompatible manifest must not bypass project validation");
            }
        }
        const auto uppercase = project.saveAs(directory.filePath("uppercase.UAVSTUDIO"));
        expect(replay::ProjectDocument::load(uppercase.path()).source() == project.source(), "project extension matching must be case-insensitive");
        const auto beforeInvalidBackend = project.json();
        bool invalidBackend = false;
        try { project.setRenderBackend("missing/Backend"); } catch (const std::exception &) { invalidBackend = true; }
        expect(invalidBackend && project.json() == beforeInvalidBackend, "invalid backend edit must leave the document unchanged");
        for (const auto &invalid : {QJsonValue("missing/Backend"), QJsonValue(true)}) {
            auto root = project.json(); auto scene = root.value("composition").toObject(); scene["render_backend"] = invalid; root["composition"] = scene;
            const auto bad = directory.filePath("invalid-backend.uavstudio"); write(bad, QJsonDocument(root).toJson());
            bool rejected = false; try { replay::ProjectDocument::load(bad); } catch (const std::exception &) { rejected = true; }
            expect(rejected, "invalid stored backend must not silently activate an arbitrary renderer");
        }
        auto scene = project.composition(); scene["future_user_setting"] = QJsonObject{{"preserve", true}}; project.setComposition(scene);
        project.setRenderBackend("native-rviz");
        expect(project.media().size() == 5, "deduplicated media paths");
        expect(project.bag().endsWith("素材/run.bag"), "bag reference");
        const auto rviz = directory.filePath("import.rviz");
        write(rviz, R"yaml(
Visualization Manager:
  Global Options:
    Fixed Frame: /map
  Displays:
    - Class: rviz/PointCloud2
      Topic: /cloud
      Color: 10; 20; 30
    - Class: rviz_default_plugins/Group
      Enabled: false
      Displays:
        - Class: rviz_default_plugins/Path
          Topic: {Value: /path}
        - Class: rviz/MarkerArray
          Marker Topic: /markers
    - Class: rviz_default_plugins/Image
      Topic: {Value: /camera/image}
    - Class: example/Custom
      Name: Custom data
      Topic: /custom
    - Class: rviz/Grid
      Name: Grid
    - Class: rviz/TF
)yaml");
        const auto layout = replay::readRviz(rviz);
        expect(layout.fixedFrame == "map" && layout.displays.size() == 7, "RViz display count and fixed frame");
        expect(layout.displays[0].topic == "/cloud" && layout.displays[0].color == QColor("#0a141e"),
               "RViz topic and configured color");
        expect(!layout.displays[1].enabled && layout.displays[1].kind == "path" && layout.displays[1].topic == "/path" &&
               !layout.displays[2].enabled && layout.displays[2].topic == "/markers", "Nested and disabled RViz displays");
        expect(layout.displays[3].kind == "image" && layout.displays[4].kind == "message" &&
               layout.displays[5].topic == "/tf" && layout.displays[6].topic == "/tf_static" &&
               layout.skipped.contains("Grid"), "RViz image, custom, TF and unsupported displays");
        auto configured = project;
        configured.setTopicLayout(layout);
        const auto imported = configured.saveAs(directory.filePath("relocated/rviz.uavstudio"));
        const auto importedLayout = replay::ProjectDocument::load(imported.path()).topicLayout();
        expect(importedLayout.fixedFrame == "map" && importedLayout.displays[3].id == layout.displays[3].id &&
               importedLayout.displays[4].name == "Custom data", "RViz settings survive project round trip");

        const auto settings = project.json().value("composition").toObject();
        project.setSceneBackground("#E5EAEE");
        project.setSpeedGauge({{"scheme", "light"}});
        const QVariantMap cameraSettings{{"targetFrame", "camera_optical"}, {"followMode", 3},
            {"followLag", .2}, {"smoothing", .4}, {"opticalFrame", true}, {"pointSize", 2.75},
            {"cloudVisible", false}, {"cloudColor", "#c1d2e3"}, {"pathColor", "#aabbcc"},
            {"hiddenDisplays", QStringList{"odometry"}}};
        project.setMainView(cameraSettings);
        project.setMainView({{"zoom", 1.75}});
        expect(project.mainView().value("zoom").toDouble() == 1.75, "main camera zoom edit must persist");
        const auto beforeInvalidZoom = project.json();
        bool invalidZoom = false;
        try { project.setMainView({{"zoom", 0.}}); }
        catch (const std::exception &) { invalidZoom = true; }
        expect(invalidZoom && project.json() == beforeInvalidZoom, "invalid main zoom must be atomic");
        project.addCloudView("rear");
        project.addCloudView("rear");
        const auto firstViewId = project.cloudViews().first().toMap().value("id").toString();
        project.setCloudView(firstViewId, cameraSettings);
        const auto beforeInvalidCamera = project.json();
        bool invalidCamera = false;
        try { project.setMainView({{"followMode", 9}}); }
        catch (const std::exception &) { invalidCamera = true; }
        expect(invalidCamera && project.json() == beforeInvalidCamera, "invalid camera edit must be atomic");
        project.setTrajectorySettings({{"path", videoPath}, {"interval", .1},
            {"edits", QJsonObject{{"ranges", QJsonArray{QJsonObject{{"id", "stable"}, {"begin_ns", "100"}, {"end_ns", "200"}}}}}}});
        auto saved = project.saveAs(directory.filePath("relocated/edit.uavstudio"));
        const auto newBrand = replay::ProjectDocument::load(saved.path());
        expect(newBrand.renderBackend() == "native-rviz" && newBrand.composition().value("future_user_setting") == scene.value("future_user_setting"),
            "SaveAs/reopen lost requested native backend or unrelated composition fields");
        for (auto it = cameraSettings.begin(); it != cameraSettings.end(); ++it) {
            expect(QJsonValue::fromVariant(newBrand.mainView().value(it.key())) == QJsonValue::fromVariant(it.value()),
                "main camera setting lost on branded-project reopen");
            expect(QJsonValue::fromVariant(newBrand.cloudViews().first().toMap().value(it.key())) == QJsonValue::fromVariant(it.value()),
                "inset camera setting lost on reopen");
        }
        expect(newBrand.cloudViews().size() == 2 && newBrand.cloudViews()[1].toMap().value("id") != firstViewId,
            "same-kind independent cameras must survive save and reopen");
        expect(saved.sceneBackground() == "#e5eaee" && saved.topicLayout().backgroundColor == QColor("#e5eaee") &&
            saved.speedGauge().value("scheme") == "light", "independent content style and Global Options background persisted");
        expect(saved.trajectorySettings().value("path").toString() == videoPath &&
            saved.trajectorySettings().value("edits") == project.trajectorySettings().value("edits"), "trajectory video and stable edit state rebased");
        expect(replay::ProjectDocument::load(saved.path()).media() == project.media(), "save as must rebase references");
        expect(saved.json().value("metadata") == project.json().value("metadata"), "opaque root settings preserved");
        expect(saved.json().value("composition").toObject().value("layouts") == settings.value("layouts"),
               "opaque timeline preserved");
        expect(saved.json().value("composition").toObject().value("videos").toArray()[0].toObject().value("edit") ==
               settings.value("videos").toArray()[0].toObject().value("edit"), "anchors and crop preserved");

        const auto clips = project.videos();
        expect(clips.size() == 3 && clips[0].path == videoPath, "old media opened");
        expect(std::abs(clips[0].timing.sourceSeconds(1.5) - 3.6) < 1e-9, "two-anchor drift");
        expect(clips[0].timing.crop[2] == .9 && clips[1].timing.includes(0), "old video defaults and crop");
        auto edited = project;
        edited.setVideoTiming(0, {{"trim_in", 2.5}, {"trim_out", 5.}, {"anchors", QJsonArray{QJsonArray{3, 5.2}, QJsonArray{0, 2}}},
                                  {"segments", QJsonArray{QJsonArray{2.5, 3.}, QJsonArray{4., 5.5}}}});
        edited.setVideoTiming(1, {{"segments", QJsonArray{}}});
        edited.addVideo(videoPath);
        auto reloaded = replay::ProjectDocument::load(edited.saveAs(directory.filePath("relocated/edited.uavstudio")).path());
        const auto updated = reloaded.videos();
        expect(updated.size() == 4 && updated[3].path == videoPath && !updated[3].id.isEmpty(), "new video persisted");
        expect(std::abs(updated[0].timing.sourceSeconds(1.5) - 3.6) < 1e-9, "reversed anchor entry order");
        expect(updated[0].timing.includes(2.5) && !updated[0].timing.includes(3.) &&
               updated[0].timing.includes(4.5) && !updated[0].timing.includes(5.), "trim and deleted segments");
        expect(updated[0].timing.crop[2] == .9, "editing timing preserves crop");
        expect(!updated[1].timing.includes(2.), "explicitly empty video remains hidden");
        const auto initialEdit = edited.json();
        bool invalidEdit = false;
        try { edited.setVideoTiming(0, {{"anchors", QJsonArray{QJsonArray{0, 2}, QJsonArray{3, 1}}}}); }
        catch (const std::exception &) { invalidEdit = true; }
        expect(invalidEdit && edited.json() == initialEdit, "invalid timing leaves project unchanged");

        const auto single = replay::VideoTiming::fromJson({
            {"anchors", QJsonArray{QJsonValue(QJsonArray{7.2, 12.5})}}});
        const auto singleFit = single.syncFit();
        expect(singleFit.scale == 1. && std::abs(singleFit.intercept - 5.3) < 1e-12 &&
            std::abs(single.sourceSeconds(10.) - 15.3) < 1e-12 &&
            std::abs(single.replaySeconds(15.3) - 10.) < 1e-12 &&
            singleFit.residuals.size() == 1 && singleFit.rmse == 0.,
            "single visual anchor must produce video=ROS+5.3, with an exact inverse");
        const auto drift = replay::VideoTiming::fromJson({
            {"anchors", QJsonArray{QJsonArray{7.2, 12.5072}, QJsonArray{107.2, 112.6072}}}});
        const auto driftFit = drift.syncFit();
        expect(std::abs(driftFit.scale - 1.001) < 1e-12 &&
            std::abs(driftFit.intercept - 5.3) < 1e-12 &&
            std::abs(drift.sourceSeconds(300.) - 305.6) < 1e-10 &&
            std::abs(drift.replaySeconds(305.6) - 300.) < 1e-10,
            "two anchors must correct clock drift without playback-rate accumulation");
        const QJsonArray multiAnchors{QJsonArray{0., 5.003}, QJsonArray{1., 6.996}, QJsonArray{4., 13.001}};
        const auto multi = replay::VideoTiming::fromJson({{"anchors", multiAnchors}});
        const auto fit = multi.syncFit();
        expect(std::abs(fit.scale - 2.) < 1e-12 && std::abs(fit.intercept - 5.) < 1e-12 &&
            std::abs(fit.residuals[0] - .003) < 1e-12 &&
            std::abs(fit.residuals[1] + .004) < 1e-12 &&
            std::abs(fit.residuals[2] - .001) < 1e-12 &&
            std::abs(fit.rmse - std::sqrt(26. / 3.) * .001) < 1e-12 &&
            std::abs(fit.maxResidual - .004) < 1e-12 &&
            std::abs(multi.sourceSeconds(10.) - 25.) < 1e-12 &&
            std::abs(multi.replaySeconds(25.) - 10.) < 1e-12,
            "irregular multi-anchor least squares must expose every residual, RMSE and maximum error");
        const auto legacy = replay::VideoTiming::fromJson({{"offset", -5.3}});
        const auto negative = replay::VideoTiming::fromJson({{"offset", 2.25}});
        expect(std::abs(legacy.sourceSeconds(10.) - 15.3) < 1e-12 &&
            std::abs(legacy.syncFit().intercept - 5.3) < 1e-12 &&
            negative.sourceSeconds(10.) == 7.75 && negative.replaySeconds(7.75) == 10.,
            "existing project offset sign and negative affine intercept remain compatible");
        const auto translated = replay::VideoTiming::fromJson({{"anchors", QJsonArray{
            QJsonArray{100000000., 100000005.}, QJsonArray{100000001., 100000007.},
            QJsonArray{100000004., 100000013.}}}});
        expect(translated.rate() == 2. &&
            translated.sourceSeconds(100000010.) == 100000025. &&
            translated.replaySeconds(100000025.) == 100000010.,
            "centering must preserve mappings for large clock origins");

        auto synchronized = edited;
        synchronized.setVideoTiming(0, {{"anchors", multiAnchors}});
        synchronized.setVideoTiming(1, {{"anchors", QJsonArray{QJsonValue(QJsonArray{7.2, 12.5})}}});
        const auto restoredSync = replay::ProjectDocument::load(
            synchronized.saveAs(directory.filePath("relocated/synchronized.uavstudio")).path());
        const auto synchronizedVideos = restoredSync.videos();
        expect(synchronizedVideos[0].timing.anchors.size() == 3 &&
            std::abs(synchronizedVideos[0].timing.syncFit().rmse - fit.rmse) < 1e-12 &&
            std::abs(synchronizedVideos[1].timing.sourceSeconds(10.) - 15.3) < 1e-12 &&
            synchronizedVideos[0].timing.crop == updated[0].timing.crop &&
            synchronizedVideos[0].timing.segments == updated[0].timing.segments,
            "save/reload must preserve independent camera fits, crop and clip intervals");
        const auto syncBeforeInvalid = synchronized.json();
        for (const auto &badAnchors : {
                 QJsonArray{QJsonArray{0., 1.}, QJsonArray{0., 2.}, QJsonArray{4., 5.}},
                 QJsonArray{QJsonArray{0., 1.}, QJsonArray{2., 1.}, QJsonArray{4., 5.}},
                 QJsonArray{QJsonArray{0., 1.}, QJsonArray{2., .5}, QJsonArray{4., 5.}},
                 QJsonArray{QJsonValue(QJsonArray{-1., 1.})},
                 QJsonArray{QJsonValue(QJsonArray{1., -1.})},
                 QJsonArray{QJsonValue(QJsonArray{1.})},
                 QJsonArray{QJsonValue(QJsonArray{1., QStringLiteral("not a timestamp")})}}) {
            bool rejected = false;
            try { synchronized.setVideoTiming(0, {{"anchors", badAnchors}}); }
            catch (const std::exception &) { rejected = true; }
            expect(rejected && synchronized.json() == syncBeforeInvalid,
                "duplicate, reversed, negative or malformed anchor edits must leave the project intact");
        }

        bool refused = false;
        try { project.saveAs(videoPath); } catch (const std::exception &) { refused = true; }
        expect(refused && read(videoPath) == "fpv material", "asset overwrite blocked");

        const QString packedPath = project.exportFolder(directory.filePath("打包项目"));
        const auto packed = replay::ProjectDocument::load(packedPath);
        expect(QFileInfo(packedPath).fileName() == "project.uavstudio" && packed.saveAs(packedPath).isPortable(),
               "portable folder must use the current manifest name and preserve portability on Save");
        expect(packed.renderBackend() == "native-rviz", "portable project lost requested backend");
        expect(read(packed.trajectorySettings().value("path").toString()) == "fpv material", "portable trajectory video copied");
        expect(packed.isPortable() && packed.media().size() == 5, "portable project metadata");
        expect(QFileInfo(packedPath).dir().exists("cache") && QFileInfo(packedPath).dir().exists("exports"), "portable folders");
        const auto packedVideos = packed.json().value("composition").toObject().value("videos").toArray();
        expect(packedVideos[0].toObject().value("path") == packedVideos[2].toObject().value("path"), "reuse copied media");
        expect(packedVideos[0].toObject().value("path") != packedVideos[1].toObject().value("path"), "distinct same-name media");
        expect(directory.rename("打包项目", "移动后") && directory.rename("素材", "原素材") && directory.rename("other", "archived"),
               "relocate portable folder and originals");
        auto moved = replay::ProjectDocument::load(directory.filePath("移动后/project.uavstudio"));
        expect(read(moved.bag()) == "recording" && read(moved.media()[3]) == "second camera", "relocated assets");
        refused = false;
        try { moved.exportFolder(directory.filePath("移动后")); } catch (const std::exception &) { refused = true; }
        expect(refused, "refuse overwrite of portable folder");
        refused = false;
        try { moved.exportFolder(directory.filePath("cancelled"), [] { return true; }); }
        catch (const std::exception &) { refused = true; }
        expect(refused && !directory.exists("cancelled") && directory.entryList({".uavstudio-*"}, QDir::Dirs | QDir::Hidden).isEmpty(),
               "cancelled folder is not published and staging is cleaned");
        return 0;
    } catch (const std::exception &error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
