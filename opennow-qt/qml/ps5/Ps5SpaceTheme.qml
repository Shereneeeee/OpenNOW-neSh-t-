pragma Singleton
import QtQuick

// PS5 "Space UI" design tokens. Geometry, color values, and motion timing are
// adapted from the MIT-licensed PS5ish Playnite theme (see THIRD_PARTY_NOTICES).
QtObject {
    readonly property color voidTop: "#05070D"
    readonly property color voidBottom: "#0B132B"
    readonly property color vignette: "#E005070D"
    readonly property color focusStroke: "#F4F9FF"
    readonly property color ice: "#9BD7FF"
    readonly property color gold: "#F3C77B"
    readonly property color overlayFill: "#D9101420"
    readonly property color overlayBorder: "#1FFFFFFF"
    readonly property color pillText: "#0A1020"
    readonly property color textHigh: "#FFFFFF"
    readonly property color textMuted: "#B8C4DA"

    readonly property int ribbonTileSize: 108
    readonly property int ribbonRadius: 16
    readonly property int libraryRadius: 14
    readonly property int focusStrokeWidth: 2.5
    readonly property int ribbonMotionMs: 280
    readonly property int heroFadeMs: 350
    readonly property int splashMs: 1200
    readonly property real focusScale: 1.12
    readonly property real splashDurationScale: 1.0

    readonly property var fsrModes: [
        {value: "off", label: qsTr("Off"), scale: 1.0},
        {value: "ultraQuality", label: qsTr("Ultra Quality (1.3x)"), scale: 1.3},
        {value: "quality", label: qsTr("Quality (1.5x)"), scale: 1.5},
        {value: "balanced", label: qsTr("Balanced (1.7x)"), scale: 1.7},
        {value: "performance", label: qsTr("Performance (2.0x)"), scale: 2.0}
    ]

    function fsrLabel(value) {
        const found = fsrModes.find(mode => mode.value === String(value || "off"))
        return found ? found.label : fsrModes[0].label
    }

    function storeBadge(game) {
        const store = ConsoleStores.primaryStore(game)
        return store ? ConsoleStores.label(store) : qsTr("Library")
    }

    function storeColor(game) {
        return ConsoleStores.color(ConsoleStores.primaryStore(game))
    }
}
