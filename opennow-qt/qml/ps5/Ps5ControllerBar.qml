import QtQuick
import OpenNOW

// Bottom controller prompt bar. Only visible while a controller is the active
// input device; touch and keyboard sessions hide it automatically.
Item {
    id: root
    objectName: "ps5ControllerBar"
    property bool controllerActive: AppController.inputMode === "controller"
    readonly property var prompts: [
        {glyph: "✕", label: qsTr("Select")},
        {glyph: "○", label: qsTr("Back")},
        {glyph: "△", label: qsTr("Search")},
        {glyph: "L1/R1", label: qsTr("Switch Tab")}
    ]
    visible: controllerActive
    height: visible ? 52 : 0
    Accessible.role: Accessible.StaticText
    Accessible.name: prompts.map(item => item.glyph + " " + item.label).join(", ")

    Rectangle {
        anchors.centerIn: parent
        width: row.implicitWidth + 36
        height: 36
        radius: 18
        color: Ps5SpaceTheme.overlayFill
        border.color: Ps5SpaceTheme.overlayBorder
        border.width: 1
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 22
            Repeater {
                model: root.prompts
                Row {
                    required property var modelData
                    spacing: 7
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.glyph
                        color: Ps5SpaceTheme.focusStroke
                        font.family: Theme.monoFont; font.pixelSize: 13; font.weight: Font.Bold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: Ps5SpaceTheme.textMuted
                        font.family: Theme.bodyFont; font.pixelSize: 13; font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
