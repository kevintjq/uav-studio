import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property int workspace: 0
    readonly property var registry: typeof ui !== "undefined" ? ui : null
    property var rows: []
    function refresh() { rows = registry ? registry.entries.filter(e => e.favorite && e.workspace === workspace) : [] }
    onWorkspaceChanged: refresh()
    Component.onCompleted: refresh()
    Connections { target: root.registry; function onRegistryChanged() { root.refresh() } }
    visible: rows.length > 0
    Layout.fillWidth: true; spacing: 4
    StudioLabel { text: "★ Favorites · 常用参数"; font.bold: true }
    Repeater {
        model: root.rows
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            StudioButton {
                Layout.fillWidth: true
                text: parent.modelData.title + (parent.modelData.valueText ? " · " + parent.modelData.valueText : "")
                onClicked: root.registry.requestNavigation(parent.modelData.key)
                StudioToolTip { visible: parent.hovered; text: "Reveal control · 定位并调整参数" }
            }
            StudioButton { text: "★"; Accessible.name: "Unpin · 取消收藏"; onClicked: root.registry.toggleFavorite(parent.modelData.key) }
        }
    }
}
