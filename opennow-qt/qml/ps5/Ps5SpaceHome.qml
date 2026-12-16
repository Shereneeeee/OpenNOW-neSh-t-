pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import OpenNOW

// PS5 Space UI home hub: top header, top-left game ribbon with anchored title,
// full-bleed crossfading hero artwork, and lower-left hero action cluster.
FocusScope {
    id: root
    objectName: "ps5SpaceHome"
    readonly property var settings: ShellStore.settings || ({})
    readonly property var games: (ShellStore.catalogGames || []).filter(game => !ShellStore.isHidden(game))
    readonly property var currentGame: games.length
        ? games[Math.max(0, Math.min(root.currentIndex, games.length - 1))] : null
    readonly property string heroArt: root.currentGame ? DesktopTokens.artworkUrl(root.currentGame, true) : ""
    readonly property string regionText: String(settings.region || "") !== ""
        ? String(settings.region) : qsTr("Auto")
    readonly property string lastPlayedText: root.currentGame && root.currentGame.lastPlayed
        ? String(root.currentGame.lastPlayed).slice(0, 10) : qsTr("Never")
    readonly property string tierText: String((ShellStore.subscription
        && (ShellStore.subscription.tierName || ShellStore.subscription.membershipTier)) || qsTr("GeForce NOW"))
    readonly property string clockText: Qt.formatDateTime(new Date(root.nowMs), "HH:mm")

    property int currentIndex: 0
    property string tab: "games"
    property bool settingsOpen: false
    property double nowMs: Date.now()
    property string heroShown: ""
    property string heroPending: ""

    signal playRequested(var game)
    signal optionsRequested(var game)
    signal searchRequested()
    signal settingsRequested()
    signal mediaRequested()
    signal libraryRequested()
    signal fullSettingsRequested()

    anchors.fill: parent
    focus: true
    Accessible.role: Accessible.Pane
    Accessible.name: qsTr("PS5 Space Home")

    onGamesChanged: {
        if (root.currentIndex >= root.games.length)
            root.currentIndex = Math.max(0, root.games.length - 1)
    }
    onHeroArtChanged: {
        if (root.heroArt === "")
            return
        if (root.heroShown === "") {
            root.heroShown = root.heroArt
            return
        }
        root.heroPending = root.heroArt
        heroFade.restart()
    }
    function commitHero() {
        root.heroShown = root.heroPending
        heroFront.opacity = 0
    }
    function moveSelection(delta) {
        if (root.games.length === 0)
            return
        root.currentIndex = Math.max(0, Math.min(root.games.length - 1, root.currentIndex + delta))
    }
    function selectIndex(index) {
        if (index < 0 || index >= root.games.length)
            return
        root.currentIndex = index
    }
    function activate() {
        if (root.currentGame)
            root.playRequested(root.currentGame)
    }

    Component.onCompleted: {
        if (root.heroArt !== "") root.heroShown = root.heroArt
    }

    // Full-bleed dynamic hero with 350 ms opacity crossfade (port of PS5ish's intro timing).
    Image {
        id: heroBack
        anchors.fill: parent
        source: root.heroShown
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: 0.82
    }
    Image {
        id: heroFront
        anchors.fill: parent
        source: root.heroPending
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: 0
    }
    SequentialAnimation {
        id: heroFade
        OpacityAnimator { target: heroFront; property: "opacity"; from: 0; to: 1; duration: root.settings.ps5ReducedMotion ? 0 : Ps5SpaceTheme.heroFadeMs }
        ScriptAction { script: root.commitHero() }
    }
    // Multi-stop dark vignette: deep at bottom-left, transparent toward top-right.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.55; color: "#6605070D" }
            GradientStop { position: 1.0; color: Ps5SpaceTheme.vignette }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#B305070D" }
            GradientStop { position: 0.55; color: "#4005070D" }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // Top header bar.
    Item {
        id: header
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        height: 64
        anchors.margins: 24
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 26
            Repeater {
                model: [{id: "games", label: qsTr("Games")}, {id: "media", label: qsTr("Media")}]
                Rectangle {
                    id: tabItem
                    required property var modelData
                    readonly property bool selected: root.tab === tabItem.modelData.id
                    height: 36
                    width: tabText.implicitWidth + 8
                    radius: 0
                    color: "transparent"
                    Text {
                        id: tabText; anchors.centerIn: parent
                        text: tabItem.modelData.label
                        color: tabItem.selected ? Ps5SpaceTheme.textHigh : Ps5SpaceTheme.textMuted
                        font.family: Theme.displayFont; font.pixelSize: 17
                        font.weight: tabItem.selected ? Font.Black : Font.DemiBold
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom; width: parent.width; height: 2.5; radius: 1
                        color: Ps5SpaceTheme.focusStroke
                        visible: tabItem.selected
                    }
                    TapHandler { onTapped: { root.tab = tabItem.modelData.id; if (root.tab === "media") root.mediaRequested() } }
                }
            }
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            // Search trigger
            Rectangle {
                width: 120; height: 34; radius: 17
                color: Ps5SpaceTheme.overlayFill; border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Text { anchors.centerIn: parent; text: qsTr("Search"); color: Ps5SpaceTheme.textMuted; font.family: Theme.bodyFont; font.pixelSize: 12 }
                TapHandler { onTapped: root.searchRequested() }
                Accessible.role: Accessible.Button; Accessible.name: qsTr("Search")
            }
            // Settings gear
            Rectangle {
                width: 34; height: 34; radius: 17
                color: settingsHover.hovered ? Qt.rgba(1, 1, 1, 0.14) : Ps5SpaceTheme.overlayFill
                border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Text { anchors.centerIn: parent; text: "⚙"; color: Ps5SpaceTheme.textHigh; font.pixelSize: 16 }
                HoverHandler { id: settingsHover }
                TapHandler { onTapped: { root.settingsOpen = true; root.settingsRequested() } }
                Accessible.role: Accessible.Button; Accessible.name: qsTr("Settings")
            }
            // Latency badge
            Rectangle {
                width: latencyRow.implicitWidth + 20; height: 34; radius: 17
                color: Ps5SpaceTheme.overlayFill; border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Row {
                    id: latencyRow; anchors.centerIn: parent; spacing: 6
                    Rectangle { width: 7; height: 7; radius: 4; color: "#56E6A5"; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (ShellStore.streamer && Number(ShellStore.streamer.roundTripTimeMs || ShellStore.streamer.rttMs) > 0)
                            ? Math.round(Number(ShellStore.streamer.roundTripTimeMs || ShellStore.streamer.rttMs)) + " ms"
                            : qsTr("Online")
                        color: Ps5SpaceTheme.textMuted; font.family: Theme.monoFont; font.pixelSize: 11
                    }
                }
            }
            // User avatar + GeForce NOW tier pill
            Rectangle {
                height: 34; radius: 17; width: userRow.implicitWidth + 14
                color: Ps5SpaceTheme.overlayFill; border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Row {
                    id: userRow; anchors.centerIn: parent; spacing: 8
                    Rectangle {
                        width: 24; height: 24; radius: 12; color: ConsoleStores.color("steam")
                        Text {
                            anchors.centerIn: parent
                            text: ShellStore.signedIn ? "N" : "?"
                            color: "white"; font.family: Theme.displayFont; font.pixelSize: 12; font.weight: Font.Black
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.tierText
                        color: Ps5SpaceTheme.textHigh; font.family: Theme.bodyFont; font.pixelSize: 11; font.weight: Font.DemiBold
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.clockText
                color: Ps5SpaceTheme.textHigh
                font.family: Theme.monoFont; font.pixelSize: 13
            }
        }
    }

    // Top-left horizontal game ribbon.
    ListView {
        id: ribbon
        objectName: "ps5GameRibbon"
        anchors.left: parent.left; anchors.top: header.bottom
        anchors.leftMargin: 48; anchors.topMargin: 34
        width: parent.width - 96
        height: Ps5SpaceTheme.ribbonTileSize * 1.5
        spacing: 16
        orientation: ListView.Horizontal
        clip: false
        focus: true
        model: root.games
        currentIndex: root.currentIndex
        onMovementEnded: {
            if (contentX < 0) positionViewAtBeginning()
        }
        Keys.onLeftPressed: event => { root.moveSelection(-1); event.accepted = true }
        Keys.onRightPressed: event => { root.moveSelection(1); event.accepted = true }
        Keys.onReturnPressed: event => { root.activate(); event.accepted = true }
        Keys.onEnterPressed: event => { root.activate(); event.accepted = true }
        Keys.onUpPressed: event => { root.moveSelection(-1); event.accepted = true }
        Keys.onDownPressed: event => { root.moveSelection(1); event.accepted = true }

        delegate: Item {
            id: tile
            required property var modelData
            required property int index
            readonly property bool active: index === root.currentIndex
            readonly property bool isLibraryEntry: index === root.games.length - 1 && root.games.length > 0
            width: Ps5SpaceTheme.ribbonTileSize
            height: Ps5SpaceTheme.ribbonTileSize
            z: active ? 6 : 1
            scale: active ? Ps5SpaceTheme.focusScale : 1.0
            Behavior on scale {
                NumberAnimation { duration: AppController.reducedMotion ? 0 : Ps5SpaceTheme.ribbonMotionMs; easing.type: Easing.OutCubic }
            }

            function openTile() {
                if (tile.isLibraryEntry)
                    root.libraryRequested()
                else {
                    root.selectIndex(tile.index)
                    root.activate()
                }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: -5
                radius: Ps5SpaceTheme.ribbonRadius + 5
                color: Ps5SpaceTheme.ice
                opacity: tile.active ? 0.28 : 0
                Behavior on opacity { NumberAnimation { duration: Ps5SpaceTheme.heroFadeMs; easing.type: Easing.OutCubic } }
            }
            RoundedArtwork {
                anchors.fill: parent
                artwork: DesktopTokens.artworkUrl(tile.modelData, false)
                cornerRadius: Ps5SpaceTheme.ribbonRadius
                fallbackColor: ConsoleStores.color(ConsoleStores.primaryStore(tile.modelData))
                fallbackTitle: tile.isLibraryEntry ? qsTr("Library") : String(tile.modelData.title || "")
                scrimStart: 0.35
            }
            Rectangle {
                anchors.fill: parent
                radius: Ps5SpaceTheme.ribbonRadius
                color: "transparent"
                border.color: tile.active ? Ps5SpaceTheme.focusStroke : Qt.rgba(1, 1, 1, 0.10)
                border.width: tile.active ? Ps5SpaceTheme.focusStrokeWidth : 1
                Behavior on border.width { NumberAnimation { duration: 160 } }
            }
            Text {
                visible: tile.active
                x: tile.width + 20
                y: -6
                width: 420
                text: tile.isLibraryEntry ? qsTr("Game Library") : String(tile.modelData.title || "")
                color: Ps5SpaceTheme.textHigh
                elide: Text.ElideRight
                font.family: Theme.displayFont; font.pixelSize: 20; font.weight: Font.Black
                style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.35)
            }
            TapHandler {
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: {
                    if (tile.active) tile.openTile()
                    else root.selectIndex(tile.index)
                }
                onLongPressed: tile.openTile()
            }
            Accessible.role: Accessible.Button
            Accessible.name: tile.isLibraryEntry ? qsTr("Game Library") : String(tile.modelData.title || "")
        }
    }

    // Lower-left hero action cluster.
    Column {
        id: heroCluster
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 52
        anchors.bottomMargin: 56
        width: Math.min(620, parent.width * 0.5)
        spacing: 14

        Text {
            width: parent.width
            text: root.currentGame ? String(root.currentGame.title || "") : qsTr("Your library")
            color: Ps5SpaceTheme.textHigh
            elide: Text.ElideRight
            font.family: Theme.displayFont; font.pixelSize: 40; font.weight: Font.Black
        }
        Rectangle {
            height: 24; radius: 12
            width: badgeText.implicitWidth + 20
            color: Qt.rgba(0, 0, 0, 0.45)
            border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
            Text {
                id: badgeText; anchors.centerIn: parent
                text: root.currentGame ? Ps5SpaceTheme.storeBadge(root.currentGame) : qsTr("Library")
                color: Ps5SpaceTheme.ice
                font.family: Theme.monoFont; font.pixelSize: 11; font.weight: Font.Bold
            }
        }
        Row {
            spacing: 14
            // PS5 pill-shaped Play button
            Rectangle {
                id: playButton
                height: 48
                width: 156
                radius: height / 2
                color: Ps5SpaceTheme.focusStroke
                border.color: Ps5SpaceTheme.ice; border.width: 1
                scale: playPulse.running ? 1.03 : 1.0
                Row {
                    anchors.centerIn: parent; spacing: 8
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "▶"; color: Ps5SpaceTheme.pillText; font.pixelSize: 13 }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Play")
                        color: Ps5SpaceTheme.pillText
                        font.family: Theme.displayFont; font.pixelSize: 17; font.weight: Font.Black
                    }
                }
                SequentialAnimation {
                    id: playPulse
                    loops: Animation.Infinite
                    running: playButton.visible && root.settings.ps5PlayPulse !== false
                    NumberAnimation { target: playButton; property: "scale"; to: 1.035; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { target: playButton; property: "scale"; to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                }
                TapHandler { onTapped: root.activate() }
                Accessible.role: Accessible.Button; Accessible.name: qsTr("Play")
            }
            // Circular secondary "..." options button
            Rectangle {
                width: 48; height: 48; radius: 24
                color: Ps5SpaceTheme.overlayFill; border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Text { anchors.centerIn: parent; text: "···"; color: Ps5SpaceTheme.textHigh; font.pixelSize: 18; font.weight: Font.Black }
                TapHandler { onTapped: if (root.currentGame) root.optionsRequested(root.currentGame) }
                Accessible.role: Accessible.Button; Accessible.name: qsTr("More options")
            }
        }
        Row {
            spacing: 12
            Rectangle {
                height: 44; radius: 10; width: 168
                color: Qt.rgba(0, 0, 0, 0.42); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Column {
                    anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Text { text: qsTr("Last Played"); color: Ps5SpaceTheme.textMuted; font.family: Theme.bodyFont; font.pixelSize: 10 }
                    Text { text: root.lastPlayedText; color: Ps5SpaceTheme.textHigh; font.family: Theme.bodyFont; font.pixelSize: 12; font.weight: Font.DemiBold }
                }
            }
            Rectangle {
                height: 44; radius: 10; width: 168
                color: Qt.rgba(0, 0, 0, 0.42); border.color: Ps5SpaceTheme.overlayBorder; border.width: 1
                Column {
                    anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Text { text: qsTr("Server Region"); color: Ps5SpaceTheme.textMuted; font.family: Theme.bodyFont; font.pixelSize: 10 }
                    Text { text: root.regionText; color: Ps5SpaceTheme.textHigh; font.family: Theme.bodyFont; font.pixelSize: 12; font.weight: Font.DemiBold }
                }
            }
        }
    }

    Loader {
        id: settingsLoader
        active: root.settingsOpen
        anchors.fill: parent
        sourceComponent: settingsPanelComponent
    }
    Component {
        id: settingsPanelComponent
        Ps5SpaceSettings {
            onClosed: root.settingsOpen = false
            onFullSettingsRequested: { root.settingsOpen = false; root.fullSettingsRequested() }
        }
    }

    Ps5ControllerBar {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        z: 20
    }

    Timer {
        interval: 1000; repeat: true; running: root.visible
        onTriggered: root.nowMs = Date.now()
    }
}
