import QtQuick
import Quickshell.Services.Notifications

Item {
    id: notifPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int notifW
    required property int expandedHeight
    required property string searchQuery
    required property var trackedNotifications
    required property var filteredNotifications
    required property int selected

    readonly property int count: notifListView.count

    // === Signals ===
    signal hovered(int index)
    signal adjustSelectionAfterDismiss(int newSelected)
    signal wheeled(int delta)

    anchors.centerIn: parent
    width: notifW - 32
    height: expandedHeight - 32
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !notifPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: notifPanel.theme.dur(notifPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: notifPanel.theme.tPanel(notifPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: notifPanel.shown ? notifPanel.theme.curveEnter : notifPanel.theme.curveExit
            }
        }
    }

    // === Child Items ===
    ListView {
        id: notifListView
        anchors.top: parent.top
        anchors.topMargin: 88
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        spacing: 8
        verticalLayoutDirection: ListView.BottomToTop
        model: notifPanel.searchQuery === "" ? notifPanel.trackedNotifications : notifPanel.filteredNotifications
        currentIndex: Math.max(0, notifListView.count - 1 - notifPanel.selected)
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

        populate: Transition { }
        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: notifPanel.theme.tFade(); easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: notifPanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: notifPanel.theme.curveEnter }
            }
        }
        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: notifPanel.theme.tFade(); easing.type: Easing.BezierSpline; easing.bezierCurve: notifPanel.theme.curveExit }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: notifPanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: notifPanel.theme.curveStandard }
        }

        delegate: Rectangle {
            id: notifCard
            required property var modelData
            required property int index

            property bool sel: (notifListView.count - 1 - index) === notifPanel.selected
            property bool crit: modelData.urgency === NotificationUrgency.Critical

            width: ListView.view.width
            height: Math.max(72, notifCol.implicitHeight + 24)
            radius: notifPanel.theme.ird.r
            color: sel ? notifPanel.theme.fgA(0.09) : notifPanel.theme.fgA(0.05)
            border.width: 1
            border.color: sel ? notifPanel.theme.acA(0.65) : notifPanel.theme.fgA(0.07)
            Behavior on color { enabled: notifPanel.opacity === 1; ColorAnimation { duration: notifPanel.theme.tHover(); easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                // Ignore synthetic hover moves caused by wheel scrolling rows under a stationary cursor.
                onPositionChanged: function(mouse) {
                    if (wheelCooldown.running) return
                    var pt = mapToItem(notifListView, mouse.x, mouse.y)
                    if (Math.abs(pt.x - wheelCooldown.lastX) < 3 && Math.abs(pt.y - wheelCooldown.lastY) < 3) return
                    wheelCooldown.lastX = pt.x
                    wheelCooldown.lastY = pt.y
                    notifPanel.hovered(notifListView.count - 1 - index)
                }
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: function(m) {
                    if (m.button !== Qt.RightButton) return
                    if (notifPanel.selected >= notifListView.count - 1 && notifPanel.selected > 0) {
                        notifPanel.adjustSelectionAfterDismiss(notifPanel.selected - 1)
                    }
                    modelData.dismiss()
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 9
                anchors.top: parent.top
                anchors.topMargin: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                width: 3
                radius: 2
                color: notifCard.crit ? notifPanel.theme.danger
                    : (modelData.urgency === NotificationUrgency.Low ? notifPanel.theme.fgA(0.35) : notifPanel.theme.pal.accent)
            }

            Column {
                id: notifCol
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Item {
                    width: parent.width
                    height: 22

                    Text {
                        anchors.left: parent.left
                        anchors.right: dismissBtn.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: (modelData.appName || "Notification").toUpperCase()
                        color: notifCard.crit ? notifPanel.theme.danger : notifPanel.theme.pal.accent
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 1.2
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        id: dismissBtn
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        height: 22
                        radius: notifPanel.theme.cr(height)
                        color: dismissMa.containsMouse ? Qt.alpha(notifPanel.theme.danger, 0.22) : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: dismissMa.containsMouse ? notifPanel.theme.danger : notifPanel.theme.fgA(0.7)
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: dismissMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                modelData.dismiss()
                                if (notifPanel.selected >= notifListView.count - 1 && notifPanel.selected > 0) {
                                    notifPanel.adjustSelectionAfterDismiss(notifPanel.selected - 1)
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: modelData.summary || ""
                    color: notifPanel.theme.pal.fg
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    text: (modelData.body || "").replace(/\n/g, " ")
                    color: notifPanel.theme.fgA(0.72)
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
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
        anchors.fill: notifListView
        visible: notifPanel.shown
        acceptedButtons: Qt.NoButton
        onWheel: function(w) {
            wheelCooldown.lastX = w.x
            wheelCooldown.lastY = w.y
            wheelCooldown.restart()
            notifPanel.wheeled(w.angleDelta.y)
        }
    }

    Column {
        visible: notifPanel.shown && notifListView.count === 0
        anchors.centerIn: notifListView
        spacing: 8

        ShellIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 24
            iconScale: 1.5
            kind: "notif"
            iconColor: notifPanel.theme.fgA(0.35)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: notifPanel.searchQuery !== "" ? "No matches for \"" + notifPanel.searchQuery + "\"" : "You're all caught up"
            color: notifPanel.theme.fgA(0.5)
            font.pixelSize: 13
        }
    }
}
