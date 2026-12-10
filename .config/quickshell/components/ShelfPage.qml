import QtQuick
import Quickshell

Item {
    id: shelfPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int shelfW
    required property int shelfH
    required property string page
    required property var shelf
    required property string shelfMsg
    required property bool containsDrag
    required property var baseNameFn
    required property var extOfFn
    required property var isImgFn

    // === Signals ===
    signal stepToPage(string pg)
    signal pasteRequested()
    signal pickRequested()
    signal clearRequested()
    signal removeRequested(int index)

    anchors.centerIn: parent
    width: shelfW - 32
    height: shelfH - 32
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !shelfPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: shelfPanel.theme.dur(shelfPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: shelfPanel.theme.tPanel(shelfPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: shelfPanel.shown ? shelfPanel.theme.curveEnter : shelfPanel.theme.curveExit
            }
        }
    }

    // === Child Items ===
    Item {
        id: shelfHead
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 38

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: "File shelf"
                color: shelfPanel.theme.pal.fg
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                text: shelfPanel.containsDrag ? "Release to add"
                    : (shelfPanel.shelfMsg !== "" ? shelfPanel.shelfMsg
                    : (shelfPanel.shelf.length > 0 ? shelfPanel.shelf.length + (shelfPanel.shelf.length === 1 ? " file" : " files") : "Empty"))
                color: (shelfPanel.containsDrag || shelfPanel.shelfMsg !== "") ? shelfPanel.theme.pal.accent : shelfPanel.theme.fgA(0.55)
                font.pixelSize: 11
            }
        }

        SegmentedTabs {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            theme: shelfPanel.theme
            current: shelfPanel.page
            tabs: [
                { t: "Notes", p: "notes" },
                { t: "Shelf", p: "shelf" }
            ]
            onSelected: function(v) { shelfPanel.stepToPage(v) }
        }
    }

    // Action icon buttons: paste, add, clear
    Grid {
        id: shelfBtns
        z: 5
        anchors.top: shelfHead.bottom
        anchors.topMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 8
        columns: shelfPanel.shelf.length > 0 ? 1 : 3
        spacing: 8

        Repeater {
            model: [
                { k: "paste", show: true },
                { k: "add",   show: true },
                { k: "clear", show: shelfPanel.shelf.length > 0 }
            ]

            delegate: Rectangle {
                id: sbtn
                required property var modelData
                visible: modelData.show
                width: 32
                height: 32
                radius: shelfPanel.theme.cr(height)
                color: sbMa.containsMouse
                    ? (modelData.k === "clear" ? Qt.alpha(shelfPanel.theme.danger, 0.22) : shelfPanel.theme.acA(0.20))
                    : shelfPanel.theme.fgA(0.05)
                border.width: 1
                border.color: sbMa.containsMouse && modelData.k === "clear" ? Qt.alpha(shelfPanel.theme.danger, 0.7) : shelfPanel.theme.fgA(0.08)
                Behavior on color { ColorAnimation { duration: shelfPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                Canvas {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    property string kind: sbtn.modelData.k
                    property color ic: sbMa.containsMouse
                        ? (kind === "clear" ? shelfPanel.theme.danger : shelfPanel.theme.pal.fg)
                        : shelfPanel.theme.fgA(0.75)
                    onIcChanged: requestPaint()
                    onKindChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d")
                        c.clearRect(0, 0, width, height)
                        c.strokeStyle = ic
                        c.lineWidth = 1.5
                        c.lineCap = "round"
                        c.lineJoin = "round"
                        c.beginPath()
                        if (kind === "add") {
                            c.moveTo(8, 3); c.lineTo(8, 13)
                            c.moveTo(3, 8); c.lineTo(13, 8)
                        } else if (kind === "paste") {
                            c.rect(3, 3.5, 10, 11)
                            c.rect(5.5, 1.5, 5, 3)
                        } else {
                            c.moveTo(2.5, 4.5); c.lineTo(13.5, 4.5)
                            c.moveTo(6, 4.5); c.lineTo(6, 2.5); c.lineTo(10, 2.5); c.lineTo(10, 4.5)
                            c.moveTo(4, 4.5); c.lineTo(5, 13.5); c.lineTo(11, 13.5); c.lineTo(12, 4.5)
                        }
                        c.stroke()
                    }
                }

                MouseArea {
                    id: sbMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (sbtn.modelData.k === "paste") shelfPanel.pasteRequested()
                        else if (sbtn.modelData.k === "add") shelfPanel.pickRequested()
                        else shelfPanel.clearRequested()
                    }
                }
            }
        }
    }

    // Empty state
    Rectangle {
        anchors.top: shelfHead.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: shelfPanel.shelf.length === 0
        radius: shelfPanel.theme.ird.r
        color: shelfPanel.theme.fgA(0.04)
        border.width: 1
        border.color: shelfPanel.theme.fgA(0.14)

        Column {
            anchors.centerIn: parent
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: shelfPanel.containsDrag ? "Release to add" : "Drop files here"
                color: shelfPanel.theme.fgA(0.8)
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Or use Paste (copy files first) or Add"
                color: shelfPanel.theme.fgA(0.45)
                font.pixelSize: 11
            }
        }
    }

    // File tiles
    Flickable {
        anchors.top: shelfHead.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: shelfPanel.shelf.length > 0 ? 48 : 0
        visible: shelfPanel.shelf.length > 0
        clip: true
        contentWidth: width
        contentHeight: shelfFlow.height
        boundsBehavior: Flickable.StopAtBounds

        Flow {
            id: shelfFlow
            width: parent.width
            spacing: 8

            Repeater {
                model: shelfPanel.shelf
                delegate: Rectangle {
                    id: ftile
                    required property string modelData
                    required property int index

                    width: 92
                    height: 88
                    radius: shelfPanel.theme.ird.r
                    color: shelfFtMa.containsMouse ? shelfPanel.theme.fgA(0.10) : shelfPanel.theme.fgA(0.05)
                    border.width: 1
                    border.color: shelfPanel.theme.fgA(0.08)

                    Drag.active: shelfFtMa.drag.active
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({
                        "text/uri-list": "file://" + ftile.modelData + "\r\n",
                        "text/plain": ftile.modelData
                    })

                    Item { id: shelfGhost }

                    Item {
                        id: shelfThumb
                        anchors.top: parent.top
                        anchors.topMargin: 8
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 44
                        height: 44

                        Image {
                            anchors.fill: parent
                            visible: shelfPanel.isImgFn(ftile.modelData)
                            source: shelfPanel.isImgFn(ftile.modelData) ? "file://" + ftile.modelData : ""
                            sourceSize.width: 88
                            sourceSize.height: 88
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: !shelfPanel.isImgFn(ftile.modelData)
                            radius: Math.min(shelfPanel.theme.ird.r, 10)
                            color: shelfPanel.theme.acA(0.16)
                            Text {
                                anchors.centerIn: parent
                                text: shelfPanel.extOfFn(ftile.modelData) === ""
                                    ? "FILE"
                                    : shelfPanel.extOfFn(ftile.modelData).toUpperCase().substring(0, 4)
                                color: shelfPanel.theme.pal.accent
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }
                    }

                    Text {
                        anchors.top: shelfThumb.bottom
                        anchors.topMargin: 6
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 6
                        horizontalAlignment: Text.AlignHCenter
                        text: shelfPanel.baseNameFn(ftile.modelData)
                        elide: Text.ElideMiddle
                        color: shelfPanel.theme.fgA(0.85)
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: shelfFtMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        drag.target: shelfGhost
                        onClicked: function(m) {
                            if (m.button === Qt.RightButton) shelfPanel.removeRequested(ftile.index)
                            else Quickshell.execDetached(["xdg-open", ftile.modelData])
                        }
                    }

                    Rectangle {
                        visible: shelfFtMa.containsMouse
                        width: 18
                        height: 18
                        radius: 9
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 4
                        color: shelfRmMa.containsMouse ? shelfPanel.theme.pal.accent : shelfPanel.theme.fgA(0.18)

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: shelfRmMa.containsMouse ? shelfPanel.theme.pal.bg : shelfPanel.theme.fgA(0.9)
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: shelfRmMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: shelfPanel.removeRequested(ftile.index)
                        }
                    }
                }
            }
        }
    }
}
