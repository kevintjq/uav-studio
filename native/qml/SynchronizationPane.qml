import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import UAVStudio

ColumnLayout {
    id: pane
    objectName: "synchronizationPane"
    required property var controller
    required property var nativeClient
    property var nativeCoordinator: null
    property bool nativeEnabled: false
    property int selectedIndex: 0
    property bool linked: false
    property bool videoPlaying: false
    property real videoHead: 0
    property real liveDelta: 0
    property real videoPlayOrigin: 0
    property double videoWallOrigin: 0
    property var draftAnchors: []
    property var sourceHeads: ({})
    property var draftCache: ({})
    property double seenRevision: -1
    property bool dirty: false
    property string localError: ""
    readonly property var selectedVideo: controller.videoLayers[selectedIndex] ?? null
    readonly property string clipId: selectedVideo?.id ?? ""
    readonly property real mappedTime: selectedVideo ? controller.rawVideoSeconds(selectedIndex, controller.position) + liveDelta : -1
    readonly property real targetTime: linked ? mappedTime : videoHead
    readonly property bool hasCorrespondingFrame: !!selectedVideo && targetTime >= 0 && (videoPreview.duration <= 0 || targetTime < videoPreview.duration)
    readonly property var fit: controller.previewVideoSync(draftAnchors)
    signal importBagRequested()
    signal importVideoRequested()
    signal dataBrowserRequested()
    spacing: 10

    function persist() {
        controller.setSynchronizationSettings({selectedVideoId: clipId, linked: linked,
            timelineZoom: syncTimeline.zoom, timelineStart: syncTimeline.start, splitRatio: rosPanel.width / Math.max(1, previewSplit.width)})
    }
    function loadDraft() {
        draftAnchors = (selectedVideo?.anchorRows ?? []).map(a => ({name: a.name, ros: a.ros, video: a.video}))
        dirty = false; localError = ""; liveDelta = 0
    }
    function selectVideo(index) {
        if (index === selectedIndex) return
        videoPlaying = false
        if (clipId.length) {
            sourceHeads[clipId] = videoHead
            draftCache[clipId] = {anchors: draftAnchors, dirty: dirty}
        }
        selectedIndex = index
        videoHead = sourceHeads[clipId] ?? 0
        const saved = draftCache[clipId]
        if (saved) { draftAnchors = saved.anchors; dirty = saved.dirty }
        else loadDraft()
        persist()
    }
    function restoreWorkspace() {
        const settings = controller.synchronizationSettings()
        const found = controller.videoLayers.findIndex(v => v.id === settings.selectedVideoId)
        selectedIndex = found >= 0 ? found : Math.min(selectedIndex, Math.max(0, controller.videoLayers.length - 1))
        linked = settings.linked ?? false
        syncTimeline.zoom = settings.timelineZoom ?? 1
        syncTimeline.start = settings.timelineStart ?? 0
        if (settings.splitRatio > 0) rosPanel.SplitView.preferredWidth = previewSplit.width * settings.splitRatio
        loadDraft()
    }
    function pauseBoth() { controller.pause(); videoPlaying = false }
    function addAnchor() {
        pauseBoth()
        if (!videoPreview.ready || videoPreview.busy || !hasCorrespondingFrame) return
        draftAnchors = draftAnchors.concat([{name: "Anchor " + (draftAnchors.length + 1),
            ros: controller.position, video: videoPreview.actualSeconds}])
        dirty = true
    }
    function editAnchor(index, key, value) {
        const next = draftAnchors.map(a => ({name:a.name, ros:a.ros, video:a.video}))
        next[index][key] = value; draftAnchors = next; dirty = true
    }
    function jumpAnchor(index) {
        const a = draftAnchors[index]
        if (!a) return
        pauseBoth(); linked = false; controller.seek(a.ros); videoHead = a.video; persist()
    }
    function applySync() {
        pauseBoth()
        if (controller.applyVideoSync(selectedIndex, draftAnchors)) {
            dirty = false; linked = true; localError = ""; persist()
        } else localError = controller.status
    }
    function shift(delta) {
        if (!selectedVideo || !Number.isFinite(delta)) return
        if (dirty) { localError = "Apply or reset pending anchors first · 请先应用或重置待处理锚点"; return }
        pauseBoth(); controller.shiftVideoSync(selectedIndex, delta); liveDelta = 0; loadDraft(); persist()
    }
    function step(direction) { pauseBoth(); videoPreview.stepFrame(direction) }
    Component.onCompleted: { seenRevision = controller.recordingRevision; restoreWorkspace() }
    onClipIdChanged: { videoPlaying = false; loadDraft() }
    onVisibleChanged: if (!visible) videoPlaying = false
    Connections {
        target: pane.controller
        function onVideoLayersChanged() {
            if (pane.selectedIndex >= pane.controller.videoLayers.length) pane.selectedIndex = Math.max(0, pane.controller.videoLayers.length - 1)
            if (!pane.dirty) pane.loadDraft()
        }
        function onRecordingChanged() {
            if (pane.seenRevision !== pane.controller.recordingRevision) {
                pane.seenRevision = pane.controller.recordingRevision
                pane.draftCache = {}; pane.sourceHeads = {}; pane.dirty = false; pane.videoHead = 0
                pane.restoreWorkspace()
            } else if (!pane.dirty) pane.loadDraft()
        }
    }
    Timer {
        interval: 16; repeat: true; running: pane.visible && pane.videoPlaying && !pane.linked
        onTriggered: {
            const t = pane.videoPlayOrigin + (Date.now() - pane.videoWallOrigin) / 1000
            if (videoPreview.duration > 0 && t >= videoPreview.duration) { pane.videoPlaying = false; return }
            pane.videoHead = t
        }
    }
    RowLayout {
        Layout.fillWidth: true
        StudioLabel { text: "Time Alignment · 时间对齐"; font.pixelSize: appearance.metrics.section; font.weight: Font.DemiBold }
        Item { Layout.fillWidth: true }
        StudioButton { text: "+ ROS Bag"; onClicked: pane.importBagRequested() }
        StudioButton { text: "+ Video · 实飞视频"; onClicked: pane.importVideoRequested() }
        StudioButton { text: "Topics & Fields · 话题字段"; onClicked: pane.dataBrowserRequested() }
    }
    RowLayout {
        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 8
            SplitView {
                id: previewSplit
                Layout.fillWidth: true; Layout.fillHeight: true
                orientation: Qt.Horizontal
                handle: Rectangle {
                    implicitWidth: 8; color: SplitHandle.pressed ? appearance.colors.accent : appearance.colors.separator
                    MouseArea { anchors.fill: parent; enabled: false; cursorShape: Qt.SplitHCursor }
                }
                onResizingChanged: if (!resizing) pane.persist()
                ColumnLayout {
                    id: rosPanel
                    SplitView.preferredWidth: previewSplit.width * .5
                    SplitView.minimumWidth: 180
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        StudioLabel { text: "ROS Bag · 实验主时钟"; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        StudioComboBox {
                            Layout.preferredWidth: 135
                            model: pane.controller.cameraLabels
                            currentIndex: pane.controller.cameraIndex
                            onActivated: pane.controller.setCamera(currentIndex)
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        color: appearance.colors.preview; radius: appearance.metrics.radius; clip: true
                        CloudView {
                            id: rosCloud
                            objectName: "syncRosCloud"
                            anchors.fill: parent; visible: !pane.nativeEnabled
                            controller: pane.controller; camera: pane.controller.cameraIndex
                            targetFrame: pane.controller.mainView.targetFrame ?? ""
                            followMode: pane.controller.mainView.followMode ?? 0
                            followLag: pane.controller.mainView.followLag ?? 0
                            opticalFrame: pane.controller.mainView.opticalFrame ?? false
                            viewBackground: pane.controller.mainView.viewBackground || ""
                            MouseArea {
                                anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                                property point last
                                onPressed: mouse => last = Qt.point(mouse.x, mouse.y)
                                onPositionChanged: mouse => {
                                    if (!pressed) return
                                    if (pressedButtons & Qt.MiddleButton || mouse.modifiers & Qt.ShiftModifier) rosCloud.pan(mouse.x-last.x, mouse.y-last.y)
                                    else if (pressedButtons & Qt.RightButton) rosCloud.zoom((last.y-mouse.y)/30)
                                    else rosCloud.orbit(mouse.x-last.x, mouse.y-last.y)
                                    last = Qt.point(mouse.x, mouse.y)
                                }
                                onWheel: wheel => rosCloud.zoom(wheel.angleDelta.y/120)
                            }
                        }
                        NativeSceneView {
                            anchors.fill: parent; visible: pane.nativeEnabled
                            client: pane.nativeClient; coordinator: pane.nativeCoordinator
                            targetNs: pane.controller.experimentStampNs
                            requireSynchronized: !!pane.controller.nativeReplaySource.bag
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        StudioButton { text: pane.controller.playing ? "Pause · 暂停" : "Play · 播放"; onClicked: pane.controller.togglePlayback() }
                        StudioButton { text: "−10 ms"; onClicked: { pane.controller.pause(); pane.controller.seek(pane.controller.position-.01) } }
                        StudioButton { text: "+10 ms"; onClicked: { pane.controller.pause(); pane.controller.seek(pane.controller.position+.01) } }
                        StudioTextField {
                            objectName: "syncRosSeek"
                            Layout.fillWidth: true; text: pane.controller.position.toFixed(6)
                            selectByMouse: true
                            onEditingFinished: { const t=Number(text); if (Number.isFinite(t)) { pane.controller.pause(); pane.controller.seek(t) } }
                        }
                    }
                    StudioSlider {
                        Layout.fillWidth: true; from: 0; to: Math.max(.001,pane.controller.duration)
                        value: pane.controller.position
                        onMoved: { pane.controller.pause(); pane.controller.seek(value) }
                    }
                    StudioLabel {
                        Layout.fillWidth: true; font.pixelSize: 10; elide: Text.ElideMiddle
                        text: "Experiment " + pane.controller.position.toFixed(6) + " s · ns " + (pane.controller.experimentStampNs || "N/A")
                    }
                }
                ColumnLayout {
                    SplitView.fillWidth: true; SplitView.minimumWidth: 180
                    spacing: 6
                    StudioComboBox {
                        objectName: "syncVideoPicker"
                        Layout.fillWidth: true
                        model: pane.controller.videoLayers.map(v => v.label)
                        currentIndex: pane.selectedIndex
                        displayText: pane.selectedVideo?.label ?? "Import flight video · 导入实飞视频"
                        onActivated: pane.selectVideo(currentIndex)
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        color: appearance.colors.preview; radius: appearance.metrics.radius; clip: true
                        ClipPreview {
                            id: videoPreview
                            objectName: "syncVideoPreview"
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height * (imageSize.height > 0 ? imageSize.width/imageSize.height : 16/9))
                            height: width / (imageSize.height > 0 ? imageSize.width/imageSize.height : 16/9)
                            source: pane.selectedVideo?.url ?? ""
                            sourceSeconds: Math.max(0, pane.targetTime)
                            precise: !pane.videoPlaying && !pane.controller.playing
                            decodingEnabled: pane.visible && !!pane.selectedVideo && pane.hasCorrespondingFrame
                            visible: pane.hasCorrespondingFrame && ready
                            onDurationChanged: if (duration > 0 && pane.selectedVideo) pane.controller.setVideoDuration(pane.selectedIndex, pane.selectedVideo.url, duration)
                            onFrameStepped: seconds => {
                                if (pane.linked) pane.shift(seconds - pane.mappedTime)
                                else pane.videoHead = seconds
                            }
                        }
                        StudioLabel {
                            anchors.centerIn: parent; width: parent.width-24; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                            visible: !pane.selectedVideo || !pane.hasCorrespondingFrame || videoPreview.error.length > 0
                            text: !pane.selectedVideo ? "Import the original flight video · 请导入原始实飞视频"
                                : !pane.hasCorrespondingFrame ? "No corresponding video frame · 当前实验时间无对应视频"
                                : videoPreview.error
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        StudioButton {
                            text: (pane.linked ? pane.controller.playing : pane.videoPlaying) ? "Pause · 暂停" : "Play · 播放"
                            enabled: !!pane.selectedVideo
                            onClicked: {
                                if (pane.linked) pane.controller.togglePlayback()
                                else {
                                    pane.videoPlayOrigin = pane.videoHead; pane.videoWallOrigin = Date.now()
                                    pane.videoPlaying = !pane.videoPlaying
                                }
                            }
                        }
                        StudioButton { objectName: "syncPreviousFrame"; text: "‹ Frame"; enabled: videoPreview.ready && pane.hasCorrespondingFrame && !videoPreview.busy; onClicked: pane.step(-1) }
                        StudioButton { objectName: "syncNextFrame"; text: "Frame ›"; enabled: videoPreview.ready && pane.hasCorrespondingFrame && !videoPreview.busy; onClicked: pane.step(1) }
                        StudioTextField {
                            objectName: "syncVideoSeek"
                            Layout.fillWidth: true; text: pane.targetTime.toFixed(6); selectByMouse: true
                            onEditingFinished: {
                                const t = Number(text)
                                if (!Number.isFinite(t) || t < 0) return
                                pane.pauseBoth(); pane.linked = false; pane.videoHead = t; pane.persist()
                            }
                        }
                    }
                    StudioSlider {
                        Layout.fillWidth: true; from: 0; to: Math.max(.001,videoPreview.duration)
                        value: Math.max(0,pane.targetTime)
                        onMoved: { pane.pauseBoth(); pane.linked = false; pane.videoHead = value; pane.persist() }
                    }
                    StudioLabel {
                        Layout.fillWidth: true; font.pixelSize: 10; elide: Text.ElideRight
                        text: videoPreview.ready ? "Actual " + videoPreview.actualSeconds.toFixed(6) + " s · Frame " + (videoPreview.frameIndex >= 0 ? videoPreview.frameIndex : "?")
                            + " · PTS " + videoPreview.sourcePts + " × " + videoPreview.timeBaseNumerator + "/" + videoPreview.timeBaseDenominator : "PTS · N/A"
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                StudioButton { objectName: "syncAddAnchor"; text: "+ Add Anchor · 添加同步锚点"; enabled: videoPreview.ready && !videoPreview.busy && pane.hasCorrespondingFrame; onClicked: pane.addAnchor() }
                StudioButton { objectName: "syncApply"; text: "Apply Sync · 应用同步"; enabled: !!pane.selectedVideo && pane.fit.valid; onClicked: pane.applySync() }
                StudioCheckBox {
                    objectName: "syncLinked"
                    text: "Linked Preview · 联动"; checked: pane.linked
                    onClicked: { pane.pauseBoth(); pane.linked = checked; pane.persist() }
                }
                Item { Layout.fillWidth: true }
            }
            SynchronizationTimeline {
                id: syncTimeline
                Layout.fillWidth: true
                controller: pane.controller; selectedIndex: pane.selectedIndex
                syncAnchors: pane.draftAnchors; previewDelta: pane.liveDelta
                editable: !pane.dirty
                onSelected: index => pane.selectVideo(index)
                onAnchorSelected: index => pane.jumpAnchor(index)
                onPreviewShift: delta => { if (!pane.dirty) { pane.liveDelta = delta; pane.linked = true } }
                onCommitShift: delta => pane.shift(delta)
                onViewChanged: pane.persist()
            }
        }
        Rectangle {
            Layout.preferredWidth: 300; Layout.minimumWidth: 270; Layout.fillHeight: true
            color: appearance.colors.panel; radius: appearance.metrics.panelRadius; border.color: appearance.colors.separator
            StudioScrollView {
                anchors.fill: parent; anchors.margins: 10
                contentWidth: availableWidth; clip: true
                ColumnLayout {
                    width: parent.width; spacing: 10
                    StudioLabel { text: "Synchronization · 同步属性"; font.weight: Font.DemiBold }
                    StudioLabel { Layout.fillWidth: true; text: "Master Clock · ROS Bag experiment\n时间基准：" + (pane.controller.nativeReplaySource.timeBasis || "No ROS data / 尚无数据") + "\n原始时间戳保持不变"; wrapMode: Text.Wrap; font.pixelSize: 11 }
                    StudioLabel {
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        text: !pane.selectedVideo ? "No video · 尚无视频" : pane.dirty ? "Pending anchors · 锚点尚未应用"
                            : "Mode · " + pane.selectedVideo.syncMode + "\nt_video = " + pane.selectedVideo.rate.toFixed(9) + " × t_ros " + (pane.selectedVideo.syncIntercept >= 0 ? "+ " : "− ") + Math.abs(pane.selectedVideo.syncIntercept).toFixed(6) + " s"
                    }
                    StudioButton { id: anchorToggle; text: "Anchors · 同步锚点 (" + pane.draftAnchors.length + ")"; Layout.fillWidth: true; checkable: true; checked: true }
                    ColumnLayout {
                        visible: anchorToggle.checked; Layout.fillWidth: true
                        Repeater {
                            model: pane.draftAnchors
                            delegate: ColumnLayout {
                                id: anchorRow
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    StudioTextField { Layout.fillWidth: true; text: anchorRow.modelData.name; onEditingFinished: pane.editAnchor(anchorRow.index,"name",text) }
                                    StudioButton { text: "↗"; onClicked: pane.jumpAnchor(anchorRow.index); Accessible.name: "Jump to Anchor · 定位锚点" }
                                    StudioButton {
                                        text: "×"
                                        onClicked: { pane.draftAnchors = pane.draftAnchors.filter((a,i) => i !== anchorRow.index); pane.dirty = true }
                                        Accessible.name: "Delete Anchor · 删除锚点"
                                    }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    StudioLabel { text: "ROS"; font.pixelSize: 10 }
                                    StudioTextField { Layout.fillWidth: true; text: anchorRow.modelData.ros.toFixed(6); onEditingFinished: pane.editAnchor(anchorRow.index,"ros",Number(text)) }
                                    StudioLabel { text: "Video"; font.pixelSize: 10 }
                                    StudioTextField { Layout.fillWidth: true; text: anchorRow.modelData.video.toFixed(6); onEditingFinished: pane.editAnchor(anchorRow.index,"video",Number(text)) }
                                }
                                StudioLabel {
                                    font.pixelSize: 10
                                    text: "Δ " + (anchorRow.modelData.video-anchorRow.modelData.ros).toFixed(6) + " s · residual "
                                        + (pane.fit.valid ? ((pane.fit.residuals?.[anchorRow.index] ?? 0)*1000).toFixed(3) + " ms" : "N/A")
                                }
                            }
                        }
                        StudioButton { text: "Clear Anchors · 清除锚点"; enabled: pane.draftAnchors.length > 0; onClicked: { pane.draftAnchors=[]; pane.dirty=true } }
                    }
                    StudioLabel {
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        text: !pane.fit.valid ? pane.fit.error : pane.draftAnchors.length ? "Fit RMSE " + (pane.fit.rmse*1000).toFixed(3) + " ms · Max " + (pane.fit.maxResidual*1000).toFixed(3)
                            + " ms\nDrift " + ((pane.fit.scale-1)*1e6).toFixed(3) + " ppm\n锚点拟合残差不等于实际画面同步精度。" : "Add matching physical events in both previews.\n在两个预览中定位同一物理事件。"
                        color: pane.fit.valid ? appearance.colors.secondaryText : appearance.colors.text
                        font.pixelSize: 11
                    }
                    StudioLabel {
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        visible: pane.fit.valid && pane.fit.maxResidual > .05
                        text: "Large anchor residual (>50 ms). Check event matching before applying.\n锚点残差较大，请核对是否为同一事件。"
                    }
                    StudioButton { id: fineToggle; Layout.fillWidth: true; text: "Fine Tune · 精细调整"; checkable: true; checked: true }
                    ColumnLayout {
                        visible: fineToggle.checked; Layout.fillWidth: true
                        RowLayout {
                            StudioButton { text: "−1 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(-.001) }
                            StudioButton { text: "+1 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(.001) }
                            StudioButton { text: "−10 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(-.01) }
                            StudioButton { text: "+10 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(.01) }
                        }
                        RowLayout {
                            StudioLabel { text: "b (s)" }
                            StudioTextField {
                                objectName: "syncOffset"
                                Layout.fillWidth: true
                                text: (pane.selectedVideo?.syncIntercept ?? 0).toFixed(6); enabled: !!pane.selectedVideo && !pane.dirty
                                onEditingFinished: { const b=Number(text); if(Number.isFinite(b)) pane.shift(b-pane.selectedVideo.syncIntercept) }
                            }
                        }
                        StudioLabel {
                            Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 11
                            text: pane.selectedVideo && pane.selectedVideo.overlapEnd >= pane.selectedVideo.overlapBegin
                                ? "Overlap · 有效重叠\n" + pane.selectedVideo.overlapBegin.toFixed(6) + " — " + pane.selectedVideo.overlapEnd.toFixed(6) + " s"
                                : "Overlap · N/A / 暂无有效重叠"
                        }
                    }
                    StudioButton { text: "Reset Sync · 重置同步"; enabled: !!pane.selectedVideo; onClicked: { pane.pauseBoth(); pane.dirty=false; pane.controller.resetVideoSync(pane.selectedIndex); pane.loadDraft(); pane.persist() } }
                    StudioButton {
                        Layout.fillWidth: true
                        text: "Find Event Cues · 查找事件候选"
                        enabled: !pane.controller.loading && pane.controller.duration > 0
                        onClicked: {
                            eventCues.model = pane.controller.alignmentCandidates()
                            eventCues.currentIndex = -1
                        }
                    }
                    StudioComboBox {
                        id: eventCues
                        Layout.fillWidth: true
                        textRole: "label"
                        displayText: currentIndex >= 0 ? currentText : count ? "ROS motion cues · ROS 运动候选" : "No reliable cues · 暂无可靠候选"
                        onActivated: { pane.controller.pause(); pane.controller.seek(model[currentIndex].time) }
                        Connections {
                            target: pane.controller
                            function onRecordingChanged() { eventCues.model = [] }
                        }
                    }
                    StudioLabel {
                        Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 10
                        text: "Cues use ROS pose changes only. Match the same event in the video before adding an anchor.\n候选仅来自 ROS 位姿变化，不代表自动确认的视频对应关系。"
                    }
                    StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; visible: pane.localError.length > 0; text: pane.localError }
                    StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; text: pane.controller.status; color: appearance.colors.secondaryText; font.pixelSize: 10 }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
