import QtQuick

Row {
    id: groupBar

    // === Properties ===
    required property var theme
    required property bool shown
    required property var mainItems
    required property int selected

    // === Signals ===
    signal hovered(int index)
    signal activated(int index)
    signal wheeled(int delta)

    anchors.centerIn: parent
    spacing: 4
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation { duration: groupBar.theme.tFade(); easing.type: Easing.OutCubic }
    }

    // === Child Items ===
    Repeater {
        model: groupBar.mainItems

        delegate: Rectangle {
            required property var modelData
            required property int index
            property bool sel: index === groupBar.selected

            width: 92
            height: 28
            radius: groupBar.theme.cr(height)
            color: sel ? groupBar.theme.acA(0.16) : "transparent"
            border.width: sel ? 1 : 0
            border.color: groupBar.theme.acA(0.6)

            Text {
                anchors.centerIn: parent
                text: modelData.label
                color: parent.sel ? groupBar.theme.pal.accent : groupBar.theme.fgA(0.85)
                font.pixelSize: 13
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: groupBar.hovered(parent.index)
                onClicked: groupBar.activated(parent.index)
                onWheel: function(w) { groupBar.wheeled(w.angleDelta.y < 0 ? 1 : -1) }
            }
        }
    }
}
