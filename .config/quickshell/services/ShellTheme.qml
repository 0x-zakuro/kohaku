import QtQuick

QtObject {
    id: theme

    // === Design Tokens ===
    readonly property color danger: "#ff5c7a"
    readonly property color ok: "#5ee6a0"

    readonly property var palettes: [
        {
            name: "OLED Mint",
            bg: "#000000", fg: "#e6fff5", accent: "#3df5b0", accent2: "#22d3ee", hover: "#1c1c1c",
            light: { name: "OLED Mint", bg: "#f4fffa", fg: "#0e1a15", accent: "#007a52", accent2: "#0e7490", hover: "#d2f0e2" }
        },
        {
            name: "Carbon Blue",
            bg: "#1d1b1d", fg: "#e1e2d5", accent: "#29a3d6", accent2: "#ffffff", hover: "#333333",
            light: { name: "Carbon Blue", bg: "#ffffff", fg: "#1d1b1d", accent: "#29a3d6", accent2: "#2d2a2e", hover: "#e6e4e8" }
        },
        {
            name: "Blood Moon",
            bg: "#000000", fg: "#ffeaea", accent: "#ff4d5a", accent2: "#ff8c61", hover: "#1c1c1c",
            light: { name: "Blood Moon", bg: "#fff5f5", fg: "#24100f", accent: "#b4121f", accent2: "#b24a1b", hover: "#f7d6d8" }
        },
        {
            name: "ADW",
            bg: "#242424", fg: "#ffffff", accent: "#3584e4", accent2: "#1b467c", hover: "#323232",
            light: { name: "ADW", bg: "#fafafa", fg: "#2e3436", accent: "#3584e4", accent2: "#2ec27e", hover: "#ebebeb" }
        },
        {
            name: "Wallpaper",
            bg: "#0a0a10", fg: "#e9eaf4", accent: "#8ab4ff", accent2: "#b794f6", hover: "#1c1c28",
            light: { name: "Wallpaper", bg: "#f4f4f8", fg: "#16161e", accent: "#4f6df5", accent2: "#8b5cf6", hover: "#e2e2eb" }
        }
    ]

    readonly property var roundings: [
        { name: "Sharp",  r: 0 },
        { name: "Subtle", r: 4 },
        { name: "Soft",   r: 8 },
        { name: "Smooth", r: 14 },
        { name: "Round",  r: 20 }
    ]

    // len = percent of screen side, thk = pixels, ew = expanded width, gap = edge distance
    readonly property var types: [
        { name: "Pill",  ew: 220, gap: 10,
          len: [5, 8, 12, 15, 18, 20, 95, 96, 97, 98],
          thk: [40, 60, 80, 100, 120, 140, 160, 180, 200, 220] },
        { name: "Notch", ew: 240, gap: 0,
          len: [5, 8, 12, 15, 18, 20, 95, 96, 97, 98],
          thk: [40, 60, 80, 100, 120, 140, 160, 180, 200, 220] },
        { name: "Bar",   ew: 260, gap: 0,
          thk: [40, 60, 80, 100, 120, 140, 160, 180, 200, 220] }
    ]

    readonly property var placements: ["Top", "Left", "Right", "Bottom"]
    readonly property var opacities: ["1.0", "0.975", "0.95", "0.9", "0.85", "0.8", "0.75", "0.7", "0.6", "0.5"]
    readonly property var lockTypes: ["Classic", "Zen", "Prism"]
    readonly property var levelOpts: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
    readonly property var animSpeeds: [
        { name: "Off",    mult: 0.0 },
        { name: "Fast",   mult: 0.4 },
        { name: "Normal", mult: 1.0 },
        { name: "Slow",   mult: 2.0 },
        { name: "Slower", mult: 4.0 }
    ]

    // === Unified Motion System ===
    readonly property var curveStandard: [0.4, 0.0, 0.2, 1, 1, 1]
    readonly property var curveEnter:    [0.16, 1, 0.3, 1, 1, 1]
    readonly property var curveExit:     [0.4, 0, 1, 1, 1, 1]
    readonly property var curveBounce:   [0.34, 1.56, 0.64, 1, 1, 1]

    // === Active Configuration Inputs ===
    property string paletteName: "OLED Mint"
    property bool lightMode: false
    property var wallpaperPalette: null
    property string roundingName: "Round"
    property string innerRoundingName: "Round"
    property string typeName: "Pill"
    property string place: "Top"
    property string opacityStr: "1.0"
    property string animSpeedName: "Normal"
    property bool snap: false

    // === Derived Theme State ===
    readonly property var basePal: (paletteName === "Wallpaper" && wallpaperPalette) ? wallpaperPalette : byName(palettes, paletteName)
    readonly property var pal: (lightMode && basePal.light) ? basePal.light : basePal
    readonly property var rd: byName(roundings, roundingName)
    readonly property var ird: byName(roundings, innerRoundingName)
    readonly property var ty: byName(types, typeName)
    readonly property real op: parseFloat(opacityStr)
    readonly property bool horiz: place === "Top" || place === "Bottom"
    readonly property bool isBar: ty.name === "Bar"
    readonly property bool isFlat: ty.name === "Bar" || ty.name === "Notch"
    readonly property int gap: ty.gap
    readonly property real animMult: byName(animSpeeds, animSpeedName).mult

    // === JS Helpers ===
    function dur(ms) { return Math.round(ms * animMult) }
    function tHover() { return dur(140) }
    function tFade()  { return dur(160) }
    function tPop()   { return dur(190) }
    function tPanel(shown) { return dur(shown ? 260 : 150) }

    function byName(list, name) {
        for (var i = 0; i < list.length; i++) {
            if (list[i].name === name) return list[i]
        }
        return list[0]
    }

    function names(list) {
        var out = []
        for (var i = 0; i < list.length; i++) out.push(list[i].name)
        return out
    }

    function lvPx(arr, lv) {
        if (!arr) return 0
        return arr[Math.max(0, Math.min(arr.length - 1, lv - 1))]
    }

    function fgA(a) { return Qt.alpha(pal.fg, a) }
    function acA(a) { return Qt.alpha(pal.accent, a) }
    function cr(h)  { return Math.min(ird.r, h / 2) }

    // How far a rounded corner (radius R) pushes content in at distance d from the edge
    function curveInset(R, d, m) {
        var r = Math.max(0, R - m)
        var dy = d - m
        if (r <= 0 || dy >= r) return m
        var e = r - Math.max(0, dy)
        return m + r - Math.sqrt(Math.max(0, r * r - e * e))
    }

    function fmtTime(sec) {
        var s = Math.max(0, Math.floor(sec))
        var m = Math.floor(s / 60)
        var r = s % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }
}
