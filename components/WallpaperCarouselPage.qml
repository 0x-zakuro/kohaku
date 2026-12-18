import QtQuick
import Quickshell.Widgets

Item {
    id: wallCar

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property string page
    required property var filteredWalls
    required property var items
    required property int selected
    required property string searchQuery
    required property string wallDir
    required property int wallEvery

    // === Signals ===
    signal hovered(int index)
    signal activated(int index)
    signal moveSelection(int step)
    signal cycleWallTimer()

    anchors.bottom: parent.bottom
    anchors.bottomMargin: 15
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(parent.width - 30, 790)
    height: 150
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !wallCar.snap
        SequentialAnimation {
            PauseAnimation { duration: wallCar.theme.dur(wallCar.shown ? 110 : 0) }
            NumberAnimation {
                duration: wallCar.theme.tPanel(wallCar.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: wallCar.shown ? wallCar.theme.curveEnter : wallCar.theme.curveExit
            }
        }
    }

    // === Child Items ===
    ListView {
        id: walls
        width: parent.width
        height: 120
        clip: true
        orientation: ListView.Horizontal
        interactive: false
        spacing: 10
        model: (wallCar.page === "wallpaper" || wallCar.page === "avatar") ? wallCar.filteredWalls : []
        currentIndex: wallCar.selected
        onCountChanged: currentIndex = Qt.binding(() => wallCar.selected)
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - 150) / 2
        preferredHighlightEnd: (width + 150) / 2
        highlightMoveDuration: 220

        delegate: ClippingRectangle {
            id: card
            required property var modelData
            required property int index
            property bool sel: index === wallCar.selected

            width: 150
            height: 120
            radius: wallCar.theme.ird.r
            color: wallCar.theme.pal.hover
            border.width: sel ? 2.5 : 1
            border.color: sel ? wallCar.theme.pal.accent : wallCar.theme.fgA(0.10)
            opacity: sel ? 1 : 0.55
            scale: sel ? 1 : 0.92

            Behavior on opacity { NumberAnimation { duration: wallCar.theme.tFade(); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: wallCar.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: wallCar.theme.curveStandard } }

            Image {
                anchors.fill: parent
                source: wallCar.theme.fileUrl(card.modelData.path)
                sourceSize.width: 380
                sourceSize.height: 240
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: function(m) {
                    if (m.button === Qt.RightButton) wallCar.cycleWallTimer()
                    else { wallCar.hovered(card.index); wallCar.activated(card.index) }
                }
                onWheel: function(w) { wallCar.moveSelection(w.angleDelta.y < 0 ? 1 : -1) }
            }
        }
    }

    // Bottom-left: name · count
    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.right: shuffleLbl.left
        anchors.rightMargin: 16
        horizontalAlignment: Text.AlignLeft
        elide: Text.ElideRight
        color: wallCar.theme.fgA(0.85)
        font.pixelSize: 12
        font.weight: Font.DemiBold
        text: wallCar.filteredWalls.length && wallCar.items[wallCar.selected]
            ? wallCar.items[wallCar.selected].label + "   ·   " + (wallCar.selected + 1) + " / " + wallCar.items.length
            : (wallCar.searchQuery !== "" ? "No matches for \"" + wallCar.searchQuery + "\"" : "No images in " + wallCar.wallDir)
    }

    // Bottom-right: shuffle interval
    Text {
        id: shuffleLbl
        visible: wallCar.page === "wallpaper"
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        horizontalAlignment: Text.AlignRight
        color: wallCar.wallEvery > 0 ? wallCar.theme.pal.accent : wallCar.theme.fgA(0.85)
        font.pixelSize: 12
        font.weight: Font.DemiBold
        text: "Shuffle: " + (wallCar.wallEvery > 0 ? "every " + wallCar.wallEvery + " min" : "off")

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: wallCar.cycleWallTimer()
        }
    }
}
