import QtQuick

Rectangle {
    id: segTabs

    // === Properties ===
    required property var theme
    required property var tabs       // Array of { t: string, p: any, icon?: string }
    required property var current

    // === Signals ===
    signal selected(var value)

    height: 32
    width: tabRow.implicitWidth + 8
    radius: theme.cr(height)
    color: theme.fgA(0.05)
    border.width: 1
    border.color: theme.fgA(0.08)

    // === Child Items ===
    Row {
        id: tabRow
        anchors.centerIn: parent
        spacing: 0

        Repeater {
            model: segTabs.tabs

            delegate: Rectangle {
                id: tabBtn
                required property var modelData
                property bool on: segTabs.current === modelData.p

                height: 26
                width: tabContent.implicitWidth + 24
                radius: segTabs.theme.cr(height)
                color: on ? segTabs.theme.acA(0.20) : "transparent"

                Behavior on color { ColorAnimation { duration: segTabs.theme.tHover(); easing.type: Easing.OutCubic } }

                Row {
                    id: tabContent
                    anchors.centerIn: parent
                    spacing: 6

                    ShellIcon {
                        visible: tabBtn.modelData.icon !== undefined && tabBtn.modelData.icon !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        size: 14
                        kind: tabBtn.modelData.icon || ""
                        iconColor: tabBtn.on ? segTabs.theme.pal.accent : segTabs.theme.fgA(0.55)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tabBtn.modelData.t
                        color: tabBtn.on ? segTabs.theme.pal.fg : segTabs.theme.fgA(0.55)
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: segTabs.selected(tabBtn.modelData.p)
                }
            }
        }
    }
}
