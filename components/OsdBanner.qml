import QtQuick

Item {
    id: osdPanel

    // === Properties ===
    required property var theme
    required property int collapsedHeight
    required property bool shown
    required property bool isLockOsd
    required property string kind
    required property string label
    required property string text
    required property real frac
    required property bool bad

    property color tint: bad ? theme.danger : theme.pal.accent
    property color tint2: bad ? theme.danger : theme.pal.accent2

    anchors.centerIn: parent
    // Fixed width so the bar does not grow along with the island's opening animation
    width: isLockOsd ? 158 : 238
    height: collapsedHeight
    visible: opacity > 0
    opacity: shown ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: osdPanel.theme.tFade()
            easing.type: Easing.BezierSpline
            easing.bezierCurve: osdPanel.theme.curveExit
        }
    }

    // === Child Items ===
    ShellIcon {
        id: osdIcon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        kind: osdPanel.kind
        iconColor: osdPanel.tint
    }

    Text {
        id: osdValue
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        horizontalAlignment: Text.AlignRight
        text: osdPanel.text
        color: osdPanel.bad ? osdPanel.theme.danger : osdPanel.theme.pal.fg
        font.pixelSize: 12
        font.weight: Font.Bold
        font.features: ({ "tnum": 1 })
    }

    Rectangle {
        anchors.left: osdIcon.right
        anchors.leftMargin: 12
        anchors.right: osdValue.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: 6
        radius: 3
        property bool isLock: osdPanel.kind === "caps" || osdPanel.kind === "num"
        color: isLock ? "transparent" : osdPanel.theme.fgA(0.12)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: parent.isLock
            text: osdPanel.label
            color: osdPanel.theme.pal.fg
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        Rectangle {
            visible: !parent.isLock && osdPanel.frac > 0 && osdPanel.kind !== "micoff"
            width: Math.max(height, parent.width * Math.min(1, osdPanel.frac))
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: osdPanel.tint }
                GradientStop { position: 1.0; color: osdPanel.tint2 }
            }
        }
    }
}
