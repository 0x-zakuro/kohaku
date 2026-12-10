import QtQuick

QtObject {
    id: theme

    // === Design Tokens ===
    readonly property color danger: "#ff5c7a"
    readonly property color ok: "#5ee6a0"

    readonly property var palettes: [
        { name: "OLED Black",   bg: "#000000", fg: "#f5f5f7", accent: "#ffffff", accent2: "#a1a1aa", hover: "#161616" },
        { name: "OLED Blue",    bg: "#000000", fg: "#f2f5ff", accent: "#3b82f6", accent2: "#22d3ee", hover: "#101828" },
        { name: "OLED Violet",  bg: "#000000", fg: "#f5f3ff", accent: "#a855f7", accent2: "#ec4899", hover: "#1a1024" },
        { name: "OLED Mint",    bg: "#000000", fg: "#f0fdf9", accent: "#34d399", accent2: "#2dd4bf", hover: "#0c1a16" },
        { name: "Graphite",     bg: "#111113", fg: "#ededef", accent: "#e4e4e7", accent2: "#8b8b94", hover: "#222226" },
        { name: "Carbon Ember", bg: "#0c0c0c", fg: "#f5f1ed", accent: "#ff7a45", accent2: "#ffb347", hover: "#1f1a17" },
        { name: "Midnight",     bg: "#0a0a10", fg: "#e9eaf4", accent: "#8ab4ff", accent2: "#b794f6", hover: "#1c1c28" },
        { name: "Mocha",        bg: "#1e1e2e", fg: "#cdd6f4", accent: "#cba6f7", accent2: "#f5c2e7", hover: "#313244" },
        { name: "Rosé Pine",    bg: "#191724", fg: "#e0def4", accent: "#ebbcba", accent2: "#c4a7e7", hover: "#26233a" },
        { name: "Tokyo Night",  bg: "#1a1b26", fg: "#c0caf5", accent: "#7aa2f7", accent2: "#bb9af7", hover: "#292e42" },
        { name: "Forest",       bg: "#0e1a14", fg: "#d8f3dc", accent: "#74c69d", accent2: "#b7e4c7", hover: "#1f3a2c" },
        { name: "Aurora",       bg: "#0b1220", fg: "#e6f1ff", accent: "#5eead4", accent2: "#818cf8", hover: "#17233a" },
        { name: "Light",        bg: "#f4f4f8", fg: "#16161e", accent: "#4f6df5", accent2: "#8b5cf6", hover: "#e2e2eb" }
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
    readonly property var opacities: ["1.0", "0.9", "0.8", "0.7", "0.6", "0.5", "0.4", "0.3", "0.2", "0.1"]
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
    property string paletteName: "Midnight"
    property string roundingName: "Round"
    property string innerRoundingName: "Round"
    property string typeName: "Pill"
    property string place: "Top"
    property string opacityStr: "1.0"
    property string animSpeedName: "Normal"
    property bool snap: false

    // === Derived Theme State ===
    readonly property var pal: byName(palettes, paletteName)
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
