import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: pane
    required property var controller
    readonly property var settings: controller.mainView
    readonly property string defaultTarget: "当前位姿 · Default pose"
    signal navigationRequested()
    enabled: !controller.loading
    StudioLabel { Layout.fillWidth: true; Layout.minimumWidth: 0; wrapMode: Text.Wrap; text: "Target Frame · 跟随目标坐标系"; color: appearance.colors.secondaryText }
    StudioSearchComboBox {
        id: targetPicker
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.maximumWidth: pane.width
        sourceModel: [pane.defaultTarget].concat(pane.controller.tfFrames)
        selectedText: pane.settings.targetFrame || pane.defaultTarget
        onChosen: value => pane.controller.setMainView({targetFrame: value === pane.defaultTarget ? "" : value})
    }
    StudioComboBox {
        id: followPicker
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.maximumWidth: pane.width
        model: ["预设跟随 · Preset", "仅位置 · Position", "位置与偏航 · Position + Yaw", "完整姿态 · Full Pose"]
        currentIndex: pane.settings.followMode ?? 0
        onActivated: index => pane.controller.setMainView({followMode: index})
    }
    StudioTarget {
        key: "visual.camera.target"; title: "Target Frame · 相机 TF 跟随目标"; keywords: "follow tf frame 跟随 坐标系"
        workspace: 0; category: "Camera · 相机"; target: targetPicker
        valueText: pane.settings.targetFrame || pane.defaultTarget
        resettable: true; modified: !!pane.settings.targetFrame
        onActivated: pane.navigationRequested()
        onResetRequested: pane.controller.setMainView({targetFrame: ""})
    }
    StudioTarget {
        key: "visual.camera.follow"; title: "Follow Mode · 相机跟随方式"; keywords: "yaw pose position 偏航 姿态 位置"
        workspace: 0; category: "Camera · 相机"; target: followPicker
        valueText: followPicker.currentText; resettable: true; modified: (pane.settings.followMode ?? 0) !== 0
        onActivated: pane.navigationRequested()
        onResetRequested: pane.controller.setMainView({followMode: 0})
    }
    StudioLabel { text: "Zoom · 相机缩放"; color: appearance.colors.secondaryText }
    RowLayout {
        Layout.fillWidth: true
        StudioSlider { Layout.fillWidth: true; from: .5; to: 4; value: pane.settings.zoom ?? 1; onMoved: pane.controller.setMainView({zoom: value}) }
        StudioTextField {
            id: zoomEditor; Layout.preferredWidth: 82
            text: Number(pane.settings.zoom ?? 1).toFixed(3)
            validator: DoubleValidator { bottom: .5; top: 4; decimals: 3; locale: "C" }
            onEditingFinished: if (acceptableInput) pane.controller.setMainView({zoom: Number(text)})
        }
        StudioButton { text: "↺"; implicitWidth: 28; onClicked: pane.controller.setMainView({zoom: 1}); Accessible.name: "Reset Zoom · 恢复相机缩放" }
    }
    StudioTarget {
        key: "visual.camera.zoom"; title: "Zoom · 相机缩放"; keywords: "distance follow distance 相机 距离 远近 缩放"
        workspace: 0; category: "Camera · 相机"; target: zoomEditor
        valueText: Number(pane.settings.zoom ?? 1).toFixed(3); resettable: true; modified: (pane.settings.zoom ?? 1) !== 1
        onActivated: pane.navigationRequested()
        onResetRequested: pane.controller.setMainView({zoom: 1})
    }
    StudioSection {
        id: followAdvanced
        sectionKey: "visual.camera.followAdvanced"; title: "Advanced Follow · 高级跟随"; expanded: false
        Layout.fillWidth: true
        GridLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.maximumWidth: pane.width
            columns: pane.width < 360 ? 1 : 2
            StudioLabel { text: "Follow Lag · 跟随滞后 (s)" }
            StudioTextField {
                id: lagEditor
                Layout.fillWidth: true; Layout.minimumWidth: 0
                text: pane.settings.followLag ?? 0
                validator: DoubleValidator { bottom: 0; top: 10; decimals: 3; locale: "C" }
                onEditingFinished: if (acceptableInput) pane.controller.setMainView({followLag: Number(text)})
                StudioToolTip { visible: parent.hovered; text: "Evaluate target pose at experiment time minus lag · 按实验时间减去滞后量解析目标位姿" }
            }
            StudioLabel { text: "Smoothing · 平滑窗口 (s)" }
            StudioTextField {
                id: smoothingEditor
                Layout.fillWidth: true; Layout.minimumWidth: 0
                text: pane.settings.smoothing ?? 0
                validator: DoubleValidator { bottom: 0; top: 10; decimals: 3; locale: "C" }
                onEditingFinished: if (acceptableInput) pane.controller.setMainView({smoothing: Number(text)})
                StudioToolTip { visible: parent.hovered; text: "Camera-only smoothing over experiment time; recorded data unchanged · 仅平滑相机，不修改原始实验数据" }
            }
        }
        StudioCheckBox {
            id: optical
            Layout.fillWidth: true; Layout.minimumWidth: 0
            Layout.maximumWidth: pane.width
            text: "Optical Frame · 光学坐标"
            checked: pane.settings.opticalFrame ?? false
            onClicked: pane.controller.setMainView({opticalFrame: checked})
            StudioToolTip { visible: optical.hovered; text: "仅用于 ROS 光学坐标约定：Z 向前，Y 向下。" }
        }
    }
    StudioTarget {
        key: "visual.camera.lag"; title: "Follow Lag · 跟随滞后"; keywords: "delay camera 延时 相机 滞后"
        workspace: 0; category: "Camera · 相机 / Advanced · 高级"; target: lagEditor
        valueText: (pane.settings.followLag ?? 0) + " s"; resettable: true; modified: (pane.settings.followLag ?? 0) !== 0
        onActivated: { pane.navigationRequested(); followAdvanced.expanded = true }
        onResetRequested: pane.controller.setMainView({followLag: 0})
    }
    StudioTarget {
        key: "visual.camera.smoothing"; title: "Smoothing · 相机平滑窗口"; keywords: "smooth window 平滑 跟随"
        workspace: 0; category: "Camera · 相机 / Advanced · 高级"; target: smoothingEditor
        valueText: (pane.settings.smoothing ?? 0) + " s"; resettable: true; modified: (pane.settings.smoothing ?? 0) !== 0
        onActivated: { pane.navigationRequested(); followAdvanced.expanded = true }
        onResetRequested: pane.controller.setMainView({smoothing: 0})
    }
    StudioLabel {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        font.pixelSize: appearance.metrics.caption
        color: appearance.colors.secondaryText
        text: "跟随与平滑按实验时间解析；缺少目标 TF 时显示诊断。留空使用项目位姿源。"
    }
}
