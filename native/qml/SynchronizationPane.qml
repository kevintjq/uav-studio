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

    StudioTarget { key: "sync.sources"; title: "Data Sources · 同步数据源"; keywords: "bag 视频 video 素材 导入 数据源 source"; workspace: 1; category: "Sources · 数据源"; target: importVideoButton }
    StudioTarget { key: "sync.importBag"; title: "Import ROS Bag · 导入实验数据"; keywords: "ros bag import 导入 实验 数据源"; workspace: 1; category: "Sources · 数据源"; target: importBagButton }
    StudioTarget { key: "sync.video"; title: "Video Selection · 实飞视频选择"; keywords: "video camera 多视频 机位 素材 选择"; workspace: 1; category: "Sources · 数据源"; target: syncVideoPicker }
    StudioTarget { key: "sync.rosPreview"; title: "ROS Preview · ROS 独立预览"; keywords: "ros bag preview 播放 独立 三维 双窗口"; workspace: 1; category: "Preview · 双预览"; target: rosPanel }
    StudioTarget { key: "sync.videoPreview"; title: "Flight Video Preview · 视频独立预览"; keywords: "video preview 实飞 播放 独立 双窗口"; workspace: 1; category: "Preview · 双预览"; target: videoPreviewFrame }
    StudioTarget { key: "sync.addAnchor"; title: "Add Anchor · 添加同步锚点"; keywords: "anchor sync 同步 对齐 锚点 添加 事件"; workspace: 1; category: "Anchors · 锚点"; target: addAnchorButton }
    StudioTarget { key: "sync.apply"; title: "Apply Sync · 应用同步"; keywords: "sync 同步 应用 对齐 时间映射"; workspace: 1; category: "Anchors · 锚点"; target: applySyncButton }
    StudioTarget { key: "sync.linked"; title: "Linked Preview · 联动播放"; keywords: "linked independent 同步 联动 独立 播放"; workspace: 1; category: "Preview · 双预览"; target: linkedPreview }
    StudioTarget { key: "sync.anchors"; title: "Anchor List · 同步锚点列表"; keywords: "anchor list 同步 锚点 编辑 删除 定位"; workspace: 1; category: "Anchors · 锚点"; target: anchorsSection; onActivated: anchorsSection.expanded = true }
    StudioTarget {
        key: "sync.offset"; title: "Time Offset · 时间偏移"; keywords: "offset intercept 时间偏移 对齐 b 毫秒 精调"; workspace: 1
        category: "Fine Tune · 精确调整"; target: offsetField; onActivated: offsetSection.expanded = true
        valueText: pane.selectedVideo ? pane.selectedVideo.syncIntercept.toFixed(6) + " s" : "N/A"
        resettable: !!pane.selectedVideo && !pane.dirty
        modified: !!pane.selectedVideo && pane.selectedVideo.syncIntercept !== 0
        onResetRequested: pane.shift(-pane.selectedVideo.syncIntercept)
    }
    StudioTarget { key: "sync.frame"; title: "Frame Step · 真实 PTS 逐帧调整"; keywords: "pts frame 帧 前一帧 后一帧 逐帧 微调 timestamp 时间戳"; workspace: 1; category: "Fine Tune · 精确调整"; target: nextFrameButton }
    StudioTarget { key: "sync.status"; title: "Sync Status · 同步状态"; keywords: "sync status 同步 状态 当前 机位"; workspace: 1; category: "Inspector · 属性"; target: synchronizationStatus }
    StudioTarget { key: "sync.drift"; title: "Clock Drift · 时钟漂移与拟合残差"; keywords: "clock drift ppm residual rmse 漂移 残差 拟合 误差"; workspace: 1; category: "Advanced · 高级同步"; target: driftDetails; onActivated: advancedSection.expanded = true }
    StudioTarget { key: "sync.cues"; title: "Event Cues · ROS 事件候选"; keywords: "event cues 事件 候选 运动 自动"; workspace: 1; category: "Advanced · 高级同步"; target: eventCues; onActivated: advancedSection.expanded = true }
    StudioTarget { key: "sync.timeline"; title: "Sync Timeline · 同步时间轴"; keywords: "timeline sync 时间轴 拖动 对齐 缩放 轨道"; workspace: 1; category: "Timeline · 时间轴"; target: syncTimeline }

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
        StudioButton {
            id: importBagButton
            text: "+ ROS Bag"; onClicked: pane.importBagRequested()
            StudioToolTip { visible: parent.hovered; text: "Import the experiment clock and ROS topics · 导入实验主时钟和 ROS 话题" }
        }
        StudioButton {
            id: importVideoButton
            text: "+ Video · 实飞视频"; onClicked: pane.importVideoRequested()
            StudioToolTip { visible: parent.hovered; text: "Each video keeps its own anchors and time mapping · 每个视频独立保存锚点及时间映射" }
        }
        StudioButton {
            text: "Topics & Fields · 话题字段"; onClicked: pane.dataBrowserRequested()
            StudioToolTip { visible: parent.hovered; text: "Browse sources, complete topic list and message fields · 查看数据源、完整话题及消息字段" }
        }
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
                        StudioButton {
                            text: pane.controller.playing ? "Pause · 暂停" : "Play · 播放"; onClicked: pane.controller.togglePlayback()
                            StudioToolTip { visible: parent.hovered; text: "ROS experiment playback · ROS 实验主时钟播放" }
                        }
                        StudioButton { text: "−10 ms"; onClicked: { pane.controller.pause(); pane.controller.seek(pane.controller.position-.01) } }
                        StudioButton { text: "+10 ms"; onClicked: { pane.controller.pause(); pane.controller.seek(pane.controller.position+.01) } }
                        StudioTextField {
                            objectName: "syncRosSeek"
                            Layout.fillWidth: true; text: pane.controller.position.toFixed(6)
                            selectByMouse: true
                            onEditingFinished: { const t=Number(text); if (Number.isFinite(t)) { pane.controller.pause(); pane.controller.seek(t) } }
                            StudioToolTip { visible: parent.hovered; text: "ROS experiment-relative time in seconds · ROS 实验相对时间，单位秒，原始数据时间不变" }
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
                        id: syncVideoPicker; objectName: "syncVideoPicker"
                        Layout.fillWidth: true
                        model: pane.controller.videoLayers.map(v => v.label)
                        currentIndex: pane.selectedIndex
                        displayText: pane.selectedVideo?.label ?? "Import flight video · 导入实飞视频"
                        onActivated: pane.selectVideo(currentIndex)
                        StudioToolTip { visible: parent.hovered; text: "Select a camera; its anchors, offset and drift are independent · 切换机位，各自的锚点、偏移和漂移独立保存" }
                    }
                    Rectangle {
                        id: videoPreviewFrame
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
                        StudioButton {
                            objectName: "syncPreviousFrame"; text: "‹ Frame"; enabled: videoPreview.ready && pane.hasCorrespondingFrame && !videoPreview.busy; onClicked: pane.step(-1)
                            StudioToolTip { visible: parent.hovered; text: "Previous decoded presentation timestamp · 前一实际 PTS 帧；联动时精调偏移，独立时定位视频" }
                        }
                        StudioButton {
                            id: nextFrameButton; objectName: "syncNextFrame"; text: "Frame ›"; enabled: videoPreview.ready && pane.hasCorrespondingFrame && !videoPreview.busy; onClicked: pane.step(1)
                            StudioToolTip { visible: parent.hovered; text: "Next decoded presentation timestamp · 后一实际 PTS 帧；不使用固定 1/FPS 估算" }
                        }
                        StudioTextField {
                            objectName: "syncVideoSeek"
                            Layout.fillWidth: true; text: pane.targetTime.toFixed(6); selectByMouse: true
                            onEditingFinished: {
                                const t = Number(text)
                                if (!Number.isFinite(t) || t < 0) return
                                pane.pauseBoth(); pane.linked = false; pane.videoHead = t; pane.persist()
                            }
                            StudioToolTip { visible: parent.hovered; text: "Seek source video time in seconds; switches to independent preview · 输入源视频秒数，切换至独立预览" }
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
                StudioButton {
                    id: addAnchorButton; objectName: "syncAddAnchor"; text: "+ Add Anchor · 添加同步锚点"
                    enabled: videoPreview.ready && !videoPreview.busy && pane.hasCorrespondingFrame; onClicked: pane.addAnchor()
                    StudioToolTip { visible: parent.hovered; text: "Locate the same physical event in both previews, then record this pair · 两侧定位同一物理事件后，记录当前真实时间对" }
                }
                StudioButton {
                    id: applySyncButton; objectName: "syncApply"; text: "Apply Sync · 应用同步"
                    highlighted: pane.dirty && enabled
                    enabled: !!pane.selectedVideo && pane.fit.valid; onClicked: pane.applySync()
                    StudioToolTip { visible: parent.hovered; text: "Apply the offset/drift to previews, Video Editor and exports · 同一偏移/漂移映射应用于预览、视频剪辑及导出" }
                }
                StudioCheckBox {
                    id: linkedPreview; objectName: "syncLinked"
                    text: "Linked Preview · 联动"; checked: pane.linked
                    onClicked: { pane.pauseBoth(); pane.linked = checked; pane.persist() }
                    StudioToolTip { visible: parent.hovered; text: "Off: locate each preview independently. On: follow the ROS clock · 关闭时独立定位，开启时跟随 ROS 主时钟" }
                }
                Item { Layout.fillWidth: true }
            }
            StudioLabel {
                Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: appearance.metrics.caption
                color: appearance.colors.secondaryText
                text: !pane.selectedVideo ? "Import a Bag and video → find the same event → Add Anchor → Apply Sync · 导入 Bag 和视频，定位同一事件后添加锚点并应用"
                    : videoPreview.busy ? "Decoding the selected video frame · 正在解码当前视频帧"
                    : !pane.hasCorrespondingFrame ? "No video at this experiment time. Turn off Linked Preview to locate it independently · 此时刻无对应视频，可关闭联动后独立定位"
                    : pane.dirty ? "Anchors changed: Apply Sync to use them. Fine Tune is available after applying · 锚点已修改，请应用同步后再精调"
                    : "Independent: choose matching events. Linked: preview the applied mapping. Drag the video track to align · 独立定位事件，联动检查结果，也可拖动视频轨道对齐"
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
            ColumnLayout {
                id: inspectorHeading
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 10; spacing: 4
                StudioLabel { text: "Synchronization · 同步属性"; font.weight: Font.DemiBold }
                StudioLabel {
                    Layout.fillWidth: true; elide: Text.ElideMiddle; font.pixelSize: appearance.metrics.caption
                    text: pane.selectedVideo?.label ?? "Select or import a video · 选择或导入视频"
                    color: appearance.colors.secondaryText
                }
                StudioLabel {
                    id: synchronizationStatus
                    Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: appearance.metrics.caption
                    text: !pane.selectedVideo ? "No video · 尚无视频" : pane.dirty ? "Pending anchors · 锚点尚未应用"
                        : "Applied · 已应用 " + pane.selectedVideo.syncMode
                    color: pane.dirty ? appearance.colors.accent : appearance.colors.secondaryText
                }
            }
            StudioScrollView {
                anchors.top: inspectorHeading.bottom; anchors.bottom: parent.bottom
                anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 10
                contentWidth: availableWidth; clip: true
                ColumnLayout {
                    width: parent.width; spacing: 10
                    StudioFavorites { workspace: 1 }
                    StudioSection {
                        id: offsetSection; sectionKey: "sync.offset"; title: "Time Offset · 时间偏移"; expanded: true
                        Layout.fillWidth: true
                        RowLayout {
                            Layout.fillWidth: true
                            StudioLabel { text: "b (s)" }
                            StudioTextField {
                                id: offsetField; objectName: "syncOffset"
                                Layout.fillWidth: true; selectByMouse: true
                                text: (pane.selectedVideo?.syncIntercept ?? 0).toFixed(6); enabled: !!pane.selectedVideo && !pane.dirty
                                validator: DoubleValidator { notation: DoubleValidator.StandardNotation }
                                onEditingFinished: { const b=Number(text); if(Number.isFinite(b)) pane.shift(b-pane.selectedVideo.syncIntercept) }
                                StudioToolTip { visible: parent.hovered; text: "Video = rate × ROS + b. Positive b selects a later source video frame · 正值选择更晚视频帧；单位秒，可精确输入" }
                            }
                            StudioButton {
                                text: "↺"; Accessible.name: "Reset Time Offset · 偏移恢复零值"
                                enabled: !!pane.selectedVideo && !pane.dirty && pane.selectedVideo.syncIntercept !== 0
                                onClicked: pane.shift(-pane.selectedVideo.syncIntercept)
                                StudioToolTip { visible: parent.hovered; text: "Set time offset to zero; keep clock rate · 时间偏移恢复 0 s，保留时钟速率" }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 4
                            StudioButton { Layout.fillWidth: true; Layout.minimumWidth: 0; horizontalPadding: 4; text: "−10 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(-.01) }
                            StudioButton { Layout.fillWidth: true; Layout.minimumWidth: 0; horizontalPadding: 4; text: "−1 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(-.001) }
                            StudioButton { Layout.fillWidth: true; Layout.minimumWidth: 0; horizontalPadding: 4; text: "+1 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(.001) }
                            StudioButton { Layout.fillWidth: true; Layout.minimumWidth: 0; horizontalPadding: 4; text: "+10 ms"; enabled: !!pane.selectedVideo && !pane.dirty; onClicked: pane.shift(.01) }
                        }
                        StudioLabel {
                            Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: appearance.metrics.caption
                            text: !pane.selectedVideo ? "Import a video to adjust its offset · 导入视频后可调整"
                                : pane.dirty ? "Apply pending anchors before fine tuning · 请先应用待处理锚点"
                                : pane.selectedVideo.overlapEnd >= pane.selectedVideo.overlapBegin
                                    ? "Overlap · 有效重叠 " + pane.selectedVideo.overlapBegin.toFixed(3) + " — " + pane.selectedVideo.overlapEnd.toFixed(3) + " s"
                                    : "Overlap · N/A / 暂无有效重叠"
                            color: appearance.colors.secondaryText
                        }
                    }
                    StudioSection {
                        id: anchorsSection; sectionKey: "sync.anchors"
                        title: "Anchors · 同步锚点 (" + pane.draftAnchors.length + ")"; expanded: true
                        Layout.fillWidth: true
                        StudioLabel {
                            Layout.fillWidth: true; visible: pane.draftAnchors.length === 0; wrapMode: Text.Wrap
                            text: "Find the same event in both previews, then Add Anchor below the previews · 两侧定位同一事件后，点击预览下方添加锚点"
                            font.pixelSize: appearance.metrics.caption; color: appearance.colors.secondaryText
                        }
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
                                    text: "Δ " + (anchorRow.modelData.video-anchorRow.modelData.ros).toFixed(6) + " s"
                                }
                            }
                        }
                        StudioButton { text: "Clear Anchors · 清除锚点"; enabled: pane.draftAnchors.length > 0; onClicked: { pane.draftAnchors=[]; pane.dirty=true } }
                    }
                    StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; visible: !pane.fit.valid; text: pane.fit.error || ""; font.pixelSize: 11 }
                    StudioLabel {
                        Layout.fillWidth: true; wrapMode: Text.Wrap
                        visible: pane.fit.valid && pane.fit.maxResidual > .05
                        text: "Large anchor residual (>50 ms). Check event matching before applying.\n锚点残差较大，请核对是否为同一事件。"
                    }
                    StudioSection {
                        id: advancedSection; sectionKey: "sync.advanced"
                        title: "Clock & Event Cues · 时钟与事件候选"; expanded: false
                        Layout.fillWidth: true
                        StudioLabel {
                            Layout.fillWidth: true; text: "Master Clock · ROS Bag experiment\n时间基准：" + (pane.controller.nativeReplaySource.timeBasis || "No ROS data / 尚无数据") + "\n原始时间戳保持不变"
                            wrapMode: Text.Wrap; font.pixelSize: 11
                        }
                        StudioLabel {
                            id: driftDetails
                            Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 11
                            text: pane.selectedVideo ? "t_video = " + pane.selectedVideo.rate.toFixed(9) + " × t_ros " + (pane.selectedVideo.syncIntercept >= 0 ? "+ " : "− ") + Math.abs(pane.selectedVideo.syncIntercept).toFixed(6) + " s" : "Time mapping · 尚无时间映射"
                        }
                        StudioLabel {
                            Layout.fillWidth: true; wrapMode: Text.Wrap
                            text: !pane.fit.valid ? pane.fit.error : pane.draftAnchors.length ? "Fit RMSE " + (pane.fit.rmse*1000).toFixed(3) + " ms · Max " + (pane.fit.maxResidual*1000).toFixed(3)
                                + " ms\nClock Drift · 时钟漂移 " + ((pane.fit.scale-1)*1e6).toFixed(3) + " ppm\n锚点拟合残差不等于实际画面同步精度。" : "Add matching physical events to measure clock drift · 使用同一物理事件的锚点测量时钟漂移"
                            color: appearance.colors.secondaryText; font.pixelSize: 11
                        }
                        Repeater {
                            model: pane.draftAnchors
                            delegate: StudioLabel {
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 10
                                text: modelData.name + " · residual / 残差 "
                                    + (pane.fit.valid ? ((pane.fit.residuals?.[index] ?? 0)*1000).toFixed(3) + " ms" : "N/A")
                            }
                        }
                        StudioButton {
                            Layout.fillWidth: true
                            text: "Find Event Cues · 查找事件候选"
                            enabled: !pane.controller.loading && pane.controller.duration > 0
                            onClicked: {
                                eventCues.model = pane.controller.alignmentCandidates()
                                eventCues.currentIndex = -1
                            }
                            StudioToolTip { visible: parent.hovered; text: "Requires loaded ROS pose data. Suggestions still need a matching video event · 需要 ROS 位姿数据；候选仍须与视频中的同一事件核对" }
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
                    }
                    StudioButton {
                        text: "Reset Sync · 重置同步"; enabled: !!pane.selectedVideo
                        onClicked: { pane.pauseBoth(); pane.dirty=false; pane.controller.resetVideoSync(pane.selectedIndex); pane.loadDraft(); pane.persist() }
                        StudioToolTip { visible: parent.hovered; text: "Reset this video's anchors and mapping; other cameras stay unchanged · 恢复此视频的锚点和映射，不影响其他机位" }
                    }
                    StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; visible: pane.localError.length > 0; text: pane.localError }
                    StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; text: pane.controller.status; color: appearance.colors.secondaryText; font.pixelSize: 10 }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
