import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: root
    property int workspace: 0
    property var results: []
    property int selectedIndex: 0
    readonly property var names: ["Visualization · 数据可视化", "Synchronization · 编辑与同步", "Video Editor · 视频剪辑", "Trajectory Studio · 科研制图"]
    readonly property var registry: typeof ui !== "undefined" ? ui : null
    width: Math.min(720, parent ? parent.width - 48 : 720)
    height: Math.min(560, parent ? parent.height - 80 : 560)
    x: parent ? (parent.width - width) / 2 : 0
    y: parent ? Math.max(24, parent.height * .1) : 0
    modal: true; focus: true; padding: 16
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    background: Rectangle { color: appearance.colors.panel; radius: appearance.metrics.panelRadius; border.color: appearance.colors.border }
    function refresh() {
        results = registry ? registry.search(search.text, workspace) : []
        selectedIndex = Math.min(Math.max(0, selectedIndex), Math.max(0, results.length - 1))
    }
    function choose(index) {
        if (index < 0 || index >= results.length) return
        const key = results[index].key
        close(); registry.requestNavigation(key)
    }
    onOpened: { search.text = ""; selectedIndex = 0; refresh(); search.forceActiveFocus() }
    Connections { target: root.registry; function onRegistryChanged() { if (root.opened) root.refresh() } }
    ColumnLayout {
        anchors.fill: parent; spacing: 10
        StudioTextField {
            id: search; objectName: "globalCommandSearch"
            Layout.fillWidth: true
            placeholderText: "Search features & parameters · 搜索功能或参数   Ctrl+K"
            onTextChanged: { root.selectedIndex = 0; root.refresh() }
            Keys.onDownPressed: root.selectedIndex = Math.min(root.results.length - 1, root.selectedIndex + 1)
            Keys.onUpPressed: root.selectedIndex = Math.max(0, root.selectedIndex - 1)
            Keys.onReturnPressed: root.choose(root.selectedIndex)
            Keys.onEnterPressed: root.choose(root.selectedIndex)
        }
        StudioLabel { text: "↑ ↓ Select · 选择    Enter Reveal · 定位    ★ Pin · 收藏    Esc Close · 关闭"; color: appearance.colors.secondaryText; font.pixelSize: appearance.metrics.caption }
        ListView {
            id: choices; objectName: "globalCommandResults"
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 4
            model: root.results; currentIndex: root.selectedIndex
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: ListView.view.width; height: 68; radius: appearance.metrics.radius
                color: root.selectedIndex === index ? appearance.colors.selection : appearance.colors.transparent
                RowLayout {
                    anchors.fill: parent; anchors.margins: 8
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        StudioLabel { Layout.fillWidth: true; text: row.modelData.title + (row.modelData.modified ? " •" : ""); font.bold: true; elide: Text.ElideRight }
                        StudioLabel { Layout.fillWidth: true; text: root.names[row.modelData.workspace] + " › " + row.modelData.category; color: appearance.colors.secondaryText; font.pixelSize: appearance.metrics.caption; elide: Text.ElideRight }
                        TapHandler { acceptedButtons: Qt.LeftButton; onTapped: root.choose(row.index); gesturePolicy: TapHandler.ReleaseWithinBounds }
                    }
                    StudioButton {
                        text: row.modelData.favorite ? "★" : "☆"
                        Accessible.name: "Favorite · 收藏 " + row.modelData.title
                        onClicked: root.registry.toggleFavorite(row.modelData.key)
                    }
                    StudioButton {
                        visible: row.modelData.resettable
                        text: "↺"; Accessible.name: "Reset · 恢复默认 " + row.modelData.title
                        onClicked: root.registry.requestReset(row.modelData.key)
                    }
                    StudioButton { text: "↵"; Accessible.name: "Reveal · 定位 " + row.modelData.title; onClicked: root.choose(row.index) }
                }
            }
            StudioLabel { anchors.centerIn: parent; visible: root.results.length === 0; text: "No matching controls · 没有匹配项\nTry Topic / Alpha / 同步 / 透明度"; horizontalAlignment: Text.AlignHCenter; color: appearance.colors.secondaryText }
            ScrollBar.vertical: StudioScrollBar {}
        }
    }
}
