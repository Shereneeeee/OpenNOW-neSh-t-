import QtQuick
import QtQuick.Controls
import OpenNOW

// AMD FSR 1.0 mode + RCAS sharpness controls shared by the PS5 settings panel
// and the in-stream quick overlay. Writes directly to persistent core settings.
Item {
    id: root
    objectName: "ps5FsrControls"
    readonly property var settings: ShellStore.settings || ({})
    readonly property string mode: String(settings.fsrMode || "off")
    readonly property real sharpness: Math.min(1, Math.max(0, Number(settings.fsrSharpness ?? 0.8)))
    implicitHeight: content.implicitHeight
    implicitWidth: content.implicitWidth

    function selectMode(value) {
        const upscaling = value === "off" ? "off" : "fsr1"
        ShellStore.setSetting("upscaling", upscaling)
        ShellStore.setSetting("fsrMode", value)
    }

    Column {
        id: content
        width: parent.width
        spacing: 12

        Row {
            width: parent.width
            spacing: 10
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("AMD FSR 1.0 Upscaling")
                color: Ps5SpaceTheme.textHigh
                font.family: Theme.displayFont; font.pixelSize: 17; font.weight: Font.Bold
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                radius: 9; height: 18; width: tag.implicitWidth + 14
                color: Qt.rgba(0.61, 0.84, 1.0, 0.18)
                Text {
                    id: tag; anchors.centerIn: parent
                    text: qsTr("EASU + RCAS")
                    color: Ps5SpaceTheme.ice
                    font.family: Theme.monoFont; font.pixelSize: 10; font.weight: Font.Bold
                }
            }
        }
        Text {
            width: parent.width
            text: qsTr("Lower-end devices should use Performance (2.0x) to request a smaller stream and upscale on the GPU.")
            color: Ps5SpaceTheme.textMuted
            wrapMode: Text.WordWrap
            font.family: Theme.bodyFont; font.pixelSize: 12
        }
        Flow {
            width: parent.width
            spacing: 8
            Repeater {
                model: Ps5SpaceTheme.fsrModes
                Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool selected: root.mode === modelData.value
                    radius: height / 2
                    height: 32
                    width: chipText.implicitWidth + 24
                    color: selected ? Ps5SpaceTheme.focusStroke : Qt.rgba(1, 1, 1, 0.08)
                    border.color: selected ? Ps5SpaceTheme.focusStroke : Ps5SpaceTheme.overlayBorder
                    border.width: 1
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: chip.modelData.label
                        color: chip.selected ? Ps5SpaceTheme.pillText : Ps5SpaceTheme.textHigh
                        font.family: Theme.bodyFont; font.pixelSize: 12; font.weight: Font.DemiBold
                    }
                    TapHandler { onTapped: root.selectMode(chip.modelData.value) }
                    Accessible.role: Accessible.Button
                    Accessible.name: chipText.text
                }
            }
        }
        Row {
            width: parent.width
            spacing: 12
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("RCAS sharpness")
                color: Ps5SpaceTheme.textHigh
                font.family: Theme.bodyFont; font.pixelSize: 13; font.weight: Font.DemiBold
            }
            Slider {
                id: sharpnessSlider
                width: Math.max(120, parent.width - 230)
                anchors.verticalCenter: parent.verticalCenter
                from: 0; to: 1; stepSize: 0.05
                value: root.sharpness
                onMoved: ShellStore.setSetting("fsrSharpness", Math.round(value * 100) / 100)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.sharpness.toFixed(2)
                color: Ps5SpaceTheme.ice
                font.family: Theme.monoFont; font.pixelSize: 12
            }
        }
    }
}
