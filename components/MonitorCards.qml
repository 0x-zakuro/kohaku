import QtQuick

Column {
    id: cards

    required property var theme
    required property var monitor
    property int topHeight: 120
    property int netHeight: 118
    property int cardSpacing: 8
    property real cardRadius: theme.ird.r
    property color cardColor: theme.fgA(0.05)
    property int statFontSize: 26
    property int topSparkHeight: 40
    property int netSparkHeight: 44

    spacing: cardSpacing

    Row {
        width: parent.width
        height: cards.topHeight
        spacing: 8

        // CPU
        Rectangle {
            width: (parent.width - 8) / 2
            height: parent.height
            radius: cards.cardRadius
            color: cards.cardColor
            border.width: 1
            border.color: cards.theme.fgA(0.08)

            Text {
                x: 14; y: 12
                text: "CPU"
                color: cards.theme.pal.accent
                font.pixelSize: 9
                font.weight: Font.Bold
                font.letterSpacing: 1.4
            }
            Text {
                x: 14; y: 24
                text: cards.monitor.cpuPct + "%"
                color: cards.theme.pal.fg
                font.pixelSize: cards.statFontSize
                font.weight: Font.Bold
            }
            Canvas {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 10
                height: cards.topSparkHeight
                property int tick: cards.monitor.sampleTick
                onTickChanged: if (visible) requestPaint()
                onWidthChanged: if (visible) requestPaint()
                onHeightChanged: if (visible) requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: cards.monitor.drawSparkline(getContext("2d"), width, height, cards.monitor.cpuHist, cards.theme.pal.accent, 100, false)
            }
        }

        // Memory
        Rectangle {
            width: (parent.width - 8) / 2
            height: parent.height
            radius: cards.cardRadius
            color: cards.cardColor
            border.width: 1
            border.color: cards.theme.fgA(0.08)

            Text {
                x: 14; y: 12
                text: "MEMORY"
                color: cards.theme.pal.accent2
                font.pixelSize: 9
                font.weight: Font.Bold
                font.letterSpacing: 1.4
            }
            Text {
                x: 14; y: 24
                text: cards.monitor.ramPct + "%"
                color: cards.theme.pal.fg
                font.pixelSize: cards.statFontSize
                font.weight: Font.Bold
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 12
                y: 33
                text: cards.monitor.ramUsed.toFixed(1) + " / " + cards.monitor.ramTotal.toFixed(1) + " GB"
                color: cards.theme.fgA(0.6)
                font.pixelSize: 10
            }
            Canvas {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 10
                height: cards.topSparkHeight
                property int tick: cards.monitor.sampleTick
                onTickChanged: if (visible) requestPaint()
                onWidthChanged: if (visible) requestPaint()
                onHeightChanged: if (visible) requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: cards.monitor.drawSparkline(getContext("2d"), width, height, cards.monitor.ramHist, cards.theme.pal.accent2, 100, false)
            }
        }
    }

    // Network
    Rectangle {
        width: parent.width
        height: cards.netHeight
        radius: cards.cardRadius
        color: cards.cardColor
        border.width: 1
        border.color: cards.theme.fgA(0.08)

        Text {
            x: 14; y: 12
            text: "NETWORK"
            color: cards.theme.fgA(0.6)
            font.pixelSize: 9
            font.weight: Font.Bold
            font.letterSpacing: 1.4
        }

        Row {
            x: 14; y: 26
            spacing: 24
            Row {
                spacing: 6
                Text { anchors.verticalCenter: parent.verticalCenter; text: "↓"; color: cards.theme.pal.accent; font.pixelSize: 12; font.weight: Font.Bold }
                Text { anchors.verticalCenter: parent.verticalCenter; text: cards.monitor.formatSpeed(cards.monitor.dlSpeed); color: cards.theme.pal.accent; font.pixelSize: 15; font.weight: Font.Bold }
            }
            Row {
                spacing: 6
                Text { anchors.verticalCenter: parent.verticalCenter; text: "↑"; color: cards.theme.pal.accent2; font.pixelSize: 12; font.weight: Font.Bold }
                Text { anchors.verticalCenter: parent.verticalCenter; text: cards.monitor.formatSpeed(cards.monitor.ulSpeed); color: cards.theme.pal.accent2; font.pixelSize: 15; font.weight: Font.Bold }
            }
        }

        Canvas {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 10
            height: cards.netSparkHeight
            property int tick: cards.monitor.sampleTick
            onTickChanged: if (visible) requestPaint()
            onWidthChanged: if (visible) requestPaint()
            onHeightChanged: if (visible) requestPaint()
            onVisibleChanged: if (visible) requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                cards.monitor.drawSparkline(ctx, width, height, cards.monitor.dlHist, cards.theme.pal.accent, cards.monitor.netMax, false)
                cards.monitor.drawSparkline(ctx, width, height, cards.monitor.ulHist, cards.theme.pal.accent2, cards.monitor.netMax, true)
            }
        }
    }
}
