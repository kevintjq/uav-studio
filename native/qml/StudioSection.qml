import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    default property alias content: contents.data
    property string sectionKey: ""
    property string title: ""
    property bool expanded: true
    property bool ready: false
    readonly property var preferences: typeof ui !== "undefined" ? ui : null
    spacing: 6
    Layout.fillWidth: true
    Component.onCompleted: {
        if (preferences && sectionKey) expanded = preferences.sectionExpanded(sectionKey, expanded)
        ready = true
    }
    onExpandedChanged: if (ready && preferences && sectionKey) preferences.setSectionExpanded(sectionKey, expanded)
    data: [
    Connections {
        target: root.preferences
        function onPreferencesChanged() {
            if (root.sectionKey) root.expanded = root.preferences.sectionExpanded(root.sectionKey, root.expanded)
        }
    },
    StudioButton {
        Layout.fillWidth: true
        text: (root.expanded ? "⌄  " : "›  ") + root.title
        Accessible.name: root.title
        Accessible.description: root.expanded ? "Collapse · 收起" : "Expand · 展开"
        onClicked: root.expanded = !root.expanded
    },
    ColumnLayout { id: contents; Layout.fillWidth: true; visible: root.expanded; spacing: 7 }
    ]
}
