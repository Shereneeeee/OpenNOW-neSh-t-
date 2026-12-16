import QtQuick
import QtQuick.Controls
import OpenNOW

// Frosted-glass PS5 settings panel. Hosts the AMD FSR 1.0 section and the
// Space UI toggle; launches the full settings screen for everything else.
FocusScope {
    id: root
    objectName: "ps5SpaceSettings"
    property bool opened: true
    readonly property bool spaceUiEnabled: ShellStore.settings.ps5SpaceUI === true

    signal closed()
    signal fullSettingsRequested()

    function close() {
        opened = false
        closed()
    }

    anchors.fill: parent
    visible: opened
    focus: opened

    Rectangle { anchors.fill: parent; color: Qt.rgba(0.02, 0.03, 0.06, 0.6); TapHandler { onTapped: root.close() } }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(640, root.width - 64)
        height: Math.min(560, root.height - 64)
        radius: 22
        color: Ps5SpaceTheme.overlayFill
        border.color: Ps5SpaceTheme.overlayBorder
        border.width: 1

        Column {
            anchors.fill: parent
            anchors.margins: 28
            spacing: 18

            Row {
                width: parent.width
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("PS5 Settings")
                    color: Ps5SpaceTheme.textHigh
                    font.family: Theme.displayFont; font.pixelSize: 22; font.weight: Font.Black
                }
                Rectangle {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17
                    color: Qt.rgba(1, 1, 1, 0.08); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                    Text { anchors.centerIn: parent; text: "✕"; color: Ps5SpaceTheme.textHigh; font.pixelSize: 13 }
                    TapHandler { onTapped: root.close() }
                    Accessible.role: Accessible.Button; Accessible.name: qsTr("Close")
                }
            }

            Rectangle {
                width: parent.width; height: 58; radius: 14
                color: Qt.rgba(1, 1, 1, 0.05); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 16; anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("PS5 Space UI")
                    color: Ps5SpaceTheme.textHigh
                    font.family: Theme.bodyFont; font.pixelSize: 14; font.weight: Font.DemiBold
                }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                    width: 76; height: 32; radius: 16
                    color: root.spaceUiEnabled ? Ps5SpaceTheme.ice : Qt.rgba(1, 1, 1, 0.14)
                    Rectangle {
                        x: root.spaceUiEnabled ? parent.width - width - 4 : 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24; height: 24; radius: 12; color: Ps5SpaceTheme.focusStroke
                        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }
                    TapHandler { onTapped: ShellStore.setSetting("ps5SpaceUI", !root.spaceUiEnabled) }
                    Accessible.role: Accessible.Button; Accessible.name: qsTr("PS5 Space UI")
                }
            }

            Rectangle { width: parent.width; height: 1; color: Ps5SpaceTheme.overlayBorder }

            Ps5FsrControls { width: parent.width }

            Item { width: 1; height: 1 }

            Rectangle {
                width: 190; height: 40; radius: 20
                color: Qt.rgba(1, 1, 1, 0.08); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: qsTr("All settings")
                    color: Ps5SpaceTheme.textHigh
                    font.family: Theme.bodyFont; font.pixelSize: 13; font.weight: Font.DemiBold
                }
                TapHandler { onTapped: root.fullSettingsRequested() }
                Accessible.role: Accessible.Button; Accessible.name: qsTr("All settings")
            }
        }
    }
    Keys.onEscapePressed: event => { root.close(); event.accepted = true }
}
