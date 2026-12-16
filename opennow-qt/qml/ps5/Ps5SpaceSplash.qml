pragma ComponentBehavior: Bound
import QtQuick
import OpenNOW

// PS5-style boot splash: obsidian radial glow, drifting dust particles, bloom
// emblem. Always completes in under 1.5 s and skips on any tap/key/controller
// button so low-end Android devices never wait on it.
Item {
    id: root
    objectName: "ps5SpaceSplash"
    property bool active: true
    readonly property int durationMs: AppController.reducedMotion ? 0
        : Math.round(Ps5SpaceTheme.splashMs * Ps5SpaceTheme.splashDurationScale)
    signal finished()

    visible: active
    opacity: active ? 1 : 0
    z: 5000
    focus: active

    function skip() {
        if (!active)
            return
        timer.stop()
        root.finish()
    }
    function finish() {
        if (!active)
            return
        active = false
        root.finished()
    }
    onActiveChanged: if (active) {
        bloom.restart()
        timer.restart()
    }
    Component.onCompleted: if (active) {
        bloom.restart()
        timer.restart()
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Ps5SpaceTheme.voidTop }
            GradientStop { position: 1; color: Ps5SpaceTheme.voidBottom }
        }
    }
    // Soft off-centre bloom that stands in for a radial gradient without a shader asset.
    Rectangle {
        width: parent.width * 0.85; height: parent.height * 0.85
        anchors.centerIn: parent
        rotation: 45
        color: Ps5SpaceTheme.voidBottom
        opacity: 0.55
    }

    Repeater {
        model: 28
        Item {
            id: dust
            required property int index
            readonly property real seed: index * 0.618
            x: ((seed * 7.3) % 1) * root.width
            y: root.height * (0.35 + ((seed * 3.1) % 1) * 0.55)
            width: 2 + (index % 3)
            height: width
            Rectangle {
                anchors.fill: parent; radius: width / 2
                color: dust.index % 4 === 0 ? Ps5SpaceTheme.gold : Ps5SpaceTheme.ice
                opacity: 0.35
            }
            SequentialAnimation {
                loops: Animation.Infinite
                running: root.active && !AppController.reducedMotion
                NumberAnimation { target: dust; property: "y"; from: dust.y; to: dust.y - 90; duration: 2200 + (dust.index % 5) * 320; easing.type: Easing.InOutSine }
                NumberAnimation { target: dust; property: "opacity"; from: 0.15; to: 0.7; duration: 900 }
                NumberAnimation { target: dust; property: "opacity"; to: 0.05; duration: 1400 }
            }
        }
    }

    Column {
        id: emblem
        anchors.centerIn: parent
        spacing: 18
        opacity: 0
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14
            Rectangle {
                width: 54; height: 54; radius: 16
                color: "transparent"; border.color: Ps5SpaceTheme.focusStroke; border.width: 2
                Text {
                    anchors.centerIn: parent
                    text: "N"; color: Ps5SpaceTheme.focusStroke
                    font.family: Theme.displayFont; font.pixelSize: 30; font.weight: Font.Black
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "OpenNOW"; color: Ps5SpaceTheme.focusStroke
                font.family: Theme.displayFont; font.pixelSize: 40; font.weight: Font.Black
                font.letterSpacing: 1.2
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Press any button to start")
            color: Ps5SpaceTheme.textMuted
            font.family: Theme.bodyFont; font.pixelSize: 14
            opacity: timer.running ? 0.75 : 0
        }
    }

    SequentialAnimation {
        id: bloom
        NumberAnimation { target: emblem; property: "opacity"; from: 0; to: 1; duration: root.durationMs * 0.45; easing.type: Easing.OutCubic }
        NumberAnimation { target: emblem; property: "scale"; from: 0.94; to: 1; duration: root.durationMs * 0.45; easing.type: Easing.OutCubic }
    }
    Timer {
        id: timer
        interval: root.durationMs
        onTriggered: root.finish()
    }
    Keys.onPressed: event => {
        root.skip()
        event.accepted = true
    }
    TapHandler { onTapped: root.skip() }
    Connections {
        target: ControllerInput
        function onControllerActivityDetailed(device, control, value) { root.skip() }
    }
}
