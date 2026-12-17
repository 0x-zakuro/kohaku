import QtQuick

SequentialAnimation {
    required property var theme
    required property bool shown

    PauseAnimation { duration: theme.dur(shown ? 110 : 0) }
    NumberAnimation {
        duration: theme.tPanel(shown)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: shown ? theme.curveEnter : theme.curveExit
    }
}
