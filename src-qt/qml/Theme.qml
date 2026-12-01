pragma Singleton
import QtQuick
import QtQuick.Window

QtObject {
    property bool day: false
    property string themeName: "system"
    property string accentName: "mint"

    readonly property var palette: themeName === "dusk" ? {
        bg: "#160f18", bgDeep: "#0d0810", panel: "#ad2d1d2e", panelSolid: "#241826",
        line: "#211fbea0", lineStrong: "#3dffbea0", text: "#f8ece8", text2: "#c8aeb1",
        text3: "#b39aa1", text4: "#a58d93", warm: "#ffd7a1", alert: "#ff9a86",
        violet: "#d2a5ff", success: "#a8e6b0", sky: "#ffc98f",
        ambient: "../assets/ambient.svg"
    } : themeName === "ocean" ? {
        bg: "#06131f", bgDeep: "#030d17", panel: "#ad0e283b", panelSolid: "#0b1f2e",
        line: "#1f8ccdff", lineStrong: "#3b96d6ff", text: "#e9f5ff", text2: "#a4c2d6",
        text3: "#8aabc0", text4: "#819fb3", warm: "#ffd08b", alert: "#ff9a86",
        violet: "#b9a5ff", success: "#7de3bb", sky: "#8ed6ff",
        ambient: "../assets/ambient.svg"
    } : themeName === "forest" ? {
        bg: "#081712", bgDeep: "#040e0b", panel: "#ad0f2b22", panelSolid: "#0b1d17",
        line: "#1f8ce6b4", lineStrong: "#3896f0be", text: "#eafaf1", text2: "#a4c8b6",
        text3: "#8cae9d", text4: "#84a091", warm: "#ffd08b", alert: "#ff9a86",
        violet: "#b8c9ff", success: "#8ce7b8", sky: "#86dbd0",
        ambient: "../assets/ambient.svg"
    } : day ? {
        bg: "#e9f0ef", bgDeep: "#dbe6e5", panel: "#b3ffffff", panelSolid: "#f8fcfb",
        line: "#1a1b4f4f", lineStrong: "#30176058", text: "#0d2428", text2: "#426066",
        text3: "#556c70", text4: "#596f74", warm: "#b77313", alert: "#c14e37",
        violet: "#7558be", success: "#16865d", sky: "#2179b8",
        ambient: "../assets/ambient-day.svg"
    } : {
        bg: "#070f17", bgDeep: "#050b11", panel: "#a30f1d29", panelSolid: "#0d1a25",
        line: "#1c9dd1d0", lineStrong: "#33a6e8df", text: "#e9f4f2", text2: "#a8bdc2",
        text3: "#8ba5ad", text4: "#879fa7", warm: "#ffd08b", alert: "#ff9a86",
        violet: "#c0aaff", success: "#8ce7b8", sky: "#7cc8ff",
        ambient: "../assets/ambient.svg"
    }

    readonly property color bg: palette.bg
    readonly property color bgDeep: palette.bgDeep
    readonly property color bgRaised: day ? "#f7fbfa" : "#0b1722"
    readonly property color panel: palette.panel
    readonly property color panelSolid: palette.panelSolid
    readonly property color panelStrong: day ? "#ebffffff" : "#db142533"
    readonly property color panelSoft: day ? "#09102d31" : "#090fffff"
    readonly property color line: palette.line
    readonly property color lineStrong: palette.lineStrong
    readonly property color text: palette.text
    readonly property color text2: palette.text2
    readonly property color text3: palette.text3
    readonly property color text4: palette.text4
    readonly property color warm: palette.warm
    readonly property color warmSoft: day ? "#1fb77313" : "#1fffd08b"
    readonly property color alert: palette.alert
    readonly property color alertSoft: day ? "#1fc14e37" : "#1fff9a86"
    readonly property color violet: palette.violet
    readonly property color violetSoft: day ? "#1f7558be" : "#1fc0aaff"
    readonly property color success: palette.success
    readonly property color sky: palette.sky
    readonly property color skySoft: day ? "#1f2179b8" : "#247cc8ff"

    readonly property color accent: accentName === "sky" ? (day ? "#2478bb" : "#74c0ff")
        : accentName === "violet" ? (day ? "#7558be" : "#c0aaff")
        : accentName === "amber" ? (day ? "#a16a12" : "#ffc46b")
        : accentName === "coral" ? (day ? "#bd5344" : "#ff9c8c")
        : accentName === "slate" ? (day ? "#4d6472" : "#b8c7d1")
        : (day ? "#0d9f86" : "#7deed3")
    readonly property color accentStrong: accentName === "sky" ? (day ? "#175d93" : "#a7dcff")
        : accentName === "violet" ? (day ? "#5c4299" : "#dccdff")
        : accentName === "amber" ? (day ? "#7d510d" : "#ffdaa0")
        : accentName === "coral" ? (day ? "#963f33" : "#ffc0b5")
        : accentName === "slate" ? (day ? "#344955" : "#dbe6ec")
        : (day ? "#087a68" : "#a5ffe7")
    readonly property color accentSoft: accentName === "sky" ? (day ? "#1f2478bb" : "#2474c0ff")
        : accentName === "violet" ? (day ? "#1f7558be" : "#26c0aaff")
        : accentName === "amber" ? (day ? "#1fa16a12" : "#24ffc46b")
        : accentName === "coral" ? (day ? "#1fbd5344" : "#24ff9c8c")
        : accentName === "slate" ? (day ? "#1f4d6472" : "#24b8c7d1")
        : (day ? "#1f0d9f86" : "#247deed3")

    readonly property string fontBody: "Inter"
    readonly property string fontDisplay: "Space Grotesk"
    readonly property real cssPx: 72 / (Screen.logicalPixelDensity * 25.4)
    readonly property int radiusXl: 26
    readonly property int radiusLg: 21
    readonly property int radiusMd: 15
    readonly property int radiusSm: 11
    property int titlebarHeight: 54
    property int sidebarWidth: 264
    property bool compactHeight: false
    property bool veryCompactHeight: false
    property bool stackedCards: false
    readonly property string ambientSource: Qt.resolvedUrl(palette.ambient)
}
