import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: launcherPage

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property string page
    required property int launchW
    required property int launchRows
    required property int rowHeight
    required property real pillHeight
    required property real pillTopLeftRadius
    required property real pillTopRightRadius
    required property real pillBottomLeftRadius
    required property real pillBottomRightRadius
    required property var items
    required property int selected

    // === Signals ===
    signal hovered(int index)
    signal activated(int index)
    signal wheeled(int delta)

    anchors.fill: parent

    // === Child Items ===
    ListView {
        id: apps
        x: (parent.width - width) / 2
        y: 102
        width: Math.min(parent.width, launcherPage.launchW)
        height: launcherPage.launchRows * launcherPage.rowHeight
        clip: true
        interactive: false
        opacity: launcherPage.shown ? 1 : 0
        visible: opacity > 0
        model: (launcherPage.page === "launcher" || launcherPage.page === "clipboard" || launcherPage.page === "terminal") ? launcherPage.items : []
        currentIndex: launcherPage.selected
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

        Behavior on opacity {
            enabled: !launcherPage.snap
            SequentialAnimation {
                PauseAnimation { duration: launcherPage.theme.dur(launcherPage.shown ? 110 : 0) }
                NumberAnimation {
                    duration: launcherPage.theme.tPanel(launcherPage.shown)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: launcherPage.shown ? launcherPage.theme.curveEnter : launcherPage.theme.curveExit
                }
            }
        }

        delegate: Item {
            id: row
            required property var modelData
            required property int index

            // Vertical position inside the island, for corner insets
            property real topY: apps.y + y - apps.contentY
            property real botD: launcherPage.pillHeight - (topY + height)
            property real lIn: Math.max(launcherPage.theme.curveInset(launcherPage.pillTopLeftRadius, topY, 15),
                                        launcherPage.theme.curveInset(launcherPage.pillBottomLeftRadius, botD, 15))
            property real rIn: Math.max(launcherPage.theme.curveInset(launcherPage.pillTopRightRadius, topY, 15),
                                        launcherPage.theme.curveInset(launcherPage.pillBottomRightRadius, botD, 15))

            width: ListView.view.width
            height: launcherPage.rowHeight

            Rectangle {
                id: rowBg
                x: row.lIn
                y: 2
                width: Math.max(0, row.width - row.lIn - row.rIn)
                height: row.height - 4
                radius: launcherPage.theme.cr(height)
                color: row.index === launcherPage.selected ? launcherPage.theme.acA(0.15) : "transparent"
                border.width: 1
                border.color: row.index === launcherPage.selected ? launcherPage.theme.acA(0.55) : "transparent"
                Behavior on color { enabled: launcherPage.opacity === 1; ColorAnimation { duration: launcherPage.theme.tHover(); easing.type: Easing.OutCubic } }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    spacing: 12

                    IconImage {
                        implicitSize: 26
                        visible: row.modelData.entry !== undefined
                        source: row.modelData.entry ? Quickshell.iconPath(row.modelData.entry.icon, "application-x-executable") : ""
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, rowBg.width - 12 - 26 - 12 - 40)
                        text: row.modelData.label
                        color: launcherPage.theme.pal.fg
                        font.pixelSize: 14
                        font.weight: row.index === launcherPage.selected ? Font.DemiBold : Font.Medium
                        elide: Text.ElideRight
                    }
                }

                Text {
                    visible: row.index === launcherPage.selected
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↵"
                    color: launcherPage.theme.fgA(0.5)
                    font.pixelSize: 13
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: launcherPage.hovered(row.index)
                onClicked: launcherPage.activated(row.index)
            }
        }
    }

    MouseArea {
        anchors.fill: apps
        visible: launcherPage.shown
        acceptedButtons: Qt.NoButton
        onWheel: function(w) { launcherPage.wheeled(w.angleDelta.y) }
    }

    Text {
        visible: launcherPage.shown && launcherPage.items.length === 0
        x: 0
        y: apps.y
        width: parent.width
        height: launcherPage.rowHeight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: launcherPage.theme.fgA(0.5)
        font.pixelSize: 14
        text: launcherPage.page === "terminal" ? "No terminal history found"
            : (launcherPage.page === "clipboard" ? "Nothing in clipboard history" : "No apps found")
    }
}
