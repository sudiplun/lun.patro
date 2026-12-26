import QtQuick
import qs.Commons

// A labelled progress bar: name on the left, percentage on the right.
Item {
    id: rail

    property string label: ""
    property string valueText: ""
    property real progress: 0
    property string tooltipText: ""
    property color labelColor
    property color valueColor
    property color barColor
    property string fontFamily: Style.font.family
    readonly property bool hovered: railMouse.containsMouse

    signal doubleClicked

    implicitHeight: Math.max(labelText.implicitHeight, percentText.implicitHeight, Style.space(10))

    Text {
        id: labelText
        // Shared width, so stacked rails start at the same place.
        width: Math.max(implicitWidth, Style.space(38))
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: rail.label
        color: rail.labelColor
        font.family: rail.fontFamily
        font.pixelSize: Style.font.bodySmall
    }

    Text {
        id: percentText
        width: Math.max(implicitWidth, Style.space(32))
        horizontalAlignment: Text.AlignRight
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: rail.valueText
        color: rail.valueColor
        font.family: rail.fontFamily
        font.pixelSize: Style.font.bodySmall
    }

    Rectangle {
        anchors.left: labelText.right
        anchors.right: percentText.left
        anchors.leftMargin: Style.space(12)
        anchors.rightMargin: Style.space(12)
        anchors.verticalCenter: parent.verticalCenter
        height: Style.space(6)
        radius: Style.cornerRadius > 0 ? height / 2 : 0
        color: Qt.alpha(rail.barColor, 0.15)

        Rectangle {
            width: Math.round(parent.width * Math.max(0, Math.min(1, rail.progress)))
            height: parent.height
            radius: parent.radius
            color: rail.barColor

            Behavior on width {
                NumberAnimation {
                    duration: Style.duration(160)
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    MouseArea {
        id: railMouse
        anchors.fill: parent
        hoverEnabled: true
        onDoubleClicked: rail.doubleClicked()
    }
}
