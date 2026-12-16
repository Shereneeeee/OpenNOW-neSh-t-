pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import OpenNOW

// PS5 Space UI game library: responsive 4-6 column cover grid with luminous
// focus ring and pill-shaped store filter chips.
FocusScope {
    id: root
    objectName: "ps5SpaceLibrary"
    readonly property var games: (ShellStore.catalogGames || []).filter(game => !ShellStore.isHidden(game))
    readonly property var filters: [
        {id: "all", label: qsTr("All")},
        {id: "favorites", label: qsTr("Favorites")},
        {id: "steam", label: "Steam"},
        {id: "epic", label: "Epic"},
        {id: "ubisoft", label: "Ubisoft"},
        {id: "xbox", label: "Xbox"}
    ]
    property string filter: "all"
    property int currentIndex: 0
    readonly property int columns: Math.max(4, Math.min(6, Math.floor(grid.width / 190)))
    readonly property var filteredGames: {
        const active = root.filter
        return root.games.filter(game => {
            if (active === "all") return true
            if (active === "favorites") return ShellStore.isFavorite(game)
            const stores = ConsoleStores.stores(game).map(store => DesktopTokens.storeKey(store))
            stores.push(DesktopTokens.storeKey(ConsoleStores.primaryStore(game)))
            return stores.indexOf(active) >= 0
        })
    }

    signal gameActivated(var game)
    signal backRequested()

    anchors.fill: parent
    focus: true
    Accessible.role: Accessible.Pane
    Accessible.name: qsTr("Game Library")

    function applyFilter(value) {
        root.filter = value
        root.currentIndex = 0
        grid.currentIndex = 0
        grid.positionViewAtBeginning()
    }
    function activate() {
        if (grid.currentIndex >= 0 && grid.currentIndex < root.filteredGames.length)
            root.gameActivated(root.filteredGames[grid.currentIndex])
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Ps5SpaceTheme.voidTop }
            GradientStop { position: 0.65; color: "#0A1020" }
            GradientStop { position: 1; color: Ps5SpaceTheme.voidBottom }
        }
    }

    Item {
        id: topArea
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 28
        height: 44
        Text {
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Game Library")
            color: Ps5SpaceTheme.textHigh
            font.family: Theme.displayFont; font.pixelSize: 26; font.weight: Font.Black
        }
        Text {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            text: qsTr("%1 games").arg(root.filteredGames.length)
            color: Ps5SpaceTheme.textMuted
            font.family: Theme.bodyFont; font.pixelSize: 13
        }
    }

    // Pill-shaped filter chips
    Row {
        id: chipRow
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: topArea.bottom
        anchors.leftMargin: 28; anchors.rightMargin: 28; anchors.topMargin: 10
        spacing: 10
        Repeater {
            model: root.filters
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool selected: root.filter === modelData.id
                height: 34
                width: chipLabel.implicitWidth + 28
                radius: height / 2
                color: selected ? Ps5SpaceTheme.focusStroke : Qt.rgba(1, 1, 1, 0.08)
                border.color: selected ? Ps5SpaceTheme.focusStroke : Ps5SpaceTheme.overlayBorder
                border.width: 1
                Text {
                    id: chipLabel; anchors.centerIn: parent
                    text: chip.modelData.label
                    color: chip.selected ? Ps5SpaceTheme.pillText : Ps5SpaceTheme.textHigh
                    font.family: Theme.bodyFont; font.pixelSize: 13; font.weight: Font.DemiBold
                }
                TapHandler { onTapped: root.applyFilter(chip.modelData.id) }
                Accessible.role: Accessible.Button; Accessible.name: chipLabel.text
            }
        }
    }

    GridView {
        id: grid
        objectName: "ps5LibraryGrid"
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: chipRow.bottom; anchors.bottom: parent.bottom
        anchors.leftMargin: 28; anchors.rightMargin: 28
        anchors.topMargin: 16; anchors.bottomMargin: 70
        clip: true
        focus: true
        cellWidth: Math.floor(width / root.columns)
        cellHeight: cellWidth
        model: root.filteredGames
        currentIndex: root.currentIndex
        cacheBuffer: cellHeight * 2
        boundsBehavior: Flickable.StopAtBounds
        onCurrentIndexChanged: root.currentIndex = currentIndex
        Keys.onLeftPressed: event => { if (currentIndex > 0) currentIndex = currentIndex - 1; event.accepted = true }
        Keys.onRightPressed: event => { if (currentIndex < filteredGames.length - 1) currentIndex = currentIndex + 1; event.accepted = true }
        Keys.onUpPressed: event => { if (currentIndex - root.columns >= 0) currentIndex = currentIndex - root.columns; event.accepted = true }
        Keys.onDownPressed: event => { if (currentIndex + root.columns < filteredGames.length) currentIndex = currentIndex + root.columns; event.accepted = true }
        Keys.onReturnPressed: event => { root.activate(); event.accepted = true }
        Keys.onEnterPressed: event => { root.activate(); event.accepted = true }
        Keys.onEscapePressed: event => { root.backRequested(); event.accepted = true }
        Keys.onBacktabPressed: event => { root.backRequested(); event.accepted = true }

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool active: index === grid.currentIndex
            width: grid.cellWidth
            height: grid.cellHeight

            Item {
                anchors.fill: parent
                anchors.margins: 10
                scale: cell.active ? 1.05 : 1.0
                Behavior on scale {
                    NumberAnimation { duration: AppController.reducedMotion ? 0 : 220; easing.type: Easing.OutCubic }
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -6
                    radius: Ps5SpaceTheme.libraryRadius + 6
                    color: Ps5SpaceTheme.ice
                    opacity: cell.active ? 0.30 : 0
                }
                RoundedArtwork {
                    anchors.fill: parent
                    artwork: DesktopTokens.artworkUrl(cell.modelData, false)
                    cornerRadius: Ps5SpaceTheme.libraryRadius
                    fallbackColor: ConsoleStores.color(ConsoleStores.primaryStore(cell.modelData))
                    fallbackTitle: String(cell.modelData.title || "")
                    scrimStart: 0.45
                }
                Rectangle {
                    anchors.fill: parent
                    radius: Ps5SpaceTheme.libraryRadius
                    color: "transparent"
                    border.color: cell.active ? Ps5SpaceTheme.focusStroke : Qt.rgba(1, 1, 1, 0.08)
                    border.width: cell.active ? Ps5SpaceTheme.focusStrokeWidth : 1
                }
                Text {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.margins: 10
                    text: String(cell.modelData.title || "")
                    color: Ps5SpaceTheme.textHigh
                    elide: Text.ElideRight
                    font.family: Theme.displayFont; font.pixelSize: 13; font.weight: Font.Bold
                }
            }
            TapHandler {
                onTapped: {
                    if (cell.index === grid.currentIndex)
                        root.gameActivated(cell.modelData)
                    else
                        grid.currentIndex = cell.index
                }
                onDoubleTapped: root.gameActivated(cell.modelData)
            }
            Accessible.role: Accessible.Button
            Accessible.name: String(cell.modelData.title || "")
        }
    }

    Text {
        visible: root.filteredGames.length === 0
        anchors.centerIn: parent
        text: qsTr("No games match this filter")
        color: Ps5SpaceTheme.textMuted
        font.family: Theme.bodyFont; font.pixelSize: 15
    }

    Ps5ControllerBar {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        z: 20
    }
}
