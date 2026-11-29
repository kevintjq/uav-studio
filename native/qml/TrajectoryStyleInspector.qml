import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    required property var controller
    property Item lineEntry: null
    property Item markerEntry: null
    readonly property var row: controller.canvasLayers.find(layer => layer.id === controller.canvas.selectedId) || ({})
    readonly property bool hasLine: controller.canvasLayers.some(layer => layer.sourceId === "line")
    readonly property bool hasEndpoint: controller.canvasLayers.some(layer => layer.sourceId === "start" || layer.sourceId === "goal")
    readonly property var line: controller.settings.edits?.line_style || ({})
    readonly property bool goal: row.sourceId === "goal"
    readonly property var marker: controller.settings.edits?.[goal ? "goal_style" : "start_style"] || ({})
    readonly property bool endpoint: row.sourceId === "start" || goal
    Layout.fillWidth: true
    function editMarker(key, value) { const patch = {}; patch[key] = value; controller.setEndpointStyle(goal, patch) }
    function selectElement(sourceId) {
        const row = controller.canvasLayers.find(layer => layer.sourceId === sourceId)
        if (row) controller.canvas.select(row.id)
        return !!row
    }
    function selectEndpoint() {
        if (endpoint) return
        if (!selectElement("start")) selectElement("goal")
    }

    StudioSection {
        id: lineSection
        sectionKey: "trajectory.line"; title: "Trajectory Line · 轨迹线"
        Layout.fillWidth: true; visible: root.row.sourceId === "line" || !root.controller.hasResult
        StudioNumber {
            id: lineWidth
            objectName: "trajectoryLineWidth"
            label: "Width · 线宽"; unit: "px"; minimum: .1; maximum: 512; sliderMaximum: 30; decimals: 2
            value: root.line.width ?? 2; defaultValue: 2; showReset: true
            onEditingStarted: root.controller.canvas.beginEdit()
            onEdited: value => root.controller.setLineStyle({width:value})
            onEditingFinished: root.controller.canvas.endEdit()
        }
        StudioLabel { text: "Color · 轨迹颜色"; color: (root.line.color || "#38a5eb") !== "#38a5eb" ? appearance.colors.accent : appearance.colors.text }
        RowLayout {
            Layout.fillWidth: true
            Rectangle { width: 24; height: 24; radius: 6; color: root.line.color || "#38a5eb"; border.color: appearance.colors.border }
            StudioTextField {
                id: lineColor
                Layout.fillWidth: true; text: root.line.color || "#38a5eb"
                Accessible.name: "Trajectory Color · 轨迹颜色"
                validator: RegularExpressionValidator { regularExpression: /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/ }
                onEditingFinished: if (acceptableInput) root.controller.setLineStyle({color:text})
                StudioToolTip { visible: parent.hovered; text: "Output color · 输出颜色，独立于软件亮暗主题。支持 #RRGGBB 或 #AARRGGBB。" }
            }
            StudioButton { text: "↺"; Accessible.name: "Reset Trajectory Color · 恢复轨迹颜色"; onClicked: root.controller.setLineStyle({color:"#38a5eb"}) }
        }
        StudioNumber {
            id: lineAlpha
            label: "Opacity · 轨迹不透明度"; unit: "%"; minimum: 0; maximum: 100; decimals: 1
            value: (root.line.opacity ?? 1)*100; defaultValue: 100; showReset: true
            onEditingStarted: root.controller.canvas.beginEdit()
            onEdited: value => root.controller.setLineStyle({opacity:value/100})
            onEditingFinished: root.controller.canvas.endEdit()
        }
        StudioComboBox {
            id: linePattern
            Layout.fillWidth: true
            model: ["Solid · 实线", "Dash · 虚线", "Dot · 点线", "Dash Dot · 点划线"]
            currentIndex: root.line.pattern ?? 0
            onActivated: root.controller.setLineStyle({pattern:currentIndex})
        }
    }
    StudioSection {
        id: markerSection
        sectionKey: "trajectory.endpoint"; title: root.goal ? "Goal · 终点" : "Start · 起点"
        Layout.fillWidth: true; visible: root.endpoint
        StudioNumber {
            id: markerSize
            objectName: "trajectoryEndpointDiameter"
            label: "Diameter · 圆形直径"; unit: "px"; minimum: .1; maximum: 2048; sliderMaximum: 120; decimals: 2
            value: root.marker.size ?? 12; defaultValue: 12; showReset: true
            onEditingStarted: root.controller.canvas.beginEdit()
            onEdited: value => root.editMarker("size", value)
            onEditingFinished: root.controller.canvas.endEdit()
        }
        StudioLabel { text: "Fill · 填充色" }
        RowLayout {
            Layout.fillWidth: true
            Rectangle { width: 24; height: 24; radius: 12; color: root.marker.fill || (root.goal ? "#ff453a" : "#34c759"); border.color: appearance.colors.border }
            StudioTextField {
                id: markerFill
                Layout.fillWidth: true; text: root.marker.fill || (root.goal ? "#ff453a" : "#34c759")
                Accessible.name: "Endpoint Fill · 起终点填充色"
                validator: RegularExpressionValidator { regularExpression: /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/ }
                onEditingFinished: if (acceptableInput) root.editMarker("fill", text)
            }
            StudioButton { text: "↺"; Accessible.name: "Reset Endpoint Fill · 恢复起终点填充"; onClicked: root.editMarker("fill", root.goal ? "#ff453a" : "#34c759") }
        }
        StudioNumber {
            id: markerAlpha
            label: "Opacity · 标记不透明度"; unit: "%"; minimum: 0; maximum: 100; decimals: 1
            value: (root.marker.opacity ?? 1)*100; defaultValue: 100; showReset: true
            onEditingStarted: root.controller.canvas.beginEdit()
            onEdited: value => root.editMarker("opacity", value/100)
            onEditingFinished: root.controller.canvas.endEdit()
        }
        StudioSection {
            id: markerDetails
            sectionKey: "trajectory.endpoint.details"; title: "Label & Stroke · 文字与描边"; expanded: false
            Layout.fillWidth: true
            StudioLabel { text: "Stroke · 描边色" }
            StudioTextField {
                Layout.fillWidth: true; text: root.marker.stroke || "#ffffff"
                validator: RegularExpressionValidator { regularExpression: /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/ }
                onEditingFinished: if (acceptableInput) root.editMarker("stroke", text)
            }
            StudioNumber {
                label: "Stroke Width · 描边粗细"; unit: "px"; minimum: 0; maximum: 512; sliderMaximum: 15; decimals: 2
                value: root.marker.stroke_width ?? 1.5; defaultValue: 1.5; showReset: true
                onEditingStarted: root.controller.canvas.beginEdit()
                onEdited: value => root.editMarker("stroke_width", value)
                onEditingFinished: root.controller.canvas.endEdit()
            }
            StudioCheckBox { text: "Label · 显示文字"; checked: root.marker.show_text ?? true; onToggled: root.editMarker("show_text", checked) }
            StudioTextField { id: markerText; Layout.fillWidth: true; text: root.marker.text || (root.goal ? "Goal" : "Start"); onEditingFinished: root.editMarker("text", text) }
            StudioCheckBox { text: "Timestamp · 实际时间"; checked: root.marker.show_time ?? false; onToggled: root.editMarker("show_time", checked) }
            StudioNumber {
                label: "Font Size · 标注字号"; unit: "px"; minimum: 1; maximum: 512; sliderMaximum: 72; decimals: 1
                value: root.marker.font_size ?? 12; defaultValue: 12; showReset: true
                onEditingStarted: root.controller.canvas.beginEdit()
                onEdited: value => root.editMarker("font_size", value)
                onEditingFinished: root.controller.canvas.endEdit()
            }
            StudioTextField {
                Layout.fillWidth: true; text: root.marker.text_color || "#202124"
                Accessible.name: "Endpoint Text Color · 起终点文字颜色"
                validator: RegularExpressionValidator { regularExpression: /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/ }
                onEditingFinished: if (acceptableInput) root.editMarker("text_color", text)
            }
        }
        StudioLabel {
            Layout.fillWidth: true; wrapMode: Text.Wrap; color: appearance.colors.secondaryText
            text: "Linked to real trajectory time; layer transforms change presentation only.\n关联真实轨迹时间；图层变换仅调整展示位置。"
            font.pixelSize: appearance.metrics.caption
        }
    }
    StudioTarget { key:"trajectory.line.width";title:"Trajectory Width · 轨迹线粗细";keywords:"line width trajectory 线宽 粗细";workspace:3;category:"Trajectory Line · 轨迹线";target:root.hasLine||!root.controller.hasResult?lineWidth:root.lineEntry;valueText:Number(root.line.width??2).toFixed(2)+" px";resettable:true;modified:Math.abs((root.line.width??2)-2)>.000001;onResetRequested:root.controller.setLineStyle({width:2});onActivated:{root.selectElement("line");lineSection.expanded=true} }
    StudioTarget { key:"trajectory.line.color";title:"Trajectory Color · 轨迹颜色";keywords:"line color 轨迹 颜色";workspace:3;category:"Trajectory Line · 轨迹线";target:root.hasLine||!root.controller.hasResult?lineColor:root.lineEntry;valueText:root.line.color||"#38a5eb";resettable:true;modified:(root.line.color||"#38a5eb")!=="#38a5eb";onResetRequested:root.controller.setLineStyle({color:"#38a5eb"});onActivated:{root.selectElement("line");lineSection.expanded=true} }
    StudioTarget { key:"trajectory.line.alpha";title:"Trajectory Opacity · 轨迹透明度";keywords:"alpha opacity transparent 轨迹 透明度";workspace:3;category:"Trajectory Line · 轨迹线";target:root.hasLine||!root.controller.hasResult?lineAlpha:root.lineEntry;valueText:((root.line.opacity??1)*100).toFixed(1)+"%";resettable:true;modified:Math.abs((root.line.opacity??1)-1)>.000001;onResetRequested:root.controller.setLineStyle({opacity:1});onActivated:{root.selectElement("line");lineSection.expanded=true} }
    StudioTarget { key:"trajectory.endpoint.size";title:"Marker Diameter · 起终点圆形直径";keywords:"start goal size diameter marker 起点 终点 圆形 大小 直径";workspace:3;category:"Trajectory Markers · 起终点";target:root.hasEndpoint?markerSize:root.markerEntry;onActivated:{root.selectEndpoint();markerSection.expanded=true} }
    StudioTarget { key:"trajectory.endpoint.label";title:"Marker Label · 起终点文字";keywords:"start goal label text 字号 文字 描边";workspace:3;category:"Trajectory Markers · 起终点";target:root.hasEndpoint?markerText:root.markerEntry;onActivated:{root.selectEndpoint();markerSection.expanded=true;markerDetails.expanded=true} }
}
