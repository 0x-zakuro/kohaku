import QtQuick

Item {
    id: toastPanel

    // === Properties ===
    required property var theme
    required property bool shown
    required property int collapsedWidth
    required property int collapsedHeight
    required property string appName
    required property string summary
    required property string body
    required property bool critical

    // === Signals ===
    signal dismissed()

    anchors.centerIn: parent
    width: Math.max(500, collapsedWidth) - 28
    height: Math.max(64, collapsedHeight) - 20
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation { duration: toastPanel.theme.tFade(); easing.type: Easing.OutCubic }
    }

    // === Child Items ===
    Rectangle {
        id: toastBadge
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: toastPanel.theme.cr(height)
        color: Qt.alpha(toastPanel.critical ? toastPanel.theme.danger : toastPanel.theme.pal.accent, 0.16)
        border.width: 1
        border.color: Qt.alpha(toastPanel.critical ? toastPanel.theme.danger : toastPanel.theme.pal.accent, 0.35)

        ShellIcon {
            anchors.centerIn: parent
            size: 16
            kind: "notif"
            iconColor: toastPanel.critical ? toastPanel.theme.danger : toastPanel.theme.pal.accent
        }
    }

    Column {
        anchors.left: toastBadge.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: toastPanel.appName.toUpperCase()
            color: toastPanel.critical ? toastPanel.theme.danger : toastPanel.theme.pal.accent
            font.pixelSize: 9
            font.weight: Font.Bold
            font.letterSpacing: 1.2
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: toastPanel.summary
            color: toastPanel.theme.pal.fg
            font.pixelSize: 13
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: toastPanel.body
            color: toastPanel.theme.fgA(0.72)
            font.pixelSize: 11
            maximumLineCount: 1
            elide: Text.ElideRight
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: toastPanel.dismissed()
    }
}
