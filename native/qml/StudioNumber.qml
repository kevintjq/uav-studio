import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string label: ""
    property real value: 0
    property real minimum: 0
    property real maximum: 1
    property real sliderMinimum: minimum
    property real sliderMaximum: maximum
    property int decimals: 2
    property string unit: ""
    property real defaultValue: 0
    property bool showReset: false
    property bool showSlider: true
    property string help: ""
    signal edited(real value)
    signal editingStarted()
    signal editingFinished()
    readonly property bool modified: showReset && Math.abs(value - defaultValue) > Math.pow(10, -decimals) * .5
    Layout.fillWidth: true
    spacing: 2
    RowLayout {
        Layout.fillWidth: true
        StudioLabel { Layout.fillWidth: true; text: root.label + (root.modified ? " •" : ""); wrapMode: Text.Wrap; color: root.modified ? appearance.colors.accent : appearance.colors.text }
        StudioTextField {
            objectName: "numberInput"
            Layout.preferredWidth: 78
            text: Number(root.value).toFixed(root.decimals)
            validator: DoubleValidator { bottom: root.minimum; top: root.maximum; decimals: root.decimals; locale: "C" }
            Accessible.name: root.label + (root.unit ? " " + root.unit : "")
            onEditingFinished: if (acceptableInput) root.edited(Number(text))
            StudioToolTip { visible: parent.hovered; text: root.help || (root.label + "\n" + root.minimum + " – " + root.maximum + " " + root.unit) }
        }
        StudioLabel { visible: root.unit.length > 0; text: root.unit; color: appearance.colors.secondaryText }
        StudioButton {
            visible: root.showReset; text: "↺"; enabled: root.modified
            Accessible.name: "Reset " + root.label + " · 恢复默认值"
            onClicked: root.edited(root.defaultValue)
            StudioToolTip { visible: parent.hovered; text: "Reset · 默认 " + root.defaultValue + " " + root.unit }
        }
    }
    StudioSlider {
        objectName: "numberSlider"
        visible: root.showSlider
        Layout.fillWidth: true; from: root.sliderMinimum; to: root.sliderMaximum
        value: root.value
        onPressedChanged: pressed ? root.editingStarted() : root.editingFinished()
        onMoved: root.edited(Number(value.toFixed(root.decimals)))
        Accessible.name: root.label
    }
}
