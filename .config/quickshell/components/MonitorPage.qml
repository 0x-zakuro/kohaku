import QtQuick

Item {
    id: monPanel

    // === Properties ===
    required property var theme
    required property var monitor
    required property bool snap
    required property bool shown
    required property int monW
    required property int monH

    anchors.centerIn: parent
    width: monW - 32
    height: monH - 32
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !monPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: monPanel.theme.dur(monPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: monPanel.theme.tPanel(monPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: monPanel.shown ? monPanel.theme.curveEnter : monPanel.theme.curveExit
            }
        }
    }

    // === Child Items ===
    Row {
        id: monTop
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 120
        spacing: 8

        // CPU
        Rectangle {
            width: (parent.width - 8) / 2
            height: parent.height
            radius: monPanel.theme.ird.r
            color: monPanel.theme.fgA(0.05)
            border.width: 1
            border.color: monPanel.theme.fgA(0.08)

            Text {
                x: 14; y: 12
                text: "CPU"
                color: monPanel.theme.pal.accent
                font.pixelSize: 9
                font.weight: Font.Bold
                font.letterSpacing: 1.4
            }
            Text {
                x: 14; y: 26
                text: monPanel.monitor.cpuPct + "%"
                color: monPanel.theme.pal.fg
                font.pixelSize: 26
                font.weight: Font.Bold
            }
            Canvas {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 10
                height: 40
                property int tick: monPanel.monitor.monTick
                onTickChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: monPanel.monitor.drawSpark(getContext("2d"), width, height, monPanel.monitor.cpuHist, monPanel.theme.pal.accent, 100, false)
            }
        }

        // RAM
        Rectangle {
            width: (parent.width - 8) / 2
            height: parent.height
            radius: monPanel.theme.ird.r
            color: monPanel.theme.fgA(0.05)
            border.width: 1
            border.color: monPanel.theme.fgA(0.08)

            Text {
                x: 14; y: 12
                text: "MEMORY"
                color: monPanel.theme.pal.accent2
                font.pixelSize: 9
                font.weight: Font.Bold
                font.letterSpacing: 1.4
            }
            Text {
                x: 14; y: 26
                text: monPanel.monitor.ramPct + "%"
                color: monPanel.theme.pal.fg
                font.pixelSize: 26
                font.weight: Font.Bold
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 14
                y: 36
                text: monPanel.monitor.ramUsed.toFixed(1) + " / " + monPanel.monitor.ramTotal.toFixed(1) + " GB"
                color: monPanel.theme.fgA(0.6)
                font.pixelSize: 11
            }
            Canvas {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 10
                height: 40
                property int tick: monPanel.monitor.monTick
                onTickChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: monPanel.monitor.drawSpark(getContext("2d"), width, height, monPanel.monitor.ramHist, monPanel.theme.pal.accent2, 100, false)
            }
        }
    }

    // Network
    Rectangle {
        anchors.top: monTop.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        radius: monPanel.theme.ird.r
        color: monPanel.theme.fgA(0.05)
        border.width: 1
        border.color: monPanel.theme.fgA(0.08)

        Text {
            x: 14; y: 12
            text: "NETWORK"
            color: monPanel.theme.fgA(0.6)
            font.pixelSize: 9
            font.weight: Font.Bold
            font.letterSpacing: 1.4
        }

        Row {
            x: 14; y: 28
            spacing: 28
            Column {
                spacing: 1
                Text { text: "↓  Download"; color: monPanel.theme.fgA(0.55); font.pixelSize: 10 }
                Text { text: monPanel.monitor.fmtSpeed(monPanel.monitor.dlSpeed); color: monPanel.theme.pal.accent; font.pixelSize: 17; font.weight: Font.Bold }
            }
            Column {
                spacing: 1
                Text { text: "↑  Upload"; color: monPanel.theme.fgA(0.55); font.pixelSize: 10 }
                Text { text: monPanel.monitor.fmtSpeed(monPanel.monitor.ulSpeed); color: monPanel.theme.pal.accent2; font.pixelSize: 17; font.weight: Font.Bold }
            }
        }

        Canvas {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 10
            height: 44
            property int tick: monPanel.monitor.monTick
            onTickChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                monPanel.monitor.drawSpark(ctx, width, height, monPanel.monitor.dlHist, monPanel.theme.pal.accent, monPanel.monitor.netMax, false)
                monPanel.monitor.drawSpark(ctx, width, height, monPanel.monitor.ulHist, monPanel.theme.pal.accent2, monPanel.monitor.netMax, true)
            }
        }
    }
}
