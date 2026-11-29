import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: timeline
    required property var controller
    required property int selectedIndex
    property var syncAnchors: []
    property real zoom: 1
    property real start: 0
    property real previewDelta: 0
    property bool editable: true
    readonly property real minimum: Math.min(0, ...controller.videoLayers.map(v => -v.syncIntercept / v.rate))
    readonly property real maximum: Math.max(.1, controller.duration,
        ...controller.videoLayers.map(v => v.sourceDuration > 0 ? (v.sourceDuration - v.syncIntercept) / v.rate : controller.duration))
    readonly property real span: Math.max(0.1, (maximum - minimum) / zoom)
    signal selected(int index)
    signal anchorSelected(int index)
    signal previewShift(real delta)
    signal commitShift(real delta)
    signal viewChanged()
    spacing: 5

    StudioTarget {
        key: "sync.timelineZoom"; title: "Timeline Zoom · 同步时间轴缩放"; keywords: "timeline zoom 时间轴 缩放 视野"; workspace: 1
        category: "Timeline · 时间轴"; target: zoomControl; valueText: timeline.zoom.toFixed(1) + "×"
        resettable: true; modified: timeline.zoom !== 1
        onResetRequested: { timeline.zoom = 1; timeline.start = timeline.minimum; timeline.viewChanged() }
    }
    RowLayout {
        Layout.fillWidth: true
        StudioLabel { text: "Sync Timeline · 同步时间轴"; font.weight: Font.DemiBold }
        Item { Layout.fillWidth: true }
        StudioLabel { text: "Zoom · 缩放" }
        StudioSlider {
            id: zoomControl; objectName: "syncTimelineZoom"
            Layout.preferredWidth: 130; from: 1; to: 30; value: timeline.zoom
            onMoved: { timeline.zoom = value; timeline.viewChanged() }
            StudioToolTip { visible: parent.hovered; text: "Zoom into the shared experiment clock; use the bottom slider to scroll · 放大统一实验时间轴，使用下方滑块平移" }
        }
        StudioButton {
            text: "Fit · 全部"; onClicked: { timeline.zoom = 1; timeline.start = timeline.minimum; timeline.viewChanged() }
            StudioToolTip { visible: parent.hovered; text: "Show the complete Bag and all video ranges · 同时显示完整 Bag 与所有视频区间" }
        }
    }
    Rectangle {
        id: viewport
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(176, 48 + timeline.controller.videoLayers.length * 34)
        color: appearance.colors.input; radius: appearance.metrics.radius
        clip: true
        readonly property real labelWidth: 112
        readonly property real trackWidth: Math.max(1, width - labelWidth - 8)
        function xAt(t) { return labelWidth + (t - timeline.start) / timeline.span * trackWidth }
        Repeater {
            model: 11
            delegate: Item {
                required property int index
                x: viewport.labelWidth + index / 10 * viewport.trackWidth
                width: 1; height: viewport.height
                Rectangle { y: 22; width: 1; height: parent.height; color: appearance.colors.separator }
                StudioLabel { x: -20; width: 58; text: (timeline.start + timeline.span * index / 10).toFixed(3); font.pixelSize: 10 }
            }
        }
        Rectangle {
            x: viewport.xAt(0); y: 25
            width: Math.max(0, timeline.controller.duration / timeline.span * viewport.trackWidth)
            height: 21; radius: 4; color: appearance.colors.accentFill; opacity: 0.3
        }
        StudioLabel { x: 8; y: 26; text: "ROS Bag"; font.pixelSize: 11; font.weight: Font.DemiBold }
        MouseArea {
            x: viewport.labelWidth; y: 0
            width: viewport.trackWidth; height: 47
            function seekAt(x) { timeline.controller.pause(); timeline.controller.seek(timeline.start + x / width * timeline.span) }
            onPressed: mouse => seekAt(mouse.x)
            onPositionChanged: mouse => { if (pressed) seekAt(mouse.x) }
        }
        Flickable {
            x: 0; y: 49; width: viewport.width; height: viewport.height - y
            contentHeight: trackRows.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: trackRows
                width: parent.width; spacing: 4
                Repeater {
                    model: timeline.controller.videoLayers
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        width: trackRows.width; height: 30
                        readonly property real delta: timeline.selectedIndex === index ? timeline.previewDelta : 0
                        readonly property real begin: -(modelData.syncIntercept + delta) / modelData.rate
                        Rectangle {
                            x: viewport.labelWidth; width: viewport.trackWidth; height: parent.height
                            color: appearance.colors.control; radius: 4
                        }
                        Rectangle {
                            id: clip
                            objectName: "syncVideoTrack-" + row.index
                            x: viewport.xAt(row.begin)
                            width: Math.max(12, (row.modelData.sourceDuration > 0 ? row.modelData.sourceDuration / row.modelData.rate : timeline.span) / timeline.span * viewport.trackWidth)
                            height: row.height
                            radius: 4; color: appearance.colors.accentFill
                            opacity: timeline.selectedIndex === row.index ? 0.8 : 0.35
                            MouseArea {
                                anchors.fill: parent
                                enabled: timeline.editable
                                cursorShape: Qt.SizeHorCursor
                                property real firstX: 0
                                property real delta: 0
                                onPressed: mouse => {
                                    timeline.controller.pause()
                                    timeline.selected(row.index)
                                    firstX = mapToItem(viewport, mouse.x, mouse.y).x
                                    delta = 0
                                }
                                onPositionChanged: mouse => {
                                    if (!pressed) return
                                    delta = -(mapToItem(viewport, mouse.x, mouse.y).x - firstX) / viewport.trackWidth * timeline.span * row.modelData.rate
                                    // Snap an existing physical event back onto its ROS anchor.
                                    for (const a of timeline.syncAnchors) {
                                        const target = a.video - row.modelData.rate * a.ros - row.modelData.syncIntercept
                                        if (Math.abs(delta - target) / row.modelData.rate / timeline.span * viewport.trackWidth < 7) { delta = target; break }
                                    }
                                    timeline.previewShift(delta)
                                }
                                onReleased: { timeline.commitShift(delta); delta = 0 }
                                onCanceled: { timeline.previewShift(0); delta = 0 }
                            }
                        }
                        Rectangle {
                            x: 0; width: viewport.labelWidth - 4; height: row.height
                            color: appearance.colors.input
                            StudioButton {
                                anchors.fill: parent
                                text: row.modelData.label
                                selected: timeline.selectedIndex === row.index
                                onClicked: timeline.selected(row.index)
                                StudioToolTip { visible: parent.hovered; text: row.modelData.label + "\nSelect this camera · 选择此机位，独立编辑其同步配置" }
                            }
                        }
                    }
                }
            }
        }
        Repeater {
            model: timeline.syncAnchors
            delegate: Rectangle {
                required property var modelData
                required property int index
                x: viewport.xAt(modelData.ros) - 4
                y: 13; width: 9; height: 11; radius: 2
                visible: x >= viewport.labelWidth && x < viewport.width
                color: appearance.colors.accent
                MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: timeline.anchorSelected(parent.index) }
            }
        }
        Rectangle {
            x: viewport.xAt(timeline.controller.position)
            y: 20; width: 2; height: viewport.height - y
            visible: x >= viewport.labelWidth && x <= viewport.width
            color: appearance.colors.text
        }
    }
    StudioLabel {
        Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: appearance.metrics.caption
        color: appearance.colors.secondaryText
        text: timeline.editable
            ? "Drag a video track to adjust its offset · 拖动视频轨道对齐；点击锚点定位；原始 Bag 时间不变"
            : "Apply or reset pending anchors to enable track dragging · 应用或重置待处理锚点后，可拖动轨道精调"
    }
    StudioSlider {
        objectName: "syncTimelineScroll"
        Layout.fillWidth: true
        from: timeline.minimum
        to: Math.max(from + 0.001, timeline.maximum - timeline.span)
        value: timeline.start
        onMoved: { timeline.start = value; timeline.viewChanged() }
        StudioToolTip { visible: parent.hovered; text: "Scroll the visible time range · 平移时间轴可见范围，不更改同步参数" }
    }
}
