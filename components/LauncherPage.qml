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
    property int clipThumbsReady: 0
    required property int selected
    property int hoveredRowIndex: -1
    readonly property var previewItem: (shown && page === "clipboard" && hoveredRowIndex >= 0 && hoveredRowIndex < items.length && items[hoveredRowIndex] && items[hoveredRowIndex].isImage === true)
        ? items[hoveredRowIndex]
        : null

    onShownChanged: if (!shown) hoveredRowIndex = -1
    onPageChanged: hoveredRowIndex = -1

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
                        visible: row.modelData && row.modelData.entry !== undefined
                        source: (row.modelData && row.modelData.entry) ? Quickshell.iconPath(row.modelData.entry.icon, "application-x-executable") : ""
                    }
                    ClippingRectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        radius: Math.min(launcherPage.theme.ird.r, 6)
                        color: launcherPage.theme.fgA(0.08)
                        visible: row.modelData && row.modelData.isImage === true

                        Image {
                            anchors.fill: parent
                            source: (row.modelData && row.modelData.isImage && row.modelData.thumbPath && launcherPage.clipThumbsReady > 0)
                                ? launcherPage.theme.fileUrl(row.modelData.thumbPath)
                                : ""
                            sourceSize.width: 96
                            sourceSize.height: 96
                            asynchronous: true
                            cache: false
                            fillMode: Image.PreserveAspectCrop
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, rowBg.width - 12 - ((row.modelData && row.modelData.isImage === true) ? 40 : (row.modelData && row.modelData.entry !== undefined ? 38 : 0)) - 40)
                        text: (row.modelData && row.modelData.label) ? row.modelData.label : ""
                        color: launcherPage.theme.pal.fg
                        font.pixelSize: 14
                        font.weight: row.index === launcherPage.selected ? Font.DemiBold : Font.Medium
                        wrapMode: Text.NoWrap
                        maximumLineCount: 1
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
                onEntered: launcherPage.hoveredRowIndex = row.index
                onExited: if (launcherPage.hoveredRowIndex === row.index) launcherPage.hoveredRowIndex = -1
                // Ignore synthetic hover moves caused by wheel scrolling rows under a stationary cursor.
                onPositionChanged: function(mouse) {
                    if (wheelCooldown.running) return
                    var pt = mapToItem(apps, mouse.x, mouse.y)
                    if (Math.abs(pt.x - wheelCooldown.lastX) < 3 && Math.abs(pt.y - wheelCooldown.lastY) < 3) return
                    wheelCooldown.lastX = pt.x
                    wheelCooldown.lastY = pt.y
                    launcherPage.hovered(row.index)
                }
                onClicked: launcherPage.activated(row.index)
            }
        }
    }

    Timer {
        id: wheelCooldown
        interval: 500
        repeat: false
        property real lastX: -1
        property real lastY: -1
    }

    MouseArea {
        anchors.fill: apps
        visible: launcherPage.shown
        acceptedButtons: Qt.NoButton
        onWheel: function(w) {
            wheelCooldown.lastX = w.x
            wheelCooldown.lastY = w.y
            wheelCooldown.restart()
            launcherPage.wheeled(w.angleDelta.y)
        }
    }

    // Larger hover preview for clipboard image entries, placed above/below the hovered row inside apps bounds.
    Rectangle {
        id: clipPreviewCard
        z: 10
        visible: opacity > 0
        opacity: (launcherPage.previewItem !== null && launcherPage.clipThumbsReady > 0) ? 1 : 0
        width: Math.min(430, apps.width - 20)
        height: Math.min(248, Math.max(160, apps.height - launcherPage.rowHeight - 16))
        x: apps.x + 10
        y: {
            var rowY = apps.y + launcherPage.hoveredRowIndex * launcherPage.rowHeight - apps.contentY
            var belowY = rowY + launcherPage.rowHeight + 6
            if (belowY + height <= apps.y + apps.height) return belowY
            return Math.max(apps.y + 6, rowY - height - 6)
        }
        radius: launcherPage.theme.ird.r
        color: launcherPage.theme.pal.bg
        border.width: 1
        border.color: launcherPage.theme.acA(0.45)

        Behavior on opacity { NumberAnimation { duration: launcherPage.theme.tHover(); easing.type: Easing.OutCubic } }

        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: Math.max(4, launcherPage.theme.ird.r - 3)
            color: launcherPage.theme.fgA(0.05)

            Image {
                anchors.fill: parent
                source: (launcherPage.previewItem !== null && launcherPage.clipThumbsReady > 0)
                    ? ("file://" + launcherPage.previewItem.thumbPath)
                    : ""
                sourceSize.width: 900
                sourceSize.height: 640
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectFit
            }
        }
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
