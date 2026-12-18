import QtQuick
import Quickshell

QtObject {
    id: theme

    // === Design Tokens ===
    readonly property color danger: "#ff5c7a"
    readonly property color ok: "#5ee6a0"

    property var palettes: [
        {
            name: "dreamy",
            bg: "#15141b", fg: "#edecee", accent: "#a277ff", accent2: "#61ffca", hover: "#29263c",
            light: { name: "dreamy", bg: "#f7f7fb", fg: "#15141b", accent: "#7c4dff", accent2: "#00897b", hover: "#e6e4f0" }
        }
    ]

    readonly property var roundings: [
        { name: "Sharp",  r: 0 },
        { name: "Subtle", r: 4 },
        { name: "Soft",   r: 8 },
        { name: "Smooth", r: 14 },
        { name: "Round",  r: 20 }
    ]

    // len = percent of screen side, thk = pixels, gap = edge distance
    readonly property var types: [
        { name: "Pill",  gap: 10,
          len: [5, 8, 12, 15, 18, 20, 95, 96, 97, 98],
          thk: [40, 60, 80, 100, 120, 140, 160, 180, 200, 220] },
        { name: "Notch", gap: 0,
          len: [5, 8, 12, 15, 18, 20, 95, 96, 97, 98],
          thk: [40, 60, 80, 100, 120, 140, 160, 180, 200, 220] },
        { name: "Bar",   gap: 0,
          thk: [40, 60, 80, 100, 120, 140, 160, 180, 200, 220] }
    ]

    readonly property var placements: ["Top", "Left", "Right", "Bottom"]
    readonly property var opacities: ["1.0", "0.975", "0.95", "0.9", "0.85", "0.8", "0.75", "0.7", "0.6", "0.5"]
    readonly property var lockTypes: ["Classic", "Zen", "Prism", "Island"]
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
    property string paletteName: "dreamy"
    property bool lightMode: false
    property string roundingName: "Round"
    property string innerRoundingName: "Round"
    property string typeName: "Pill"
    property string place: "Top"
    property string opacityStr: "1.0"
    property string animSpeedName: "Normal"

    // === Derived Theme State ===
    readonly property var basePal: findByName(palettes, paletteName)
    readonly property var pal: (lightMode && basePal.light) ? basePal.light : basePal
    readonly property var rd: findByName(roundings, roundingName)
    readonly property var ird: findByName(roundings, innerRoundingName)
    readonly property var ty: findByName(types, typeName)
    readonly property real op: parseFloat(opacityStr)
    readonly property bool horiz: place === "Top" || place === "Bottom"
    readonly property bool isBar: ty.name === "Bar"
    readonly property bool isFlat: ty.name === "Bar" || ty.name === "Notch"
    readonly property int gap: ty.gap
    readonly property real animMult: findByName(animSpeeds, animSpeedName).mult

    // === JS Helpers ===
    function dur(ms) { return Math.round(ms * animMult) }
    function tHover() { return dur(140) }
    function tFade()  { return dur(160) }
    function tPop()   { return dur(190) }
    // Panels open slower than they close so exits feel snappy while entrances stay smooth
    function tPanel(shown) { return dur(shown ? 260 : 150) }

    function findByName(list, name) {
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

    function levelPixels(arr, level) {
        if (!arr) return 0
        return arr[Math.max(0, Math.min(arr.length - 1, level - 1))]
    }

    function fgA(a) { return Qt.alpha(pal.fg, a) }
    function acA(a) { return Qt.alpha(pal.accent, a) }
    function cr(h)  { return Math.min(ird.r, h / 2) }

    // Computes horizontal inset needed at vertical distance from a rounded corner so content clears the arc
    function curveInset(radius, distance, margin) {
        var innerRadius = Math.max(0, radius - margin)
        var offset = distance - margin
        if (innerRadius <= 0 || offset >= innerRadius) return margin
        var edgeDelta = innerRadius - Math.max(0, offset)
        return margin + innerRadius - Math.sqrt(Math.max(0, innerRadius * innerRadius - edgeDelta * edgeDelta))
    }

    function fmtTime(sec) {
        var totalSeconds = Math.max(0, Math.floor(sec))
        var minutes = Math.floor(totalSeconds / 60)
        var remainder = totalSeconds % 60
        return minutes + ":" + (remainder < 10 ? "0" : "") + remainder
    }

    function fileUrl(path) {
        if (!path || path === "") return ""
        var resolved = String(path).replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
        return "file://" + resolved.split("/").map(encodeURIComponent).join("/")
    }
}
