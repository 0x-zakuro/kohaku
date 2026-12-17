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
    MonitorCards {
        anchors.fill: parent
        theme: monPanel.theme
        monitor: monPanel.monitor
        topHeight: 120
        netHeight: Math.max(96, monPanel.height - 128)
    }
}
