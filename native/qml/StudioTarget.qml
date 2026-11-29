import QtQuick

// A lightweight adapter on an existing control; no second parameter state.
Item {
    id: root
    width: 0; height: 0
    visible: false
    property string key
    property string title
    property string keywords: ""
    property int workspace: 0
    property string category: ""
    property Item target: null
    property string valueText: ""
    property bool resettable: false
    property bool modified: false
    readonly property var registry: typeof ui !== "undefined" ? ui : null
    property string registeredKey: ""
    property Item registeredTarget: null
    signal activated()
    signal resetRequested()
    function update() {
        if (!registry) return
        if (registeredKey && (registeredKey !== key || registeredTarget !== target || !enabled)) {
            registry.unregisterTarget(registeredKey, registeredTarget)
            registeredKey = ""; registeredTarget = null
        }
        if (enabled && target) {
            registry.registerTarget(key, title, keywords, workspace, category, target, valueText, resettable, modified)
            registeredKey = key; registeredTarget = target
        }
    }
    onEnabledChanged: update()
    onTargetChanged: update()
    onKeyChanged: update()
    onTitleChanged: update()
    onKeywordsChanged: update()
    onCategoryChanged: update()
    onWorkspaceChanged: update()
    onValueTextChanged: update()
    onResettableChanged: update()
    onModifiedChanged: update()
    Component.onCompleted: update()
    Component.onDestruction: if (registry && registeredKey) registry.unregisterTarget(registeredKey, registeredTarget)
    Connections {
        target: root.registry
        function onNavigateRequested(key) {
            if (root.enabled && key === root.key) {
                root.activated()
                revealTimer.restart()
            }
        }
        function onResetRequested(key) { if (root.enabled && key === root.key && root.resettable) root.resetRequested() }
    }
    Timer {
        id: revealTimer; interval: 90
        onTriggered: {
            if (!root.target || !highlight.parent) return
            // Reveal from inner to outer scroll views after layouts settle.
            let ancestor = root.target.parent
            while (ancestor) {
                if (ancestor instanceof Flickable) {
                    const point = root.target.mapToItem(ancestor.contentItem, 0, 0)
                    ancestor.contentY = Math.max(0, Math.min(ancestor.contentHeight - ancestor.height,
                        point.y - Math.min(48, ancestor.height * .15)))
                }
                ancestor = ancestor.parent
            }
            root.target.forceActiveFocus(Qt.ShortcutFocusReason)
            const point = root.target.mapToItem(highlight.parent, 0, 0)
            highlight.x = point.x - 3; highlight.y = point.y - 3
            highlight.width = root.target.width + 6; highlight.height = root.target.height + 6
            highlight.visible = true
            highlightTimer.restart()
        }
    }
    Rectangle {
        id: highlight
        parent: root.target ? (root.target.Window.window?.contentItem ?? null) : null
        visible: false; z: 10000
        color: "transparent"
        border.color: appearance.colors.accent
        border.width: 2; radius: appearance.metrics.radius
    }
    Timer { id: highlightTimer; interval: 1800; onTriggered: highlight.visible = false }
}
