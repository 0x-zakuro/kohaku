import QtQuick
import Quickshell

Item {
    id: shotPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int shotW
    required property int shotH

    property string shotPath: ""
    property bool penOn: true
    property color penColor: "#ff453a"
    property var strokes: []
    property var curStroke: null
    property string statusMsg: "Copied to clipboard"
    readonly property int imgImplicitWidth: shotImg.implicitWidth
    readonly property int imgImplicitHeight: shotImg.implicitHeight

    // === Signals ===
    signal opened()
    signal closed()

    anchors.centerIn: parent
    width: shotW - 28
    height: shotH - 28
    opacity: shown ? 1 : 0
    visible: opacity > 0
    focus: shown
    onVisibleChanged: if (!visible) { shotPath = ""; strokes = []; curStroke = null }

    Keys.onEscapePressed: closed()

    Behavior on opacity {
        enabled: !shotPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: shotPanel.theme.dur(shotPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: shotPanel.theme.tPanel(shotPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: shotPanel.shown ? shotPanel.theme.curveEnter : shotPanel.theme.curveExit
            }
        }
    }

    // === JS Helpers ===
    function openShot(path) {
        shotPath = path
        strokes = []
        curStroke = null
        penOn = true
        statusMsg = "Copied to clipboard"
        if (drawCanvas.visible) drawCanvas.requestPaint()
        opened()
    }

    function exportShot(saveToDisk) {
        shotCanvasWrap.grabToImage(function(res) {
            var tmp = "/tmp/island_shot_edited.png"
            res.saveToFile(tmp)
            if (saveToDisk) {
                Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/Pictures/Screenshots\"; f=\"$HOME/Pictures/Screenshots/shot_$(date +%Y-%m-%d_%H-%M-%S).png\"; cp " + tmp + " \"$f\" && wl-copy < \"$f\" && notify-send -a Capture 'Screenshot saved' \"$f\""])
                shotPanel.statusMsg = "Saved & copied"
            } else {
                Quickshell.execDetached(["sh", "-c", "wl-copy < " + tmp + " && notify-send -a Capture 'Edited screenshot copied'"])
                shotPanel.statusMsg = "Edited copy ready"
            }
        })
    }

    // === Child Items ===
    Item {
        id: shotBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 36

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                width: 56
                height: 26
                radius: Math.min(shotPanel.theme.ird.r, 8)
                color: shotPanel.penOn ? shotPanel.theme.acA(0.22) : shotPanel.theme.fgA(0.08)
                border.width: 1
                border.color: shotPanel.penOn ? shotPanel.theme.pal.accent : shotPanel.theme.fgA(0.12)

                Text {
                    anchors.centerIn: parent
                    text: "Pen"
                    color: shotPanel.penOn ? shotPanel.theme.pal.accent : shotPanel.theme.pal.fg
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shotPanel.penOn = !shotPanel.penOn
                }
            }

            Repeater {
                model: ["#ff453a", "#ffd60a", "#38bdf8", "#30d158", "#ffffff"]
                delegate: Rectangle {
                    required property string modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    radius: 8
                    color: modelData
                    border.width: shotPanel.penColor == modelData ? 2 : 1
                    border.color: shotPanel.penColor == modelData ? shotPanel.theme.pal.fg : Qt.rgba(0, 0, 0, 0.35)

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { shotPanel.penColor = modelData; shotPanel.penOn = true }
                    }
                }
            }

            Rectangle {
                visible: shotPanel.strokes.length > 0
                width: 48
                height: 26
                radius: Math.min(shotPanel.theme.ird.r, 8)
                color: undoMa.containsMouse ? shotPanel.theme.fgA(0.14) : shotPanel.theme.fgA(0.07)

                Text {
                    anchors.centerIn: parent
                    text: "Undo"
                    color: shotPanel.theme.fgA(0.85)
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: undoMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        var s = shotPanel.strokes.slice()
                        s.pop()
                        shotPanel.strokes = s
                        if (drawCanvas.visible) drawCanvas.requestPaint()
                    }
                }
            }

            Rectangle {
                visible: shotPanel.strokes.length > 0
                width: 48
                height: 26
                radius: Math.min(shotPanel.theme.ird.r, 8)
                color: clrMa.containsMouse ? shotPanel.theme.fgA(0.14) : shotPanel.theme.fgA(0.07)

                Text {
                    anchors.centerIn: parent
                    text: "Clear"
                    color: shotPanel.theme.fgA(0.85)
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: clrMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { shotPanel.strokes = []; if (drawCanvas.visible) drawCanvas.requestPaint() }
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: shotPanel.statusMsg
                color: shotPanel.theme.fgA(0.55)
                font.pixelSize: 10
                renderType: Text.NativeRendering
            }

            Rectangle {
                width: 58
                height: 26
                radius: Math.min(shotPanel.theme.ird.r, 8)
                color: copyShotMa.containsMouse ? shotPanel.theme.acA(0.28) : shotPanel.theme.acA(0.18)
                border.width: 1
                border.color: shotPanel.theme.acA(0.5)

                Text {
                    anchors.centerIn: parent
                    text: "Copy"
                    color: shotPanel.theme.pal.accent
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: copyShotMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shotPanel.exportShot(false)
                }
            }

            Rectangle {
                width: 58
                height: 26
                radius: Math.min(shotPanel.theme.ird.r, 8)
                color: saveShotMa.containsMouse ? shotPanel.theme.fgA(0.16) : shotPanel.theme.fgA(0.09)
                border.width: 1
                border.color: shotPanel.theme.fgA(0.18)

                Text {
                    anchors.centerIn: parent
                    text: "Save"
                    color: shotPanel.theme.pal.fg
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: saveShotMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shotPanel.exportShot(true)
                }
            }

            Rectangle {
                width: 26
                height: 26
                radius: Math.min(shotPanel.theme.ird.r, 8)
                color: closeShotMa.containsMouse ? Qt.alpha(shotPanel.theme.danger, 0.22) : shotPanel.theme.fgA(0.07)

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    color: closeShotMa.containsMouse ? shotPanel.theme.danger : shotPanel.theme.fgA(0.8)
                    font.pixelSize: 11
                }

                MouseArea {
                    id: closeShotMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shotPanel.closed()
                }
            }
        }
    }

    Item {
        anchors.top: shotBar.bottom
        anchors.topMargin: 8
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right

        Image {
            id: shotImg
            anchors.fill: parent
            source: shotPanel.shotPath !== "" ? "file://" + shotPanel.shotPath : ""
            fillMode: Image.PreserveAspectFit
            cache: false
            asynchronous: false
        }

        Item {
            id: shotCanvasWrap
            anchors.centerIn: shotImg
            width: shotImg.paintedWidth
            height: shotImg.paintedHeight

            Image {
                anchors.fill: parent
                source: shotImg.source
                cache: false
            }

            Canvas {
                id: drawCanvas
                anchors.fill: parent
                onVisibleChanged: if (visible) requestPaint()
                onWidthChanged: if (visible) requestPaint()
                onHeightChanged: if (visible) requestPaint()
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"
                    ctx.lineWidth = 3.5
                    var list = shotPanel.strokes.slice()
                    if (shotPanel.curStroke) list.push(shotPanel.curStroke)
                    for (var i = 0; i < list.length; i++) {
                        var st = list[i]
                        if (!st.pts || st.pts.length === 0) continue
                        ctx.strokeStyle = st.color
                        ctx.beginPath()
                        ctx.moveTo(st.pts[0].x, st.pts[0].y)
                        for (var j = 1; j < st.pts.length; j++) {
                            ctx.lineTo(st.pts[j].x, st.pts[j].y)
                        }
                        if (st.pts.length === 1) ctx.lineTo(st.pts[0].x + 0.1, st.pts[0].y)
                        ctx.stroke()
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: shotPanel.penOn
                cursorShape: shotPanel.penOn ? Qt.CrossCursor : Qt.ArrowCursor
                onPressed: function(m) {
                    shotPanel.curStroke = { color: shotPanel.penColor, pts: [{ x: m.x, y: m.y }] }
                    if (drawCanvas.visible) drawCanvas.requestPaint()
                }
                onPositionChanged: function(m) {
                    if (!pressed || !shotPanel.curStroke) return
                    var pts = shotPanel.curStroke.pts
                    if (pts.length >= 2000) return
                    var last = pts[pts.length - 1]
                    if (Math.abs(m.x - last.x) < 2 && Math.abs(m.y - last.y) < 2) return
                    pts.push({ x: m.x, y: m.y })
                    if (drawCanvas.visible) drawCanvas.requestPaint()
                }
                onReleased: {
                    if (shotPanel.curStroke) {
                        var s = shotPanel.strokes.slice()
                        s.push(shotPanel.curStroke)
                        if (s.length > 200) s = s.slice(-200)
                        shotPanel.strokes = s
                        shotPanel.curStroke = null
                        if (drawCanvas.visible) drawCanvas.requestPaint()
                    }
                }
            }
        }
    }
}
