import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    readonly property bool ownsDeleteKey: true
    required property var controller
    property bool showTree: true
    property bool showInspector: true
    signal propertySelected(string id)
    signal browseTopicsRequested()
    signal renameRequested(string id)
    readonly property var selection: controller.selectedIndependentDisplay || ({})
    readonly property var rows: controller.independentDisplays
    property bool adding: false
    property var pendingTopic: ({})
    property string topicClass: ""
    property bool globalOptionsOpen: typeof ui !== "undefined" ? ui.sectionExpanded("visual.globalOptions", true) : true
    property bool globalStatusOpen: false
    property var collapsedGroups: ({})
    property var selectedIds: []
    property string selectionAnchor: ""
    readonly property var visibleRows: {
        const result = [], visited = {}, children = {}
        for (const row of rows) {
            const parent = row.parentId || ""
            if (!children[parent]) children[parent] = []
            children[parent].push(row)
        }
        function append(parent) {
            for (const row of children[parent] || []) {
                if (visited[row.id]) continue
                visited[row.id] = true
                result.push(row)
                if (!panel.collapsedGroups[row.id]) append(row.id)
            }
        }
        append("")
        return result
    }
    readonly property int warningCount: rows.filter(row => ["Unsupported", "Type Mismatch", "Decode Error", "Missing TF", "Topic Missing", "No Decoded Data"].includes(row.status)).length
    readonly property bool hasDataSource: !!panel.controller.nativeReplaySource.bag
    spacing: 7
    onGlobalOptionsOpenChanged: if (typeof ui !== "undefined") ui.setSectionExpanded("visual.globalOptions", globalOptionsOpen)

    function selectForProperty(kinds) {
        const current = kinds.includes(selection.kind) ? selection : rows.find(row => kinds.includes(row.kind))
        controller.selectIndependentDisplay(current ? current.id : "")
        propertySelected(current ? current.id : "")
    }
    component DisplayNumber: ColumnLayout {
        id: numberRow
        required property string title
        required property string field
        required property var kinds
        required property real defaultValue
        property real minimum: .1
        property real maximum: 512
        property real sliderMaximum: maximum
        property int decimals: 2
        property string unit: ""
        property string keywords: ""
        property string help: ""
        readonly property real number: Number(panel.selection[field] ?? defaultValue)
        Layout.fillWidth: true
        visible: kinds.includes(panel.selection.kind)
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            StudioLabel {
                Layout.fillWidth: true; text: numberRow.title
                color: Math.abs(numberRow.number - numberRow.defaultValue) > 1.e-8 ? appearance.colors.accent : appearance.colors.text
            }
            StudioButton {
                text: "↺"; implicitWidth: 28; Accessible.name: "Reset " + numberRow.title + " · 恢复默认值"
                onClicked: panel.edit(numberRow.field, numberRow.defaultValue)
                StudioToolTip { visible: parent.hovered; text: "Reset · 恢复默认值: " + numberRow.defaultValue + " " + numberRow.unit }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            StudioSlider {
                Layout.fillWidth: true; from: numberRow.minimum; to: numberRow.sliderMaximum
                value: numberRow.number
                onMoved: panel.edit(numberRow.field, value)
            }
            StudioTextField {
                id: preciseNumber; Layout.preferredWidth: 80
                text: numberRow.number.toFixed(numberRow.decimals)
                validator: DoubleValidator { bottom: numberRow.minimum; top: numberRow.maximum; decimals: numberRow.decimals; locale: "C" }
                onEditingFinished: if (acceptableInput) panel.edit(numberRow.field, Number(text))
                StudioToolTip { visible: parent.hovered; text: numberRow.help + "\n" + numberRow.minimum + " … " + numberRow.maximum + " " + numberRow.unit }
            }
            StudioLabel { visible: numberRow.unit.length > 0; text: numberRow.unit; color: appearance.colors.secondaryText }
        }
        StudioTarget {
            key: "visual.display." + numberRow.field; title: numberRow.title; keywords: numberRow.keywords
            workspace: 0; category: "Display · 显示 / " + (panel.selection.name || "Select Display · 选择显示")
            target: numberRow.kinds.includes(panel.selection.kind) ? preciseNumber : displaySelectionGuide
            enabled: panel.showInspector
            valueText: numberRow.number.toFixed(numberRow.decimals) + " " + numberRow.unit
            resettable: !!panel.selection.id; modified: Math.abs(numberRow.number - numberRow.defaultValue) > 1.e-8
            onActivated: panel.selectForProperty(numberRow.kinds)
            onResetRequested: panel.edit(numberRow.field, numberRow.defaultValue)
        }
    }

    onRowsChanged: selectedIds = selectedIds.filter(id => rows.some(row => row.id === id))
    Connections {
        target: panel.controller
        function onIndependentDisplaySelectionChanged() {
            const id = panel.controller.selectedIndependentDisplayId
            if (!id.length) panel.selectedIds = []
            else if (!panel.selectedIds.includes(id)) panel.selectedIds = [id]
        }
    }
    function beginRename() { Qt.callLater(() => { nameEditor.forceActiveFocus(); nameEditor.selectAll() }) }
    function select(id, modifiers) {
        let next = [id]
        if (modifiers & Qt.ShiftModifier) {
            const a = visibleRows.findIndex(row => row.id === selectionAnchor)
            const b = visibleRows.findIndex(row => row.id === id)
            if (a >= 0 && b >= 0) next = visibleRows.slice(Math.min(a, b), Math.max(a, b) + 1).map(row => row.id)
        } else if (modifiers & Qt.ControlModifier) {
            next = selectedIds.includes(id) ? selectedIds.filter(value => value !== id) : selectedIds.concat([id])
        }
        if (!(modifiers & Qt.ShiftModifier)) selectionAnchor = id
        selectedIds = next
        controller.selectIndependentDisplay(next.includes(id) ? id : (next.length ? next[next.length - 1] : ""))
        propertySelected(controller.selectedIndependentDisplayId)
    }
    function removeSelection() {
        const ids = selectedIds.length ? selectedIds : selection.id ? [selection.id] : []
        controller.removeIndependentDisplays(ids)
        selectedIds = []
    }
    function toggleGroup(id) {
        const next = Object.assign({}, collapsedGroups)
        next[id] = !next[id]
        collapsedGroups = next
    }

    function addByTopic(topic) {
        pendingTopic = topic || ({})
        const matches = controller.compatibleIndependentDisplays(pendingTopic.type || "")
        if (matches.length === 1) {
            const id = controller.addIndependentDisplay(matches[0].class, pendingTopic.name || "")
            if (id.length) propertySelected(id)
        } else {
            topicClass = matches.length ? matches[0].class : ""
            adding = true
        }
    }
    function edit(key, value) {
        if (!selection.id) return
        const patch = {}; patch[key] = value
        controller.editIndependentDisplay(selection.id, patch)
    }
    function depth(row) {
        let parent = row.parentId || "", count = 0
        const seen = {}
        while (parent.length && count < 24 && !seen[parent]) {
            seen[parent] = true; ++count
            const item = rows.find(value => value.id === parent)
            parent = item ? item.parentId || "" : ""
        }
        return count
    }

    StudioScrollView {
        objectName: "independentDisplaysScroll"
        visible: panel.showTree
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth
        clip: true
        ColumnLayout {
        width: parent.width
        spacing: 7
        StudioLabel { text: "Displays · 独立显示"; font.bold: true }
        StudioLabel {
            Layout.fillWidth: true; wrapMode: Text.Wrap
            color: appearance.colors.secondaryText
            text: "Standalone C++ / Qt · 独立渲染子集"
            font.pixelSize: appearance.metrics.caption
        }
        StudioButton {
            Layout.fillWidth: true; objectName: "independentGlobalOptions"
            text: (panel.globalOptionsOpen ? "⌄ " : "› ") + "Global Options · 全局选项"
            onClicked: panel.globalOptionsOpen = !panel.globalOptionsOpen
        }
        ColumnLayout {
            visible: panel.globalOptionsOpen; Layout.fillWidth: true
            StudioLabel { text: "Fixed Frame · 固定坐标系" }
            StudioSearchComboBox {
                Layout.fillWidth: true
                sourceModel: panel.controller.tfFrames
                selectedText: panel.controller.independentFixedFrame
                onChosen: value => panel.controller.setFixedFrame(value)
            }
            StudioTextField {
                id: fixedFrameEditor
                objectName: "independentFixedFrame"; Layout.fillWidth: true
                text: panel.controller.independentFixedFrame
                placeholderText: "map · 无数据可提前配置"
                onEditingFinished: panel.controller.setFixedFrame(text)
            }
            StudioTarget {
                key: "visual.fixedFrame"; title: "Fixed Frame · 固定坐标系"; keywords: "reference frame map odom world 参考坐标 全局坐标"
                workspace: 0; category: "Global Options · 全局选项"; target: fixedFrameEditor; enabled: panel.showTree
                valueText: panel.controller.independentFixedFrame
                onActivated: panel.globalOptionsOpen = true
            }
            StudioLabel { text: "Background Color · 场景背景" }
            StudioTextField {
                Layout.fillWidth: true; text: panel.controller.sceneBackground.toString()
                placeholderText: "#RRGGBB"
                onEditingFinished: panel.controller.sceneBackground = text
            }
        }
        StudioButton {
            Layout.fillWidth: true; objectName: "independentGlobalStatus"
            text: (panel.globalStatusOpen ? "⌄ " : "› ") + "Global Status · " + (panel.controller.independentDisplayLoading ? "Loading" : panel.warningCount ? panel.warningCount + " issue(s)" : panel.hasDataSource ? "Configured" : "No Data")
            onClicked: panel.globalStatusOpen = !panel.globalStatusOpen
        }
        StudioLabel {
            visible: panel.globalStatusOpen; Layout.fillWidth: true; wrapMode: Text.Wrap
            color: appearance.colors.secondaryText; font.pixelSize: appearance.metrics.caption
            text: panel.rows.length + " Displays · " + panel.warningCount + " issues\n"
                + (panel.hasDataSource ? "逐项检查 Display 状态；消息解码不代表原生插件兼容通过。" : "Waiting for Data · 可先配置属性，再导入数据。")
        }
        RowLayout {
            Layout.fillWidth: true
            StudioButton { Layout.fillWidth: true; text: panel.adding ? "Close · 收起" : "+ Add · 添加"; onClicked: { panel.pendingTopic = ({}); panel.adding = !panel.adding } }
            StudioButton { text: "Retry · 重试"; enabled: !panel.controller.independentDisplayLoading; onClicked: panel.controller.retryIndependentDisplays() }
        }
        ColumnLayout {
            visible: panel.adding; Layout.fillWidth: true
            RowLayout {
                Layout.fillWidth: true
                StudioButton { Layout.fillWidth: true; text: "By Type · 类型"; onClicked: panel.pendingTopic = ({}) }
                StudioButton { Layout.fillWidth: true; text: "By Topic · 话题"; onClicked: panel.browseTopicsRequested() }
            }
            StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; text: panel.pendingTopic.type ? "By Topic · " + panel.pendingTopic.name : "By Display Type · 按显示类型"; font.bold: true }
            StudioComboBox {
                id: typePicker; Layout.fillWidth: true
                model: panel.pendingTopic.type ? panel.controller.compatibleIndependentDisplays(panel.pendingTopic.type) : panel.controller.independentDisplayTypes
                textRole: "name"
            }
            StudioLabel { visible: typePicker.model.length === 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: appearance.colors.secondaryText; text: "No standalone geometry decoder for this message type. The Topic remains available in the browser.\n该消息没有独立几何解码器；仍可在 Topic Browser 查看数据。" }
            StudioTextField {
                id: initialTopic; Layout.fillWidth: true
                placeholderText: "/topic · 可稍后指定 Topic"
                text: panel.pendingTopic.name || ""
            }
            StudioComboBox {
                id: parentPicker; Layout.fillWidth: true
                readonly property var groups: [{ id: "", name: "Root · 根节点" }].concat(panel.rows.filter(value => value.kind === "group"))
                model: groups; textRole: "name"
            }
            StudioButton {
                Layout.fillWidth: true; text: "Create Display · 创建实例"
                enabled: typePicker.currentIndex >= 0
                onClicked: {
                    const type = typePicker.model[typePicker.currentIndex]
                    const group = parentPicker.groups[parentPicker.currentIndex]
                    const id = panel.controller.addIndependentDisplay(type.class, initialTopic.text, group ? group.id : "")
                    if (id.length) { panel.adding = false; panel.propertySelected(id) }
                }
            }
        }
        ListView {
            id: tree; objectName: "independentDisplayTree"; Layout.fillWidth: true
            Layout.preferredHeight: Math.max(100, Math.min(360, contentHeight))
            clip: true; boundsBehavior: Flickable.StopAtBounds
            model: panel.visibleRows
            keyNavigationEnabled: true
            Keys.onDeletePressed: panel.removeSelection()
            ScrollBar.vertical: StudioScrollBar { }
            delegate: Rectangle {
                id: displayRow
                required property var modelData
                width: tree.width; height: 64; radius: 5
                color: panel.selectedIds.includes(modelData.id) || panel.controller.selectedIndependentDisplayId === modelData.id ? appearance.colors.selection : appearance.colors.transparent
                RowLayout {
                    anchors.fill: parent; anchors.margins: 3
                    Item { Layout.preferredWidth: Math.min(64, 12 * panel.depth(displayRow.modelData)) }
                    StudioButton {
                        visible: displayRow.modelData.kind === "group"; implicitWidth: 22
                        text: panel.collapsedGroups[displayRow.modelData.id] ? "›" : "⌄"
                        Accessible.name: "Expand Group · 展开分组"
                        onClicked: panel.toggleGroup(displayRow.modelData.id)
                    }
                    StudioCheckBox {
                        checked: displayRow.modelData.enabled
                        Accessible.name: "Display enabled · 显示启用"
                        onToggled: panel.controller.editIndependentDisplay(displayRow.modelData.id, { enabled: checked })
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: displayLabels.implicitHeight
                        ColumnLayout {
                            id: displayLabels
                            anchors.fill: parent; spacing: 1
                            StudioLabel { Layout.fillWidth: true; text: displayRow.modelData.name; elide: Text.ElideMiddle; font.bold: panel.controller.selectedIndependentDisplayId === displayRow.modelData.id }
                            StudioLabel { Layout.fillWidth: true; text: displayRow.modelData.class; elide: Text.ElideMiddle; color: appearance.colors.secondaryText; font.pixelSize: 10 }
                            StudioLabel { Layout.fillWidth: true; text: displayRow.modelData.status; elide: Text.ElideRight; color: appearance.colors.secondaryText; font.pixelSize: 10 }
                        }
                        MouseArea {
                            anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPressed: mouse => {
                                tree.forceActiveFocus()
                                if (mouse.button !== Qt.RightButton || !panel.selectedIds.includes(displayRow.modelData.id)) panel.select(displayRow.modelData.id, mouse.modifiers)
                                if (mouse.button === Qt.RightButton) displayMenu.popup()
                            }
                            onDoubleClicked: if (displayRow.modelData.kind === "group") panel.toggleGroup(displayRow.modelData.id)
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; enabled: !!panel.selection.id
            StudioButton { Layout.fillWidth: true; text: "Copy · 复制"; onClicked: { const id = panel.controller.duplicateIndependentDisplay(panel.selection.id); if (id.length) panel.propertySelected(id) } }
            StudioButton { Layout.fillWidth: true; text: "Remove · 删除"; onClicked: panel.removeSelection() }
        }
        }
    }

    Menu {
        id: displayMenu; palette: StudioPalette {}
        MenuItem { text: "Rename · 重命名"; onTriggered: panel.renameRequested(panel.selection.id) }
        MenuItem { text: "Duplicate · 复制"; onTriggered: { const id = panel.controller.duplicateIndependentDisplay(panel.selection.id); if (id.length) panel.propertySelected(id) } }
        MenuItem { text: "Add Group · 添加分组"; onTriggered: panel.controller.addIndependentDisplay("rviz/Group") }
        MenuItem { text: "Remove · 删除选中显示"; onTriggered: panel.removeSelection() }
    }

    ColumnLayout {
        visible: panel.showInspector; Layout.fillWidth: true
        StudioLabel { Layout.fillWidth: true; text: "Display · " + (panel.selection.name || "选择显示"); font.bold: true; wrapMode: Text.Wrap }
        StudioLabel {
            id: displaySelectionGuide
            visible: !panel.selection.id; Layout.fillWidth: true; wrapMode: Text.Wrap
            text: "Select a compatible Display in the left tree, or use + Add to create one. Data is not required to configure it.\n在左侧选择适用的 Display，或通过「+ Add · 添加」创建；无数据也可提前配置。"
            color: appearance.colors.secondaryText
        }
        ColumnLayout {
            visible: !!panel.selection.id; Layout.fillWidth: true
            StudioTextField { id: nameEditor; Layout.fillWidth: true; text: panel.selection.name || ""; placeholderText: "Name · 名称"; onEditingFinished: panel.edit("name", text) }
            StudioLabel { Layout.fillWidth: true; text: panel.selection.class || ""; wrapMode: Text.Wrap; color: appearance.colors.secondaryText }
            StudioCheckBox { text: "Enabled · 启用"; checked: panel.selection.enabled ?? true; onToggled: panel.edit("enabled", checked) }
            StudioLabel { Layout.fillWidth: true; text: (panel.selection.status || "") + "\n" + (panel.selection.statusText || ""); wrapMode: Text.Wrap; color: appearance.colors.secondaryText }
            StudioLabel { visible: ["cloud","laser","path","marker","position"].indexOf(panel.selection.kind) >= 0; text: "Topic · 数据话题" }
            StudioSearchComboBox {
                Layout.fillWidth: true
                visible: ["cloud","laser","path","marker","position"].indexOf(panel.selection.kind) >= 0
                sourceModel: panel.controller.nativeReplaySource.topics || []
                selectedText: panel.selection.topic || ""
                onChosen: value => panel.edit("topic", value)
            }
            StudioTextField {
                id: topicEditor
                Layout.fillWidth: true
                visible: ["cloud","laser","path","marker","position"].indexOf(panel.selection.kind) >= 0
                text: panel.selection.topic || ""; placeholderText: "/topic"
                onEditingFinished: panel.edit("topic", text)
            }
            StudioTarget {
                key: "visual.display.topic"; title: "Topic · 显示数据话题"; keywords: "ros 数据源 话题 pointcloud path odometry"
                workspace: 0; category: "Display · 显示"
                target: ["cloud","laser","path","marker","position"].includes(panel.selection.kind) ? topicEditor : displaySelectionGuide
                enabled: panel.showInspector
                valueText: panel.selection.topic || ""
                onActivated: panel.selectForProperty(["cloud","laser","path","marker","position"])
            }
            StudioLabel { visible: panel.selection.kind !== "group" && !!panel.selection.supported; text: "Color · 颜色 #RRGGBB" }
            StudioTextField { id: displayColor; Layout.fillWidth: true; visible: panel.selection.kind !== "group" && !!panel.selection.supported; text: panel.selection.color || "#64c9ee"; onEditingFinished: panel.edit("color", text) }
            StudioTarget {
                key: "visual.display.color"; title: "Color · 显示颜色"; keywords: "pointcloud path trajectory tf 点云 轨迹 颜色"
                workspace: 0; category: "Display · 显示"
                target: panel.selection.kind !== "group" && !!panel.selection.supported ? displayColor : displaySelectionGuide
                enabled: panel.showInspector
                valueText: panel.selection.color || ""; resettable: !!panel.selection.id
                modified: !!panel.selection.color && panel.selection.color.toLowerCase() !== "#64c9ee"
                onActivated: panel.selectForProperty(["cloud","laser","path","marker","position","grid","axes","tf"])
                onResetRequested: panel.edit("color", "#64c9ee")
            }
            StudioCheckBox { visible: panel.selection.kind === "marker"; text: "Use Message Color · 使用消息颜色（若存在）"; checked: panel.selection.useMessageColor ?? true; onToggled: panel.edit("useMessageColor", checked) }
            StudioLabel { visible: panel.selection.kind === "cloud"; Layout.fillWidth: true; wrapMode: Text.Wrap; color: appearance.colors.secondaryText; text: "Standalone: uniform color. Native RGB/intensity transformers require the RViz backend.\n独立后端使用统一颜色；原生 RGB / 强度颜色转换需 RViz 后端。"; font.pixelSize: appearance.metrics.caption }
            DisplayNumber { title: "Alpha · 不透明度"; field: "alpha"; kinds: ["cloud","laser","path","marker","position","grid","axes","tf"]; defaultValue: 1; minimum: 0; maximum: 1; decimals: 3; keywords: "opacity transparency 透明度 点云 轨迹"; help: "Display content opacity · 显示内容不透明度" }
            DisplayNumber { title: "Point Size · 点大小"; field: "pointSize"; kinds: ["cloud","laser","position","marker"]; defaultValue: 3; sliderMaximum: 20; unit: "px"; keywords: "point cloud laser 点云大小 样式"; help: "Screen-space point size · 屏幕空间点大小" }
            DisplayNumber { title: "Line Width · 线宽"; field: "lineWidth"; kinds: ["path","marker","tf","grid","axes"]; defaultValue: 2; sliderMaximum: 20; unit: "px"; keywords: "trajectory path tf grid 轨迹粗细 坐标轴"; help: "Actual line width remains limited by the GPU · 实际线宽受 GPU 限制" }
            StudioLabel { visible: ["path","marker","tf","grid","axes"].indexOf(panel.selection.kind) >= 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: appearance.colors.secondaryText; text: "Effective line width is limited by this GPU's OpenGL support.\n实际线宽受当前 GPU 的 OpenGL 线宽上限限制。"; font.pixelSize: appearance.metrics.caption }
            DisplayNumber { title: "Decay Time · 历史点云保留时间"; field: "historySeconds"; kinds: ["cloud","laser","position"]; defaultValue: 0; minimum: 0; maximum: 86400; sliderMaximum: 30; decimals: 3; unit: "s"; keywords: "history decay 历史点云 保留时间 残影"; help: "0 = latest message; use precise input for long history · 0 仅最新消息，长历史使用精确输入" }
            StudioLabel { visible: panel.selection.kind === "grid"; text: "Cell Size · 网格尺寸（米）" }
            StudioTextField { Layout.fillWidth: true; visible: panel.selection.kind === "grid"; text: Number(panel.selection.properties?.["Cell Size"] ?? 1).toString(); onEditingFinished: panel.edit("Cell Size", Number(text)) }
            StudioLabel { visible: panel.selection.kind === "grid"; text: "Plane Cell Count · 网格格数" }
            StudioTextField { Layout.fillWidth: true; visible: panel.selection.kind === "grid"; text: Number(panel.selection.properties?.["Plane Cell Count"] ?? 20).toString(); onEditingFinished: panel.edit("Plane Cell Count", Number(text)) }
            StudioLabel { visible: panel.selection.kind === "axes"; text: "Length · 坐标轴长度（米）" }
            StudioTextField { Layout.fillWidth: true; visible: panel.selection.kind === "axes"; text: Number(panel.selection.properties?.Length ?? 1).toString(); onEditingFinished: panel.edit("Length", Number(text)) }
            StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; text: panel.selection.compatibility || ""; color: appearance.colors.secondaryText }
            StudioButton { Layout.fillWidth: true; text: "Remove Display · 删除显示"; onClicked: panel.controller.removeIndependentDisplays([panel.selection.id]) }
            StudioCheckBox {
                id: preserved; text: "Advanced · 原始 RViz 属性（保留）"
                checked: typeof ui !== "undefined" ? ui.sectionExpanded("visual.originalProperties", false) : false
                onClicked: if (typeof ui !== "undefined") ui.setSectionExpanded("visual.originalProperties", checked)
            }
            Repeater {
                model: preserved.checked ? panel.controller.independentDisplayProperties(panel.selection.id || "") : []
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; text: modelData.name; color: appearance.colors.secondaryText; font.pixelSize: 10 }
                    StudioLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; text: modelData.value; font.pixelSize: 11 }
                }
            }
        }
    }
}
