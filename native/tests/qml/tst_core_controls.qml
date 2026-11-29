import QtQuick
import QtTest
import "../../qml"

TestCase {
    id: suite
    name: "CoreUiControls"
    width: 480
    height: 700
    visible: true
    when: windowShown
    property string chosenValue: ""

    StudioSearchComboBox {
        id: picker
        x: 10; y: 10; width: 216
        sourceModel: ["/cloud", "/odometry", "/tf"]
        selectedText: "/odometry"
        onChosen: value => suite.chosenValue = value
    }
    // Layout fixture only: no simulated ROS reception or rendering is certified here.
    QtObject {
        id: inspectorData
        property var topics: ["/cloud", "/tf"]
        property string selectedTopic: ""
        property string selectedType: ""
        property var lastInspection: []
        property bool working: false
        property string status: "Message status"
        property string fields: "field: 1\nfield_name_with_long_identifier: []"
        property url preview: ""
        property int arrayPage: 0
        property int arrayPageCount: 3
        signal changed()
        function inspect(topic, type) { selectedTopic = topic; selectedType = type || ""; lastInspection = [topic, type || ""] }
        function cancel() {}
        function setArrayPage(page) { arrayPage = page }
    }
    QtObject {
        id: controller
        property real position: 1
        property real duration: 2
        property bool loading: false
        function seek(seconds) { position = seconds }
        function pause() {}
    }
    TopicInspector {
        id: inspectorPane
        x: 240; y: 10; width: 216; height: 660
        inspector: inspectorData
        controller: controller
    }
    function init() {
        appearance.mode = 0
        picker.popup.close()
        suite.chosenValue = ""
        inspectorData.selectedTopic = ""
        inspectorData.selectedType = ""
        inspectorData.lastInspection = []
    }
    function test_searchKeyboard() {
        mouseClick(picker, 20, 15)
        tryCompare(picker.popup, "visible", true)
        const search = findChild(picker, "searchField")
        const choices = findChild(picker, "searchChoices")
        verify(search !== null && choices !== null)
        tryCompare(choices, "currentIndex", 1)
        keyClick(Qt.Key_Down)
        tryCompare(choices, "currentIndex", 2)
        keyClick(Qt.Key_Return)
        compare(suite.chosenValue, "/tf")
        tryCompare(picker.popup, "visible", false)
    }
    function test_emptySearchAndEscape() {
        mouseClick(picker, 20, 15)
        tryCompare(picker.popup, "visible", true)
        keyClick(Qt.Key_Z)
        keyClick(Qt.Key_Z)
        const choices = findChild(picker, "searchChoices")
        tryCompare(choices, "count", 0)
        keyClick(Qt.Key_Return)
        compare(suite.chosenValue, "")
        verify(picker.popup.visible)
        keyClick(Qt.Key_Escape)
        tryCompare(picker.popup, "visible", false)
    }
    function test_topicInspectorFitsNarrowPanel_data() {
        return [{ tag: "light", mode: 0 }, { tag: "dark", mode: 1 }]
    }
    function test_externalTopicSelectionAndReload() {
        const topicPicker = findChild(inspectorPane, "inspectTopicPicker")
        const reload = findChild(inspectorPane, "reloadTopicMessage")
        verify(topicPicker !== null && reload !== null)
        compare(reload.enabled, false)
        // Topic Browser and message Inspector share the backend selection,
        // including the type discriminator for bags with multiple connections.
        inspectorData.selectedTopic = "/cloud"
        inspectorData.selectedType = "sensor_msgs/PointCloud2"
        tryCompare(topicPicker, "selectedText", "/cloud")
        tryCompare(reload, "enabled", true)
        mouseClick(reload)
        compare(inspectorData.lastInspection, ["/cloud", "sensor_msgs/PointCloud2"])
        topicPicker.chosen("/tf")
        tryCompare(topicPicker, "selectedText", "/tf")
        inspectorData.selectedTopic = "/cloud"
        tryCompare(topicPicker, "selectedText", "/cloud")
        inspectorData.selectedTopic = ""
        tryCompare(reload, "enabled", false)
    }
    function test_topicInspectorFitsNarrowPanel(data) {
        appearance.mode = data.mode
        wait(50)
        verify(inspectorPane.implicitWidth <= 216, "Inspector minimum width exceeds narrow panel")
        for (let i = 0; i < inspectorPane.children.length; ++i) {
            const child = inspectorPane.children[i]
            if (child.visible && child.width !== undefined)
                verify(child.x + child.width <= inspectorPane.width + 1, "Inspector child overflows panel")
        }
    }
    Component {
        id: navigationFixture
        Item {
            id: fixture
            width: 440; height: 320
            property int navigations: 0
            property real value: .5
            StudioSection {
                id: section
                objectName: "testDiscoverySection"
                width: 420; sectionKey: "test.discovery"; title: "Advanced · 高级"; expanded: false
                StudioNumber {
                    id: parameter
                    objectName: "testDiscoveryNumber"
                    label: "Alpha · 透明度"; value: fixture.value
                    minimum: 0; maximum: 1; decimals: 3; defaultValue: 1; showReset: true
                    onEdited: result => fixture.value = result
                }
            }
            StudioTarget {
                key: "test.discovery.opacity"; title: "Alpha · 验证透明度"; keywords: "opacity transparent 历史点云"; workspace: 0
                category: "Test · 验证"; target: parameter; resettable: true; modified: section.parent.value !== 1
                valueText: String(section.parent.value)
                onActivated: { section.expanded = true; ++section.parent.navigations }
                onResetRequested: section.parent.value = 1
            }
        }
    }
    function test_discoveryNavigationFavoritesAndState() {
        ui.setSectionExpanded("test.discovery", false)
        if (ui.isFavorite("test.discovery.opacity")) ui.toggleFavorite("test.discovery.opacity")
        const item = createTemporaryObject(navigationFixture, suite)
        verify(item !== null)
        const section = findChild(item, "testDiscoverySection")
        compare(section.expanded, false)
        compare(ui.search("验证透明度", 0).length, 1)
        compare(ui.search("opacity", 0).filter(e => e.key === "test.discovery.opacity").length, 1)
        compare(ui.search("历史点云", 0).filter(e => e.key === "test.discovery.opacity").length, 1)
        ui.requestNavigation("test.discovery.opacity")
        tryCompare(section, "expanded", true)
        compare(item.navigations, 1)
        compare(ui.sectionExpanded("test.discovery", false), true)
        ui.toggleFavorite("test.discovery.opacity")
        verify(ui.isFavorite("test.discovery.opacity"))
        verify(ui.search("验证透明度", 0)[0].favorite)
        ui.requestReset("test.discovery.opacity")
        compare(item.value, 1)
        section.expanded = false
        compare(ui.sectionExpanded("test.discovery", true), false)
        ui.toggleFavorite("test.discovery.opacity")
        ui.setState("test.state", {section: 3, scroll: 42})
        compare(ui.state("test.state", {}).scroll, 42)
    }
}
