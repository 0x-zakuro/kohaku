import QtQuick

Item {
    id: capturePanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int capW
    required property int capH
    required property int capTab
    required property int capStillIdx
    required property int capRecIdx
    required property bool capRecArea
    required property bool capMicOn
    required property bool hasHypr
    required property bool recording
    required property int recSec

    // === Signals ===
    signal tabChanged(int tab)
    signal stillSelected(int idx)
    signal recAreaToggled()
    signal recMicToggled()
    signal triggerRequested()

    anchors.centerIn: parent
    width: capW - 32
    height: capH - 28
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !capturePanel.snap
        SequentialAnimation {
            PauseAnimation { duration: capturePanel.theme.dur(capturePanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: capturePanel.theme.tPanel(capturePanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: capturePanel.shown ? capturePanel.theme.curveEnter : capturePanel.theme.curveExit
            }
        }
    }

    // === Child Items ===
    Item {
        id: capHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 38

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: "Capture"
                color: capturePanel.theme.pal.fg
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                text: capturePanel.capTab === 0 ? "Screenshot" : "Screen recording"
                color: capturePanel.theme.fgA(0.55)
                font.pixelSize: 11
            }
        }

        SegmentedTabs {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            theme: capturePanel.theme
            current: capturePanel.capTab
            tabs: [
                { t: "Still",  p: 0, icon: "still" },
                { t: "Record", p: 1, icon: "rec" }
            ]
            onSelected: function(v) { capturePanel.tabChanged(v) }
        }
    }

    Row {
        id: capMid
        anchors.top: capHeader.bottom
        anchors.topMargin: 10
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: capAction.top
        anchors.bottomMargin: 10
        spacing: 10

        // Left: options
        Rectangle {
            width: 150
            height: parent.height
            radius: capturePanel.theme.ird.r
            color: capturePanel.theme.fgA(0.04)
            border.width: 1
            border.color: capturePanel.theme.fgA(0.08)

            // Still: Display / Window / Area
            Column {
                visible: capturePanel.capTab === 0
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4

                Repeater {
                    model: [
                        { idx: 0, label: "Display", kind: "disp" },
                        { idx: 1, label: "Window",  kind: "win" },
                        { idx: 2, label: "Area",    kind: "area" }
                    ].filter(o => o.idx !== 1 || capturePanel.hasHypr)

                    delegate: Rectangle {
                        id: stillOpt
                        required property var modelData
                        property bool sel: capturePanel.capStillIdx === modelData.idx

                        width: parent.width
                        height: (parent.height - 8) / (capturePanel.hasHypr ? 3 : 2)
                        radius: Math.min(capturePanel.theme.ird.r, 12)
                        color: sel ? capturePanel.theme.acA(0.16) : (stillMa.containsMouse ? capturePanel.theme.fgA(0.06) : "transparent")
                        border.width: 1
                        border.color: sel ? capturePanel.theme.acA(0.6) : "transparent"
                        Behavior on color { ColorAnimation { duration: capturePanel.theme.tHover(); easing.type: Easing.OutCubic } }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            spacing: 10

                            ShellIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                size: 16
                                kind: stillOpt.modelData.kind
                                iconColor: stillOpt.sel ? capturePanel.theme.pal.accent : capturePanel.theme.fgA(0.65)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: stillOpt.modelData.label
                                color: stillOpt.sel ? capturePanel.theme.pal.fg : capturePanel.theme.fgA(0.72)
                                font.pixelSize: 12
                                font.weight: stillOpt.sel ? Font.DemiBold : Font.Medium
                            }
                        }

                        MouseArea {
                            id: stillMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: capturePanel.stillSelected(stillOpt.modelData.idx)
                        }
                    }
                }
            }

            // Record: Display/Area + Mic
            Column {
                visible: capturePanel.capTab === 1
                anchors.fill: parent
                anchors.margins: 6
                spacing: 6

                Rectangle {
                    property bool sel: capturePanel.capRecIdx === 0
                    width: parent.width
                    height: (parent.height - 6) / 2
                    radius: Math.min(capturePanel.theme.ird.r, 12)
                    color: sel ? capturePanel.theme.acA(0.16) : capturePanel.theme.fgA(0.04)
                    border.width: 1
                    border.color: sel ? capturePanel.theme.acA(0.6) : "transparent"
                    Behavior on color { ColorAnimation { duration: capturePanel.theme.tHover(); easing.type: Easing.OutCubic } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 5
                        ShellIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            size: 18
                            kind: capturePanel.capRecArea ? "area" : "disp"
                            iconColor: capturePanel.theme.pal.accent
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: capturePanel.capRecArea ? "Area" : "Display"
                            color: capturePanel.theme.pal.fg
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: capturePanel.recAreaToggled()
                    }
                }

                Rectangle {
                    property bool sel: capturePanel.capRecIdx === 1
                    width: parent.width
                    height: (parent.height - 6) / 2
                    radius: Math.min(capturePanel.theme.ird.r, 12)
                    color: capturePanel.capMicOn ? capturePanel.theme.acA(0.16) : (sel ? capturePanel.theme.fgA(0.08) : capturePanel.theme.fgA(0.04))
                    border.width: 1
                    border.color: sel ? capturePanel.theme.acA(0.6) : "transparent"
                    Behavior on color { ColorAnimation { duration: capturePanel.theme.tHover(); easing.type: Easing.OutCubic } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 5
                        ShellIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            size: 18
                            kind: "mic"
                            iconColor: capturePanel.capMicOn ? capturePanel.theme.pal.accent : capturePanel.theme.fgA(0.7)
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: capturePanel.capMicOn ? "Mic On" : "Mic Off"
                            color: capturePanel.capMicOn ? capturePanel.theme.pal.accent : capturePanel.theme.pal.fg
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: capturePanel.recMicToggled()
                    }
                }
            }
        }

        // Right: viewfinder preview
        Rectangle {
            width: parent.width - 150 - 10
            height: parent.height
            radius: capturePanel.theme.ird.r
            color: capturePanel.theme.fgA(0.04)
            border.width: 1
            border.color: capturePanel.theme.fgA(0.08)

            Text {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 12
                text: (capturePanel.capTab === 0
                    ? (capturePanel.capStillIdx === 0 ? "Display" : (capturePanel.capStillIdx === 1 ? "Window" : "Area"))
                    : (capturePanel.capRecArea ? "Area" : "Display")).toUpperCase()
                color: capturePanel.theme.pal.accent
                font.pixelSize: 9
                font.weight: Font.Bold
                font.letterSpacing: 1.4
            }

            Rectangle {
                anchors.centerIn: parent
                width: capturePanel.capTab === 0 && capturePanel.capStillIdx === 1 ? parent.width * 0.52
                    : ((capturePanel.capTab === 0 && capturePanel.capStillIdx === 2) || (capturePanel.capTab === 1 && capturePanel.capRecArea) ? parent.width * 0.62 : parent.width * 0.80)
                height: capturePanel.capTab === 0 && capturePanel.capStillIdx === 1 ? parent.height * 0.48
                    : ((capturePanel.capTab === 0 && capturePanel.capStillIdx === 2) || (capturePanel.capTab === 1 && capturePanel.capRecArea) ? parent.height * 0.44 : parent.height * 0.54)
                radius: Math.min(capturePanel.theme.ird.r, 8)
                color: capturePanel.theme.acA(0.08)
                border.width: 1.5
                border.color: capturePanel.theme.pal.accent
                Behavior on width  { NumberAnimation { duration: capturePanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: capturePanel.theme.curveStandard } }
                Behavior on height { NumberAnimation { duration: capturePanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: capturePanel.theme.curveStandard } }

                Rectangle {
                    visible: capturePanel.capTab === 1
                    anchors.centerIn: parent
                    width: 26
                    height: 26
                    radius: 9
                    color: capturePanel.recording ? capturePanel.theme.danger : capturePanel.theme.pal.accent

                    Rectangle {
                        anchors.centerIn: parent
                        width: 9
                        height: 9
                        radius: capturePanel.recording ? 1 : 5
                        color: capturePanel.theme.pal.bg
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: capturePanel.triggerRequested()
                    }
                }
            }

            Text {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 12
                text: capturePanel.capTab === 0
                    ? (capturePanel.capStillIdx === 0 ? "Everything on this display" : (capturePanel.capStillIdx === 1 ? "Currently focused window" : "Drag to select a region"))
                    : ((capturePanel.capRecArea ? "Selected region" : "Full display") + (capturePanel.capMicOn ? " · Mic On" : " · MP4"))
                color: capturePanel.theme.fgA(0.6)
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }

    // Action bar
    Rectangle {
        id: capAction
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 52
        radius: capturePanel.theme.ird.r
        color: capMa.containsMouse ? capturePanel.theme.acA(0.16) : capturePanel.theme.fgA(0.05)
        border.width: 1
        border.color: capMa.containsMouse ? capturePanel.theme.acA(0.55) : capturePanel.theme.fgA(0.09)
        Behavior on color { ColorAnimation { duration: capturePanel.theme.tHover(); easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: capturePanel.theme.tHover(); easing.type: Easing.OutCubic } }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: enterBadge.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Rectangle {
                width: 30
                height: 30
                radius: Math.min(capturePanel.theme.ird.r, 10)
                anchors.verticalCenter: parent.verticalCenter
                color: capturePanel.theme.acA(0.18)

                ShellIcon {
                    anchors.centerIn: parent
                    size: 16
                    kind: capturePanel.capTab === 0 ? "still" : (capturePanel.recording ? "pause" : "rec")
                    iconColor: capturePanel.theme.pal.accent
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    text: capturePanel.capTab === 0
                        ? (capturePanel.capStillIdx === 0 ? "Capture full screen" : (capturePanel.capStillIdx === 1 ? "Capture active window" : "Capture selected area"))
                        : (capturePanel.recording ? "Stop recording (" + capturePanel.theme.fmtTime(capturePanel.recSec) + ")" : "Start recording")
                    color: capturePanel.theme.pal.fg
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                Text {
                    text: capturePanel.capTab === 0 ? "Copied to clipboard · Mark & save if needed" : ((capturePanel.capRecArea ? "Area" : "Full display") + " · Saved to Videos")
                    color: capturePanel.theme.fgA(0.55)
                    font.pixelSize: 10
                }
            }
        }

        Rectangle {
            id: enterBadge
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 26
            radius: Math.min(capturePanel.theme.ird.r, 8)
            color: capturePanel.theme.fgA(0.08)
            border.width: 1
            border.color: capturePanel.theme.fgA(0.12)

            Text {
                anchors.centerIn: parent
                text: "↵"
                color: capturePanel.theme.fgA(0.75)
                font.pixelSize: 13
            }
        }

        MouseArea {
            id: capMa
            anchors.fill: parent
            hoverEnabled: true
            onClicked: capturePanel.triggerRequested()
        }
    }
}
