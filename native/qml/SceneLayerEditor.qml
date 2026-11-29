import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

ColumnLayout {
    id: editor
    required property var controller
    property string selectedId: ""
    signal navigationRequested()
    readonly property int selectedIndex: controller.sceneLayers.findIndex(layer => layer.id === selectedId)
    readonly property var selectedLayer: controller.sceneLayers[Math.max(0, selectedIndex)] ?? null

    function selectKind(kind) {
        const layer = selectedLayer?.kind === kind ? selectedLayer
            : controller.sceneLayers.find(row => row.kind === kind)
        if (layer) selectedId = layer.id
        else if (kind === "texts") addText.visible = true
        navigationRequested()
    }

    FileDialog {
        id: imageDialog
        title: "添加图片"
        nameFilters: ["图片 (*.png *.jpg *.jpeg *.webp *.bmp)"]
        onAccepted: editor.controller.addSceneImage(selectedFile)
    }

    RowLayout {
        Layout.fillWidth: true
        StudioButton { id: addImageButton; text: "Image · 添加图片"; enabled: !editor.controller.loading; onClicked: imageDialog.open() }
        StudioButton { id: addTextButton; text: "Text · 添加文字"; enabled: !editor.controller.loading; onClicked: addText.visible = !addText.visible }
    }

    RowLayout {
        id: addText
        visible: false
        Layout.fillWidth: true
        StudioTextField { id: newText; Layout.fillWidth: true; placeholderText: "Text content · 叠加文字" }
        StudioButton {
            text: "加入"
            enabled: newText.text.trim().length > 0 && !editor.controller.loading
            onClicked: {
                editor.controller.addSceneText(newText.text)
                addText.visible = false
                newText.clear()
            }
        }
    }

    StudioComboBox {
        id: layerPicker
        Layout.fillWidth: true
        model: editor.controller.sceneLayers
        visible: count > 0
        currentIndex: Math.max(0, editor.selectedIndex)
        textRole: "label"
        onActivated: (index) => editor.selectedId = editor.controller.sceneLayers[index].id
    }

    StudioLabel {
        visible: editor.selectedLayer === null
        Layout.fillWidth: true; wrapMode: Text.Wrap
        color: appearance.colors.secondaryText
        text: "Add an image or text above to edit its content and timing; a ROS Bag is not required.\n先添加图片或文字，即可编辑内容和显示时间；无需导入 ROS Bag。"
    }

    ColumnLayout {
        id: fields
        Layout.fillWidth: true
        visible: editor.selectedLayer !== null
        enabled: !editor.controller.loading
        readonly property bool picture: editor.selectedLayer?.kind === "images"

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            StudioLabel { text: "Start · 开始 (s)" }
            StudioTextField { id: start; Layout.fillWidth: true; text: editor.selectedLayer?.start.toString() ?? "" }
            StudioLabel { text: "End · 结束 (s)" }
            StudioTextField { id: end; Layout.fillWidth: true; text: editor.selectedLayer?.end.toString() ?? "" }
            StudioLabel { text: "Width · 图片宽度 (%)"; visible: fields.picture }
            StudioTextField { id: widthPercent; Layout.fillWidth: true; text: ((editor.selectedLayer?.width ?? .28) * 100).toFixed(1); visible: fields.picture }
            StudioLabel { text: "Content · 文字内容"; visible: !fields.picture }
            StudioTextField { id: textValue; Layout.fillWidth: true; text: editor.selectedLayer?.text ?? ""; visible: !fields.picture }
            StudioLabel { text: "Font Size · 字号"; visible: !fields.picture }
            StudioTextField { id: size; Layout.fillWidth: true; text: editor.selectedLayer?.size.toString() ?? ""; visible: !fields.picture }
            StudioLabel { text: "Text Color · 文字颜色"; visible: !fields.picture }
            StudioTextField { id: color; Layout.fillWidth: true; text: editor.selectedLayer?.color ?? ""; visible: !fields.picture }
        }

        StudioCheckBox {
            id: transparent
            text: "Transparent Background · 透明背景"
            checked: editor.selectedLayer?.transparent ?? true
            StudioToolTip { visible: transparent.hovered; text: "Controls the extra layer backdrop, not the original image pixels. Click Apply after editing.\n仅控制附加底板，不移除图片原始像素背景；修改后点击应用。" }
        }

        RowLayout {
            StudioButton {
                id: applyButton
                text: "Apply · 应用"
                onClicked: {
                    const settings = {start: Number(start.text.trim() || NaN), end: Number(end.text.trim() || NaN),
                                    transparent: transparent.checked}
                    if (editor.selectedLayer.kind === "images")
                        settings.width = Number(widthPercent.text) / 100
                    else {
                        settings.text = textValue.text
                        settings.size = Number(size.text)
                        settings.color = color.text.trim()
                    }
                    editor.controller.editSceneLayer(editor.selectedLayer.id, settings)
                }
            }
            StudioButton {
                text: "跳到图层"
                onClicked: {
                    editor.controller.pause()
                    editor.controller.seek(editor.selectedLayer.start)
                }
            }
            StudioButton { id: removeButton; text: "Remove · 移除"; onClicked: editor.controller.removeSceneLayer(editor.selectedLayer.id) }
        }
    }

    StudioTarget {
        key: "editor.scene.image.add"; title: "Add Image · 添加图片 / Logo"
        keywords: "png jpg jpeg photo picture logo 图片 照片 素材 标志"
        workspace: 2; category: "Image / Text · 图片与文字"; target: addImageButton
        onActivated: editor.navigationRequested()
    }
    StudioTarget {
        key: "editor.scene.text.add"; title: "Add Text · 添加文字与标题"
        keywords: "text title caption subtitle annotation 标题 字幕 科研标注"
        workspace: 2; category: "Image / Text · 图片与文字"; target: newText
        onActivated: { addText.visible = true; editor.navigationRequested() }
    }
    StudioTarget {
        key: "editor.scene.selection"; title: "Image / Text Layer · 图片与文字图层选择"
        keywords: "image text select 图片 文字 选择 图层"
        workspace: 2; category: "Image / Text · 图片与文字"
        target: editor.selectedLayer ? layerPicker : addImageButton
        valueText: editor.selectedLayer?.label || ""
        onActivated: editor.navigationRequested()
    }
    StudioTarget {
        key: "editor.scene.start"; title: "Image / Text Start · 图片与文字开始时间"
        keywords: "start begin time range visibility 显示区间 开始 时间"
        workspace: 2; category: "Image / Text · 图片与文字 / Timing · 时间"
        target: editor.selectedLayer ? start : addTextButton
        valueText: (editor.selectedLayer?.start ?? "") + " s"
        onActivated: editor.navigationRequested()
    }
    StudioTarget {
        key: "editor.scene.end"; title: "Image / Text End · 图片与文字结束时间"
        keywords: "end stop time range visibility 显示区间 结束 时间"
        workspace: 2; category: "Image / Text · 图片与文字 / Timing · 时间"
        target: editor.selectedLayer ? end : addTextButton
        valueText: (editor.selectedLayer?.end ?? "") + " s"
        onActivated: editor.navigationRequested()
    }
    StudioTarget {
        key: "editor.scene.image.width"; title: "Image Width · 图片宽度"
        keywords: "image logo scale resize size 宽度 图片 大小 比例 缩放"
        workspace: 2; category: "Image / Text · 图片与文字"
        target: fields.picture ? widthPercent : addImageButton
        valueText: fields.picture ? ((editor.selectedLayer?.width ?? .28) * 100).toFixed(1) + " %" : ""
        onActivated: editor.selectKind("images")
    }
    StudioTarget {
        key: "editor.scene.text.content"; title: "Text Content · 文字内容"
        keywords: "text title caption subtitle annotation 标题 字幕 科研标注 文本"
        workspace: 2; category: "Image / Text · 图片与文字"
        target: editor.selectedLayer?.kind === "texts" ? textValue : newText
        valueText: editor.selectedLayer?.kind === "texts" ? editor.selectedLayer.text : ""
        onActivated: editor.selectKind("texts")
    }
    StudioTarget {
        key: "editor.scene.text.size"; title: "Text Font Size · 文字字号"
        keywords: "font text size 字体 文字 大小 标题"
        workspace: 2; category: "Image / Text · 图片与文字"
        target: editor.selectedLayer?.kind === "texts" ? size : newText
        valueText: editor.selectedLayer?.kind === "texts" ? String(editor.selectedLayer.size) : ""
        onActivated: editor.selectKind("texts")
    }
    StudioTarget {
        key: "editor.scene.text.color"; title: "Text Color · 文字颜色"
        keywords: "text font color title 颜色 字体 标题"
        workspace: 2; category: "Image / Text · 图片与文字"
        target: editor.selectedLayer?.kind === "texts" ? color : newText
        valueText: editor.selectedLayer?.kind === "texts" ? editor.selectedLayer.color : ""
        onActivated: editor.selectKind("texts")
    }
    StudioTarget {
        key: "editor.scene.background"; title: "Image / Text Background · 图片与文字透明底"
        keywords: "transparent background opacity alpha 图片 文字 透明 背景 底板"
        workspace: 2; category: "Image / Text · 图片与文字 / Appearance · 外观"
        target: editor.selectedLayer ? transparent : addTextButton
        valueText: editor.selectedLayer ? (editor.selectedLayer.transparent ? "Transparent · 透明" : "Backdrop · 有底板") : ""
        onActivated: editor.navigationRequested()
    }
    StudioTarget {
        key: "editor.scene.apply"; title: "Apply Image / Text Properties · 应用图片与文字属性"
        keywords: "apply properties confirm image text 修改 属性 应用 图片 文字"
        workspace: 2; category: "Image / Text · 图片与文字"
        target: editor.selectedLayer ? applyButton : addTextButton
        onActivated: editor.navigationRequested()
    }
    StudioTarget {
        key: "editor.scene.remove"; title: "Remove Image / Text · 删除图片与文字图层"
        keywords: "remove delete image text 删除 移除 图片 文字 图层"
        workspace: 2; category: "Image / Text · 图片与文字"
        target: editor.selectedLayer ? removeButton : addTextButton
        onActivated: editor.navigationRequested()
    }
}
