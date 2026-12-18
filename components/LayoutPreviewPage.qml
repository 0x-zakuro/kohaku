import QtQuick
import Quickshell.Widgets

Item {
    id: pvPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property string page
    required property var items
    required property int selected
    required property int pvW
    required property int pvH
    required property int pvCols
    required property int scrW
    required property int scrH
    required property string wallpaperPath
    required property int lvPillW
    required property int lvPillH
    required property int lvNotchW
    required property int lvNotchH
    required property int lvBarH
    required property var isLayoutPageFn
    required property var isActiveFn

    // === Signals ===
    signal hovered(int index)
    signal activated(int index)

    anchors.centerIn: parent
    width: pvW - 24
    height: pvH - 24
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !pvPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: pvPanel.theme.dur(pvPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: pvPanel.theme.tPanel(pvPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: pvPanel.shown ? pvPanel.theme.curveEnter : pvPanel.theme.curveExit
            }
        }
    }

    // === Child Items ===
    Column {
        anchors.top: parent.top
        anchors.topMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: pvPanel.theme.pal.fg
            font.pixelSize: 13
            font.weight: Font.DemiBold
            text: ({ rounding: "Outer rounding", inner: "Inner rounding", type: "Type",
                     placement: "Placement", opacity: "Transparency",
                     length: pvPanel.theme.horiz ? "Width" : "Height",
                     thick: pvPanel.theme.horiz ? "Height" : "Width",
                     lockType: "Lock screen", wmLayout: "Window layout",
                     wmPreset: "Preset", anim: "Animation speed" })[pvPanel.page] || ""
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: pvPanel.theme.fgA(0.45)
            font.pixelSize: 10
            text: ({ rounding: "Corners of the shell", inner: "Corners of rows, cards and buttons",
                     type: "Shape of the shell", placement: "Screen edge",
                     opacity: "How much shows through", length: "Size along the edge",
                     thick: "Size away from the edge",
                     lockType: "Style of the lock screen", wmLayout: "How Umbriel arranges windows",
                     wmPreset: "Combined Kohaku & Umbriel profile", anim: "Transition speed" })[pvPanel.page] || ""
        }
    }

    Grid {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        columns: pvPanel.pvCols
        spacing: 8

        Repeater {
            model: pvPanel.isLayoutPageFn(pvPanel.page) && pvPanel.page !== "layout" ? pvPanel.items : []

            delegate: Rectangle {
                id: tile
                required property var modelData
                required property int index

                property string v: modelData.label
                property string k: pvPanel.page
                property bool sel: index === pvPanel.selected
                property bool act: pvPanel.isActiveFn(modelData)
                property bool inner: k === "inner"
                property bool big: k === "rounding" || inner || k === "opacity"

                property string pType: k === "type" ? v : pvPanel.theme.ty.name
                property string pPlace: k === "placement" ? v : pvPanel.theme.place
                property bool pHoriz: pPlace === "Top" || pPlace === "Bottom"
                property bool pBar: pType === "Bar"
                property bool pFlat: pType !== "Pill"
                property var pTy: pvPanel.theme.findByName(pvPanel.theme.types, pType)
                property int lenLv: k === "length" ? (parseInt(v) || 1)
                    : (pType === "Pill" ? pvPanel.lvPillW : pvPanel.lvNotchW)
                property int thkLv: k === "thick" ? (parseInt(v) || 1)
                    : (pType === "Pill" ? pvPanel.lvPillH : (pType === "Notch" ? pvPanel.lvNotchH : pvPanel.lvBarH))
                property int side: pHoriz ? pvPanel.scrW : pvPanel.scrH
                property real realLen: pBar ? side : Math.round(pvPanel.theme.levelPixels(pTy.len, lenLv) * side / 100)
                property real realThk: pvPanel.theme.levelPixels(pTy.thk, thkLv)
                property real zoom: k === "thick" ? 0.28 : 0.5
                property real longPx: pBar ? (pHoriz ? 104 : 70)
                    : (k === "length" ? Math.max(8, realLen / side * (pHoriz ? 104 : 70))
                                      : Math.min(realLen * zoom, pHoriz ? 96 : 62))
                property real deep: k === "length" ? 10 : Math.max(6, Math.min(realThk * zoom, pHoriz ? 64 : 90))
                property real outerR: k === "rounding" ? pvPanel.theme.findByName(pvPanel.theme.roundings, v).r : pvPanel.theme.rd.r
                property real innerR: inner ? pvPanel.theme.findByName(pvPanel.theme.roundings, v).r : pvPanel.theme.ird.r
                property real rise: 10

                width: 150
                height: 120
                radius: Math.min(pvPanel.theme.ird.r, 16)
                color: act ? pvPanel.theme.acA(0.14) : (sel ? pvPanel.theme.fgA(0.09) : pvPanel.theme.fgA(0.035))
                border.width: 1
                border.color: sel ? pvPanel.theme.pal.accent : (act ? pvPanel.theme.acA(0.45) : pvPanel.theme.fgA(0.07))
                scale: tileMouseArea.pressed ? 0.96 : 1
                z: sel ? 1 : 0
                opacity: 0
                transform: Translate { y: tile.rise }

                Component.onCompleted: enterAnim.start()

                Behavior on scale { enabled: pvPanel.opacity === 1; NumberAnimation { duration: pvPanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: pvPanel.theme.curveBounce } }
                Behavior on color { enabled: pvPanel.opacity === 1; ColorAnimation { duration: pvPanel.theme.tHover(); easing.type: Easing.OutCubic } }
                Behavior on border.color { enabled: pvPanel.opacity === 1; ColorAnimation { duration: pvPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                SequentialAnimation {
                    id: enterAnim
                    PauseAnimation { duration: pvPanel.theme.dur(60 + tile.index * 28) }
                    ParallelAnimation {
                        NumberAnimation { target: tile; property: "opacity"; to: 1; duration: pvPanel.theme.tFade(); easing.type: Easing.OutCubic }
                        NumberAnimation { target: tile; property: "rise"; to: 0; duration: pvPanel.theme.dur(300); easing.type: Easing.BezierSpline; easing.bezierCurve: pvPanel.theme.curveEnter }
                    }
                }

                // Mini desktop preview
                ClippingRectangle {
                    id: scr
                    x: 8
                    y: 8
                    width: tile.width - 16
                    height: 70
                    radius: tile.pBar ? 0 : Math.min(pvPanel.theme.ird.r, 10)
                    color: pvPanel.theme.pal.hover

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.tint(pvPanel.theme.pal.bg, pvPanel.theme.acA(0.65)) }
                            GradientStop { position: 1.0; color: Qt.tint(pvPanel.theme.pal.bg, Qt.alpha(pvPanel.theme.pal.accent2, 0.45)) }
                        }
                    }
                    Rectangle { x: 62; y: -18; width: 58; height: 58; radius: 29; color: Qt.alpha(pvPanel.theme.pal.accent2, 0.55) }
                    Rectangle { x: -16; y: 38; width: 62; height: 62; radius: 31; color: pvPanel.theme.acA(0.60) }

                    Image {
                        anchors.fill: parent
                        source: pvPanel.theme.fileUrl(pvPanel.wallpaperPath)
                        sourceSize.width: 220
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    // Mini WM layout preview (scrolling, dwindle, master, stacking)
                    Item {
                        id: wmPrev
                        visible: tile.k === "wmLayout"
                        anchors.fill: parent
                        anchors.margins: 3
                        clip: true

                        component MiniWin: Rectangle {
                            property bool focused: false
                            property bool showBar: true
                            radius: 4
                            color: focused ? Qt.alpha(pvPanel.theme.pal.bg, 0.92) : Qt.alpha(pvPanel.theme.pal.bg, 0.78)
                            border.width: 1
                            border.color: focused ? pvPanel.theme.pal.accent : pvPanel.theme.fgA(0.22)
                            clip: true

                            Rectangle {
                                visible: parent.showBar
                                width: parent.width; height: 7
                                color: parent.focused ? pvPanel.theme.acA(0.18) : pvPanel.theme.fgA(0.06)
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left; anchors.leftMargin: 3
                                    spacing: 2
                                    Rectangle { width: 2.5; height: 2.5; radius: 1.25; color: pvPanel.theme.fgA(0.45) }
                                    Rectangle { width: 2.5; height: 2.5; radius: 1.25; color: pvPanel.theme.fgA(0.30) }
                                    Rectangle { width: 2.5; height: 2.5; radius: 1.25; color: pvPanel.theme.fgA(0.30) }
                                }
                            }
                        }

                        // scrolling: ~70% center window + half-visible window on right
                        MiniWin {
                            visible: tile.v === "scrolling"
                            focused: true
                            x: Math.round(parent.width * 0.12); y: 0
                            width: Math.round(parent.width * 0.68); height: parent.height
                        }
                        MiniWin {
                            visible: tile.v === "scrolling"
                            x: Math.round(parent.width * 0.80) + 2; y: 0
                            width: Math.round(parent.width * 0.45); height: parent.height
                        }

                        // dwindle: 1 on left, 1 top-right, 2 bottom-right
                        MiniWin {
                            visible: tile.v === "dwindle"
                            focused: true
                            x: 0; y: 0; width: Math.round((parent.width - 2) * 0.5); height: parent.height
                        }
                        MiniWin {
                            visible: tile.v === "dwindle"
                            x: Math.round((parent.width - 2) * 0.5) + 2; y: 0
                            width: Math.round((parent.width - 2) * 0.5); height: Math.round((parent.height - 2) * 0.5)
                        }
                        MiniWin {
                            visible: tile.v === "dwindle"
                            x: Math.round((parent.width - 2) * 0.5) + 2; y: Math.round((parent.height - 2) * 0.5) + 2
                            width: Math.round((parent.width - 4) * 0.25); height: Math.round((parent.height - 2) * 0.5)
                        }
                        MiniWin {
                            visible: tile.v === "dwindle"
                            x: Math.round((parent.width - 2) * 0.5) + 2 + Math.round((parent.width - 4) * 0.25) + 2; y: Math.round((parent.height - 2) * 0.5) + 2
                            width: Math.round((parent.width - 4) * 0.25); height: Math.round((parent.height - 2) * 0.5)
                        }

                        // master: wider master on left, 2 stacked on right
                        MiniWin {
                            visible: tile.v === "master"
                            focused: true
                            x: 0; y: 0; width: Math.round((parent.width - 2) * 0.62); height: parent.height
                        }
                        MiniWin {
                            visible: tile.v === "master"
                            x: Math.round((parent.width - 2) * 0.62) + 2; y: 0
                            width: Math.round((parent.width - 2) * 0.38); height: Math.round((parent.height - 2) * 0.5)
                        }
                        MiniWin {
                            visible: tile.v === "master"
                            x: Math.round((parent.width - 2) * 0.62) + 2; y: Math.round((parent.height - 2) * 0.5) + 2
                            width: Math.round((parent.width - 2) * 0.38); height: Math.round((parent.height - 2) * 0.5)
                        }

                        // stacking: single tabbed window
                        MiniWin {
                            visible: tile.v === "stacking"
                            focused: true
                            showBar: false
                            x: 0; y: 0; width: parent.width; height: parent.height

                            Row {
                                width: parent.width; height: 9
                                Rectangle {
                                    width: Math.round(parent.width * 0.5); height: parent.height
                                    color: pvPanel.theme.acA(0.28)
                                }
                                Rectangle {
                                    width: Math.round(parent.width * 0.5); height: parent.height
                                    color: pvPanel.theme.fgA(0.06)
                                }
                            }
                        }
                    }

                    // Drop shadow under mini shell
                    Rectangle {
                        visible: tile.k !== "lockType" && tile.k !== "wmLayout" && !tile.pFlat
                        x: mini.x
                        y: mini.y + 2
                        width: mini.width
                        height: mini.height
                        radius: mini.r
                        color: Qt.rgba(0, 0, 0, 0.28 * mini.fill)
                        Behavior on radius { NumberAnimation { duration: pvPanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: pvPanel.theme.curveStandard } }
                    }

                    // Mini lock screen preview: Classic
                    Item {
                        anchors.fill: parent
                        visible: tile.k === "lockType" && tile.v === "Classic"

                        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.32) }

                        Text {
                            text: "12:30"
                            color: Qt.rgba(1, 1, 1, 0.92)
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            x: (parent.width - width) / 2
                            y: 8
                        }

                        Rectangle {
                            width: 13
                            height: 13
                            radius: 6.5
                            color: Qt.rgba(1, 1, 1, 0.25)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.4)
                            x: (parent.width - width) / 2
                            y: 34
                        }

                        Rectangle {
                            width: 44
                            height: 7
                            radius: 3.5
                            color: Qt.rgba(1, 1, 1, 0.26)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.35)
                            x: (parent.width - width) / 2
                            y: 51
                        }
                    }

                    // Mini lock screen previews: Zen & Prism
                    Item {
                        id: cleanPrev
                        anchors.fill: parent
                        visible: tile.k === "lockType" && (tile.v === "Zen" || tile.v === "Prism")
                        property real prevW: width
                        property real prevH: height

                        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, tile.v === "Prism" ? 0.36 : 0.32) }

                        Item {
                            anchors.fill: parent
                            visible: tile.v === "Zen"
                            Rectangle { x: 9; y: 12; width: 16; height: 1.5; color: pvPanel.theme.pal.accent }
                            Text { x: 8; y: 15; text: "12:30"; color: "white"; font.pixelSize: 15; font.weight: Font.ExtraLight }
                            Rectangle { x: 9; y: 37; width: 26; height: 2; radius: 1; color: Qt.rgba(1, 1, 1, 0.40) }
                            Rectangle {
                                x: (cleanPrev.prevW - width) / 2
                                y: cleanPrev.prevH - 15
                                width: 34; height: 7; radius: 3.5
                                color: Qt.rgba(1, 1, 1, 0.22)
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                            }
                        }

                        Item {
                            anchors.fill: parent
                            visible: tile.v === "Prism"
                            Rectangle { x: 8; y: 20; width: 2.5; height: 24; radius: 1.25; color: pvPanel.theme.pal.accent }
                            Text { x: 14; y: 22; text: "12"; color: "white"; font.pixelSize: 13; font.weight: Font.Black }
                            Text { x: 30; y: 22; text: ":30"; color: pvPanel.theme.pal.accent; font.pixelSize: 13; font.weight: Font.Black }
                            Rectangle {
                                x: cleanPrev.prevW - width - 7; y: 14; width: 36; height: 42; radius: 6
                                color: Qt.rgba(0, 0, 0, 0.45); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.24)
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 10; height: 10; radius: 5; color: Qt.rgba(1, 1, 1, 0.25); border.width: 1; border.color: pvPanel.theme.pal.accent }
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 24; width: 24; height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.24) }
                            }
                        }
                    }

                    // Mini shell preview
                    Item {
                        id: mini
                        visible: tile.k !== "lockType" && tile.k !== "wmLayout"
                        property bool flat: tile.pFlat
                        property real m: tile.pFlat ? -2 : Math.max(3, tile.pTy.gap * 0.5)
                        property real r: tile.pBar ? 0 : Math.min(tile.outerR * (tile.big ? 0.65 : 0.5), width / 2, height / 2)
                        property real fill: tile.k === "opacity" ? parseFloat(tile.v) : 1

                        width: (tile.pBar && tile.pHoriz) ? scr.width + 4 : (tile.big ? 78 : (tile.pHoriz ? tile.longPx : tile.deep))
                        height: (tile.pBar && !tile.pHoriz) ? scr.height + 4 : (tile.big ? 48 : (tile.pHoriz ? tile.deep : tile.longPx))
                        x: tile.pHoriz ? (scr.width - width) / 2 : (tile.pPlace === "Left" ? m : scr.width - width - m)
                        y: !tile.pHoriz ? (scr.height - height) / 2 : (tile.pPlace === "Top" ? m : scr.height - height - m)

                        Rectangle {
                            anchors.fill: parent
                            color: Qt.alpha(pvPanel.theme.pal.bg, mini.fill)
                            border.width: 1
                            border.color: pvPanel.theme.fgA(0.22)
                            topLeftRadius:     mini.flat && (tile.pPlace === "Top"    || tile.pPlace === "Left")  ? 0 : mini.r
                            topRightRadius:    mini.flat && (tile.pPlace === "Top"    || tile.pPlace === "Right") ? 0 : mini.r
                            bottomLeftRadius:  mini.flat && (tile.pPlace === "Bottom" || tile.pPlace === "Left")  ? 0 : mini.r
                            bottomRightRadius: mini.flat && (tile.pPlace === "Bottom" || tile.pPlace === "Right") ? 0 : mini.r
                        }

                        // Menu rows for corner & opacity pages
                        Column {
                            visible: tile.big
                            anchors.centerIn: parent
                            spacing: 5
                            Repeater {
                                model: 2
                                Rectangle {
                                    required property int index
                                    width: 62
                                    height: 15
                                    radius: Math.min(tile.innerR * 0.4, 7.5)
                                    color: index === 0 ? pvPanel.theme.acA(0.30) : pvPanel.theme.fgA(0.10)
                                    border.width: 1
                                    border.color: index === 0 ? pvPanel.theme.pal.accent : pvPanel.theme.fgA(0.08)

                                    Rectangle {
                                        x: 5
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 7; height: 7
                                        radius: Math.min(tile.innerR * 0.2, 3.5)
                                        color: index === 0 ? pvPanel.theme.pal.accent : pvPanel.theme.fgA(0.55)
                                    }
                                    Rectangle {
                                        x: 17
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: index === 0 ? 30 : 22
                                        height: 3; radius: 1.5
                                        color: pvPanel.theme.fgA(0.8)
                                    }
                                }
                            }
                        }

                        // Mini clock for shape pages
                        Text {
                            visible: !tile.big && (tile.pHoriz ? mini.width >= 28 && mini.height >= 9 : mini.width >= 13)
                            anchors.centerIn: parent
                            horizontalAlignment: Text.AlignHCenter
                            text: Qt.formatDateTime(new Date(), tile.pHoriz ? "hh:mm" : "hh\nmm")
                            color: pvPanel.theme.pal.fg
                            font.pixelSize: 8
                            font.weight: Font.ExtraBold
                        }
                    }
                }

                Text {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 10
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: tile.k === "opacity" ? Math.round((1 - parseFloat(tile.v)) * 100) + "%"
                        : (tile.k === "length" ? pvPanel.theme.levelPixels(tile.pTy.len, tile.lenLv) + "%"
                        : (tile.k === "thick" ? tile.realThk + " px" : tile.v))
                    color: tile.act ? pvPanel.theme.pal.accent : (tile.sel ? pvPanel.theme.pal.fg : pvPanel.theme.fgA(0.7))
                    font.pixelSize: 11
                    font.weight: tile.sel || tile.act ? Font.DemiBold : Font.Medium
                }

                // "In use" badge
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 3
                    width: 18
                    height: 18
                    radius: 9
                    color: pvPanel.theme.pal.accent
                    border.width: 2
                    border.color: pvPanel.theme.pal.bg
                    scale: tile.act ? 1 : 0
                    visible: scale > 0
                    Behavior on scale { NumberAnimation { duration: pvPanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: pvPanel.theme.curveBounce } }

                    ShellIcon {
                        anchors.centerIn: parent
                        size: 10
                        kind: "check"
                        iconColor: pvPanel.theme.pal.bg
                    }
                }

                MouseArea {
                    id: tileMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: pvPanel.hovered(tile.index)
                    onClicked: pvPanel.activated(tile.index)
                }
            }
        }
    }
}
