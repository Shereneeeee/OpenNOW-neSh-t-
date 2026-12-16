import QtQuick
import QtQuick.Controls
import OpenNOW

// PS5 control center quick overlay rendered above a live stream. Translucent
// frosted-glass panels sit over the native video surface; the stream is never
// recreated or stopped while it is open.
FocusScope {
    id: root
    objectName: "ps5SpaceQuickOverlay"
    property bool opened: false
    readonly property bool present: reveal.present
    visible: present
    enabled: opened
    focus: opened

    signal resumeRequested()
    signal endSessionRequested()
    signal settingsRequested()

    function close() {
        resumeRequested()
    }

    anchors.fill: parent
    opacity: reveal.progress

    SequentialAnimation {
        id: reveal
        property real progress: 0.0
        readonly property bool present: progress > 0.001
        NumberAnimation {
            target: reveal; property: "progress"
            to: root.opened ? 1 : 0
            duration: AppController.reducedMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }

    // Dim the video slightly without touching presentation state.
    Rectangle { anchors.fill: parent; color: Qt.rgba(0.01, 0.02, 0.04, root.opened ? 0.45 : 0.0) }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(560, root.width - 80)
        height: content.implicitHeight + 56
        radius: 24
        color: Ps5SpaceTheme.overlayFill
        border.color: Ps5SpaceTheme.overlayBorder
        border.width: 1

        Column {
            id: content
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 28
            spacing: 16

            Row {
                width: parent.width
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Quick Menu")
                    color: Ps5SpaceTheme.textHigh
                    font.family: Theme.displayFont; font.pixelSize: 22; font.weight: Font.Black
                }
                Rectangle {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17
                    color: Qt.rgba(1, 1, 1, 0.08); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                    Text { anchors.centerIn: parent; text: "✕"; color: Ps5SpaceTheme.textHigh; font.pixelSize: 13 }
                    TapHandler { onTapped: root.close() }
                    Accessible.role: Accessible.Button; Accessible.name: qsTr("Resume")
                }
            }
            Row {
                width: parent.width
                spacing: 10
                Rectangle {
                    height: 38; radius: 19; width: 130
                    color: Ps5SpaceTheme.focusStroke
                    Text { anchors.centerIn: parent; text: qsTr("Resume"); color: Ps5SpaceTheme.pillText; font.family: Theme.displayFont; font.pixelSize: 13; font.weight: Font.Black }
                    TapHandler { onTapped: root.close() }
                    Accessible.role: Accessible.Button; Accessible.name: qsTr("Resume")
                }
                Rectangle {
                    height: 38; radius: 19; width: 140
                    color: Qt.rgba(1, 1, 1, 0.08); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                    Text { anchors.centerIn: parent; text: qsTr("All settings"); color: Ps5SpaceTheme.textHigh; font.family: Theme.bodyFont; font.pixelSize: 13; font.weight: Font.DemiBold }
                    TapHandler { onTapped: root.settingsRequested() }
                    Accessible.role: Accessible.Button; Accessible.name: qsTr("All settings")
                }
                Rectangle {
                    height: 38; radius: 19; width: 124
                    color: Qt.rgba(1, 1, 1, 0.08); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                    Text { anchors.centerIn: parent; text: qsTr("End Session"); color: "#FF8A80"; font.family: Theme.bodyFont; font.pixelSize: 13; font.weight: Font.DemiBold }
                    TapHandler { onTapped: root.endSessionRequested() }
                    Accessible.role: Accessible.Button; Accessible.name: qsTr("End Session")
                }
            }
            Rectangle { width: parent.width; height: 1; color: Ps5SpaceTheme.overlayBorder }
            Ps5FsrControls { width: parent.width }
        }
    }

    Ps5ControllerBar {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        z: 20
    }
    Keys.onEscapePressed: event => { root.close(); event.accepted = true }
}
