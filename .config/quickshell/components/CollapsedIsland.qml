import QtQuick
import Quickshell.Hyprland

Item {
    id: collapsed

    // === Properties ===
    required property var theme
    required property var clock
    required property int collapsedHeight
    required property bool expanded
    required property bool showToast
    required property bool showOsd
    required property bool showMedia
    required property bool camInUse
    required property bool micInUse
    required property bool locInUse
    required property bool screenInUse
    required property bool recording
    required property int recSec
    required property bool mediaPlaying
    required property string mediaTitle
    required property int batPct
    required property bool batCharging

    // === Signals ===
    signal openPage(string pageName)
    signal stopRecording()
    signal toggleMedia()

    anchors.fill: parent

    // === Child Items ===
    // Collapsed: horizontal clock + privacy dots
    Item {
        anchors.fill: parent
        visible: collapsed.theme.horiz && !collapsed.theme.isBar
        opacity: (collapsed.expanded || collapsed.showToast || collapsed.showOsd || collapsed.showMedia) ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: collapsed.theme.tFade(); easing.type: Easing.OutCubic } }

        Row {
            id: clockRow
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round((collapsed.collapsedHeight - height) / 2)
            spacing: 7

            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: collapsed.theme.pal.fg
                font.pixelSize: 15
                font.weight: Font.ExtraBold
                font.letterSpacing: 0.6
                text: Qt.formatDateTime(collapsed.clock.date, "hh:mm")
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: clockRow.bottom
            anchors.topMargin: 3
            visible: collapsed.camInUse || collapsed.micInUse || collapsed.locInUse || collapsed.screenInUse || collapsed.recording
            spacing: 6

            Rectangle { visible: collapsed.camInUse; width: 8; height: 8; radius: 4; color: "#ff453a" }
            Rectangle { visible: collapsed.micInUse; width: 8; height: 8; radius: 4; color: "#ffd60a" }
            Rectangle { visible: collapsed.locInUse; width: 8; height: 8; radius: 4; color: "#38bdf8" }
            Rectangle { visible: collapsed.screenInUse || collapsed.recording; width: 8; height: 8; radius: 4; color: "#30d158" }
        }
    }

    // Collapsed: vertical clock
    Column {
        anchors.centerIn: parent
        visible: !collapsed.theme.horiz
        spacing: 1
        opacity: (collapsed.expanded || collapsed.showToast || collapsed.showOsd) ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: collapsed.theme.tFade(); easing.type: Easing.OutCubic } }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: collapsed.theme.pal.fg
            font.pixelSize: 16
            font.weight: Font.ExtraBold
            text: Qt.formatDateTime(collapsed.clock.date, "hh")
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 12
            height: 2
            radius: 1
            color: collapsed.theme.pal.accent
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: collapsed.theme.fgA(0.7)
            font.pixelSize: 16
            font.weight: Font.ExtraBold
            text: Qt.formatDateTime(collapsed.clock.date, "mm")
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: collapsed.camInUse || collapsed.micInUse || collapsed.locInUse || collapsed.screenInUse || collapsed.recording
            spacing: 5

            Rectangle { visible: collapsed.camInUse; width: 7; height: 7; radius: 3.5; color: "#ff453a" }
            Rectangle { visible: collapsed.micInUse; width: 7; height: 7; radius: 3.5; color: "#ffd60a" }
            Rectangle { visible: collapsed.locInUse; width: 7; height: 7; radius: 3.5; color: "#38bdf8" }
            Rectangle { visible: collapsed.screenInUse || collapsed.recording; width: 7; height: 7; radius: 3.5; color: "#30d158" }
        }
    }

    // Full-width Bar layout: left time + workspaces, centre window title, right status
    Item {
        id: barRow
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        visible: collapsed.theme.isBar && collapsed.theme.horiz
        opacity: (collapsed.expanded || collapsed.showToast || collapsed.showOsd) ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: collapsed.theme.tFade(); easing.type: Easing.OutCubic } }

        // Left: clock + workspaces
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                height: 28
                width: timeDateRow.implicitWidth + 22
                radius: collapsed.theme.cr(height)
                color: clockMa.containsMouse ? collapsed.theme.fgA(0.10) : collapsed.theme.fgA(0.05)
                border.width: 1
                border.color: collapsed.theme.fgA(0.07)
                Behavior on color { ColorAnimation { duration: collapsed.theme.tHover(); easing.type: Easing.OutCubic } }

                Row {
                    id: timeDateRow
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDateTime(collapsed.clock.date, "hh:mm")
                        color: collapsed.theme.pal.fg
                        font.pixelSize: 12
                        font.weight: Font.ExtraBold
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 3
                        radius: 2
                        color: collapsed.theme.pal.accent
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDateTime(collapsed.clock.date, "ddd d MMM")
                        color: collapsed.theme.fgA(0.65)
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: clockMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: collapsed.openPage("notifications")
                }
            }

            Rectangle {
                height: 28
                width: wsRow.implicitWidth + 12
                radius: collapsed.theme.cr(height)
                color: collapsed.theme.fgA(0.05)
                border.width: 1
                border.color: collapsed.theme.fgA(0.07)

                Row {
                    id: wsRow
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            id: wsDot
                            required property int index
                            property int wsId: index + 1
                            property bool active: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === wsId
                            property bool occupied: {
                                var list = Hyprland.workspaces.values
                                for (var i = 0; i < list.length; i++) {
                                    if (list[i].id === wsId) return true
                                }
                                return false
                            }

                            width: active ? 30 : 20
                            height: 20
                            radius: collapsed.theme.cr(height)
                            color: wsMa.containsMouse ? collapsed.theme.fgA(0.14) : (occupied ? collapsed.theme.fgA(0.09) : "transparent")
                            Behavior on width { NumberAnimation { duration: collapsed.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: collapsed.theme.curveStandard } }
                            Behavior on color { ColorAnimation { duration: collapsed.theme.tHover(); easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                opacity: wsDot.active ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: collapsed.theme.tFade(); easing.type: Easing.OutCubic } }
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: collapsed.theme.pal.accent }
                                    GradientStop { position: 1.0; color: collapsed.theme.pal.accent2 }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: parent.wsId
                                color: parent.active ? collapsed.theme.pal.bg : collapsed.theme.pal.fg
                                opacity: parent.active ? 1 : (parent.occupied ? 0.85 : 0.4)
                                font.pixelSize: 11
                                font.weight: parent.active ? Font.Bold : Font.Medium
                            }

                            MouseArea {
                                id: wsMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: Hyprland.dispatch("workspace " + parent.wsId)
                            }
                        }
                    }
                }
            }
        }

        // Centre: active window title
        Text {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.30, 380)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""
            color: collapsed.theme.fgA(0.88)
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        // Right: recording pill, mini media, battery
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                visible: collapsed.recording
                height: 28
                width: barRecRow.implicitWidth + 20
                radius: collapsed.theme.cr(height)
                color: Qt.alpha(collapsed.theme.danger, 0.18)
                border.width: 1
                border.color: Qt.alpha(collapsed.theme.danger, 0.7)

                Row {
                    id: barRecRow
                    anchors.centerIn: parent
                    spacing: 7
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 7
                        height: 7
                        radius: 4
                        color: collapsed.theme.danger
                        SequentialAnimation on opacity {
                            running: collapsed.recording
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.25; duration: collapsed.theme.dur(650); easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: collapsed.theme.dur(650); easing.type: Easing.InOutSine }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: collapsed.theme.fmtTime(collapsed.recSec)
                        color: collapsed.recording ? collapsed.theme.danger : collapsed.theme.pal.accent
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: collapsed.stopRecording()
                }
            }

            // Mini media pill
            Rectangle {
                height: 28
                width: Math.min(220, barMediaRow.implicitWidth + 22)
                radius: collapsed.theme.cr(height)
                color: collapsed.mediaPlaying ? collapsed.theme.acA(0.14) : collapsed.theme.fgA(0.05)
                border.width: 1
                border.color: collapsed.mediaPlaying ? collapsed.theme.acA(0.40) : collapsed.theme.fgA(0.07)
                Behavior on color { ColorAnimation { duration: collapsed.theme.tHover(); easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: collapsed.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: collapsed.theme.curveStandard } }

                Row {
                    id: barMediaRow
                    anchors.centerIn: parent
                    width: Math.min(198, implicitWidth)
                    spacing: 7

                    ShellIcon {
                        size: 14
                        anchors.verticalCenter: parent.verticalCenter
                        kind: collapsed.mediaPlaying ? "pause" : "play"
                        iconColor: collapsed.mediaPlaying ? collapsed.theme.pal.accent : collapsed.theme.pal.fg

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            onClicked: collapsed.toggleMedia()
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(176, implicitWidth)
                        text: collapsed.mediaTitle !== "" ? collapsed.mediaTitle : "Media"
                        color: collapsed.theme.pal.fg
                        opacity: collapsed.mediaTitle !== "" ? 1 : 0.6
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight

                        MouseArea {
                            anchors.fill: parent
                            onClicked: collapsed.openPage("media")
                        }
                    }
                }
            }

            // Battery pill
            Rectangle {
                height: 28
                width: barBatRow.implicitWidth + 22
                radius: collapsed.theme.cr(height)
                color: batMa.containsMouse ? collapsed.theme.fgA(0.10) : collapsed.theme.fgA(0.05)
                border.width: 1
                border.color: collapsed.theme.fgA(0.07)
                Behavior on color { ColorAnimation { duration: collapsed.theme.tHover(); easing.type: Easing.OutCubic } }

                Row {
                    id: barBatRow
                    anchors.centerIn: parent
                    spacing: 6

                    ShellIcon {
                        size: 14
                        anchors.verticalCenter: parent.verticalCenter
                        kind: "bat"
                        iconColor: collapsed.batCharging ? collapsed.theme.ok : (collapsed.batPct < 25 ? collapsed.theme.danger : collapsed.theme.fgA(0.8))
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: collapsed.batPct + "%"
                        color: collapsed.batCharging ? collapsed.theme.ok : (collapsed.batPct < 25 ? collapsed.theme.danger : collapsed.theme.pal.fg)
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: batMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: collapsed.openPage("system")
                }
            }
        }
    }
}
