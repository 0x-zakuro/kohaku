import QtQuick

Item {
    id: powerMenu

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int selected
    required property string uptimeText

    // === Signals ===
    signal hovered(int index)
    signal triggered(string act)

    readonly property var actions: [
        { label: "Suspend",   act: "suspend",  icon: "suspend", danger: false },
        { label: "Log Out",   act: "logout",   icon: "logout",  danger: false },
        { label: "Lock",      act: "lock",     icon: "lock",    danger: false },
        { label: "Reboot",    act: "reboot",   icon: "reboot",  danger: true  },
        { label: "Power Off", act: "poweroff", icon: "pwr",     danger: true  }
    ]

    anchors.centerIn: parent
    width: 380
    height: 128
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !powerMenu.snap
        NumberAnimation { duration: powerMenu.theme.tFade(); easing.type: Easing.OutCubic }
    }

    Column {
        anchors.centerIn: parent
        spacing: 10

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: powerMenu.uptimeText !== "" ? ("Up " + powerMenu.uptimeText) : "Session"
            color: powerMenu.theme.fgA(0.55)
            font.pixelSize: 11
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14

            Repeater {
                model: powerMenu.actions
                delegate: Rectangle {
                    id: actionButton
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === powerMenu.selected
                    readonly property bool isHover: actionButtonMouseArea.containsMouse

                    width: 42
                    height: 42
                    radius: powerMenu.theme.cr(height)
                    color: isSel
                        ? (modelData.danger ? powerMenu.theme.danger : powerMenu.theme.pal.accent)
                        : (isHover ? powerMenu.theme.fgA(0.16) : powerMenu.theme.fgA(0.08))

                    Behavior on color { enabled: powerMenu.visible; ColorAnimation { duration: powerMenu.theme.tHover(); easing.type: Easing.OutCubic } }

                    ShellIcon {
                        anchors.centerIn: parent
                        size: 16
                        kind: actionButton.modelData.icon
                        iconColor: actionButton.isSel
                            ? powerMenu.theme.pal.bg
                            : (actionButton.modelData.danger && actionButton.isHover ? powerMenu.theme.danger : powerMenu.theme.fgA(0.85))
                    }

                    MouseArea {
                        id: actionButtonMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: powerMenu.hovered(actionButton.index)
                        onClicked: powerMenu.triggered(actionButton.modelData.act)
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            property int safeIdx: Math.max(0, Math.min(powerMenu.actions.length - 1, powerMenu.selected))
            text: powerMenu.actions[safeIdx].label
            color: powerMenu.actions[safeIdx].danger ? powerMenu.theme.danger : powerMenu.theme.pal.fg
            font.pixelSize: 12
            font.weight: Font.DemiBold
            renderType: Text.NativeRendering
        }
    }
}
