import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Pipewire

Item {
    id: sysPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int sysW
    required property int sysH
    required property int sysIdx
    required property bool wifiOn
    required property string wifiSsid
    required property bool btOn
    required property string btDevice
    required property bool hotspotOn
    required property string hotspotSsid
    required property int batPct
    required property bool batCharging
    required property string powerProfile
    required property bool caffeineOn
    required property string cafDurationLabel
    required property bool eyeCareOn
    required property string eyeWarmthLabel
    required property bool muted
    required property int volPct
    required property int briPct

    property var rows: ({
        0: { idx: 0, title: "Wi-Fi",     sub: wifiOn ? (wifiSsid || "On") : "Off", active: wifiOn, icon: "wifi" },
        1: { idx: 1, title: "Bluetooth", sub: btOn ? (btDevice || "On") : "Off",   active: btOn,   icon: "bt" },
        2: { idx: 2, title: "Hotspot",   sub: hotspotOn ? hotspotSsid : "Off",     active: hotspotOn, icon: "hotspot" },
        3: { idx: 3, title: "Battery " + batPct + "%",
             sub: powerProfile === "power-saver" ? "Power saver" : (powerProfile === "performance" ? "Performance" : "Balanced"),
             active: batCharging, icon: "bat" },
        4: { idx: 4, title: "Caffeine",  sub: cafDurationLabel, active: caffeineOn, icon: "caf" },
        5: { idx: 5, title: "Eye Care",  sub: eyeWarmthLabel,   active: eyeCareOn,  icon: "eye" },
        8: { idx: 8, title: "Monitor",   sub: "", active: false, icon: "monitor" },
        6: { idx: 6, title: "Power",     sub: "", active: false, icon: "pwr" }
    })

    // === Signals ===
    signal rowHovered(int idx)
    signal rowToggled(int idx)
    signal rowConnected(int idx)
    signal volumeChanged(real pct)
    signal muteToggled()
    signal brightnessChanged(real pct)

    anchors.centerIn: parent
    width: sysW - 32
    height: sysH - 32
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !sysPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: sysPanel.theme.dur(sysPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: sysPanel.theme.tPanel(sysPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: sysPanel.shown ? sysPanel.theme.curveEnter : sysPanel.theme.curveExit
            }
        }
    }

    // === Child Items ===
    Item {
        id: sysHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 38

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: "Quick Controls"
                color: sysPanel.theme.pal.fg
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                text: "Quick toggles"
                color: sysPanel.theme.fgA(0.55)
                font.pixelSize: 11
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 32
            width: sysBatRow.implicitWidth + 24
            radius: sysPanel.theme.cr(height)
            color: sysPanel.theme.fgA(0.05)
            border.width: 1
            border.color: sysPanel.theme.fgA(0.08)

            Row {
                id: sysBatRow
                anchors.centerIn: parent
                spacing: 6

                ShellIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 14
                    kind: "bat"
                    iconColor: sysPanel.batCharging ? sysPanel.theme.pal.accent : sysPanel.theme.fgA(0.7)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: sysPanel.batPct + "%"
                    color: sysPanel.theme.pal.fg
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    Row {
        anchors.top: sysHeader.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 14

        // Left: quick toggle rows
        Column {
            width: parent.width - 168 - 14
            height: parent.height
            spacing: 6

            Repeater {
                model: [0, 1, 2, 3, 4, 5, 8, 6]

                delegate: Rectangle {
                    id: sysRow
                    required property int modelData
                    property var info: sysPanel.rows[modelData]
                    property bool sel: sysPanel.sysIdx === modelData
                    property bool act: info.active
                    property bool hasSwitch: [0, 1, 2, 4, 5].indexOf(modelData) !== -1

                    width: parent.width
                    height: 42
                    radius: sysPanel.theme.cr(height)
                    color: act ? sysPanel.theme.acA(0.14) : (sel ? sysPanel.theme.fgA(0.09) : sysPanel.theme.fgA(0.04))
                    border.width: 1
                    border.color: sel ? sysPanel.theme.acA(0.65) : sysPanel.theme.fgA(0.06)

                    Behavior on color { ColorAnimation { duration: sysPanel.theme.tHover(); easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: sysPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                    Rectangle {
                        id: sysBadge
                        anchors.left: parent.left
                        anchors.leftMargin: 7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        radius: Math.min(sysPanel.theme.ird.r, 10)
                        color: sysPanel.theme.fgA(0.10)

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            opacity: sysRow.act ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: sysPanel.theme.tFade(); easing.type: Easing.OutCubic } }
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: sysPanel.theme.pal.accent }
                                GradientStop { position: 1.0; color: sysPanel.theme.pal.accent2 }
                            }
                        }

                        ShellIcon {
                            anchors.centerIn: parent
                            size: 16
                            kind: sysRow.info.icon
                            iconColor: sysRow.act ? sysPanel.theme.pal.bg : sysPanel.theme.pal.fg
                        }
                    }

                    Text {
                        id: sysTitle
                        anchors.left: sysBadge.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: sysRow.info.title
                        color: sysPanel.theme.pal.fg
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }

                    Rectangle {
                        id: sysSwitch
                        visible: sysRow.hasSwitch
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: 20
                        radius: 10
                        color: sysRow.act ? sysPanel.theme.pal.accent : sysPanel.theme.fgA(0.16)
                        Behavior on color { ColorAnimation { duration: sysPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                        Rectangle {
                            y: 2
                            x: sysRow.act ? 16 : 2
                            width: 16
                            height: 16
                            radius: 8
                            color: sysRow.act ? sysPanel.theme.pal.bg : sysPanel.theme.fgA(0.85)
                            Behavior on x { NumberAnimation { duration: sysPanel.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: sysPanel.theme.curveStandard } }
                            Behavior on color { ColorAnimation { duration: sysPanel.theme.tHover(); easing.type: Easing.OutCubic } }
                        }
                    }

                    ShellIcon {
                        visible: sysRow.info.idx === 6 || sysRow.info.idx === 8
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        size: 14
                        kind: "chev"
                        iconColor: sysPanel.theme.fgA(0.55)
                    }

                    Text {
                        anchors.left: sysTitle.right
                        anchors.leftMargin: 8
                        anchors.right: sysRow.hasSwitch ? sysSwitch.left : parent.right
                        anchors.rightMargin: sysRow.hasSwitch ? 8 : 34
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        text: sysRow.info.sub
                        color: sysRow.act ? sysPanel.theme.pal.accent : sysPanel.theme.fgA(0.62)
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: sysPanel.rowHovered(sysRow.info.idx)
                        onClicked: function(m) {
                            sysPanel.rowHovered(sysRow.info.idx)
                            if (sysRow.info.idx === 3) sysPanel.rowConnected(3)
                            else if (m.button === Qt.RightButton) sysPanel.rowConnected(sysRow.info.idx)
                            else sysPanel.rowToggled(sysRow.info.idx)
                        }
                    }
                }
            }
        }

        // Right: volume + brightness + mic vertical capsules
        Row {
            width: 168
            height: 292
            y: (parent.height - height) / 2
            spacing: 12

            // Volume capsule
            Column {
                width: 48
                height: parent.height
                spacing: 14

                ClippingRectangle {
                    width: 48
                    height: parent.height - 40
                    radius: Math.min(sysPanel.theme.ird.r, 24)
                    color: sysPanel.theme.fgA(0.07)
                    border.width: 1
                    border.color: sysPanel.theme.fgA(0.09)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: parent.height * (sysPanel.muted ? 0 : sysPanel.volPct / 100)
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: sysPanel.theme.pal.accent2 }
                            GradientStop { position: 1.0; color: sysPanel.theme.pal.accent }
                        }
                    }

                    Text {
                        anchors.top: parent.top
                        anchors.topMargin: 9
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: sysPanel.muted ? "Mute" : (sysPanel.volPct + "%")
                        color: sysPanel.theme.pal.fg
                        opacity: 0.85
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: function(m) { sysPanel.volumeChanged((1 - m.y / height) * 100) }
                        onPositionChanged: function(m) { if (pressed) sysPanel.volumeChanged((1 - m.y / height) * 100) }
                    }
                }

                ShellIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 18
                    kind: sysPanel.muted ? "volmute" : "vol"
                    iconColor: sysPanel.muted ? sysPanel.theme.danger : sysPanel.theme.pal.fg

                    Rectangle {
                        z: -1
                        anchors.centerIn: parent
                        width: 32
                        height: 32
                        radius: 16
                        color: volBtn.containsMouse ? sysPanel.theme.fgA(0.18) : sysPanel.theme.fgA(0.08)
                        Behavior on color { ColorAnimation { duration: sysPanel.theme.tHover(); easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        id: volBtn
                        anchors.fill: parent
                        anchors.margins: -7
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sysPanel.muteToggled()
                    }
                }
            }

            // Brightness capsule
            Column {
                width: 48
                height: parent.height
                spacing: 14

                ClippingRectangle {
                    width: 48
                    height: parent.height - 40
                    radius: Math.min(sysPanel.theme.ird.r, 24)
                    color: sysPanel.theme.fgA(0.07)
                    border.width: 1
                    border.color: sysPanel.theme.fgA(0.09)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: parent.height * (sysPanel.briPct / 100)
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: sysPanel.theme.pal.accent2 }
                            GradientStop { position: 1.0; color: sysPanel.theme.pal.accent }
                        }
                    }

                    Text {
                        anchors.top: parent.top
                        anchors.topMargin: 9
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: sysPanel.briPct + "%"
                        color: sysPanel.theme.pal.fg
                        opacity: 0.85
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: function(m) { sysPanel.brightnessChanged((1 - m.y / height) * 100) }
                        onPositionChanged: function(m) { if (pressed) sysPanel.brightnessChanged((1 - m.y / height) * 100) }
                    }
                }

                ShellIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 18
                    kind: "bri"
                    iconColor: sysPanel.theme.pal.fg
                }
            }

            // Microphone capsule
            Column {
                id: micCol
                width: 48
                height: parent.height
                spacing: 14

                property var node: Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.audio : null
                property bool off: node ? node.muted : true
                property int pct: node ? Math.min(100, Math.round(node.volume * 100)) : 0

                function setMic(v) {
                    if (node) node.volume = Math.max(0, Math.min(1, v))
                }

                ClippingRectangle {
                    width: 48
                    height: parent.height - 40
                    radius: Math.min(sysPanel.theme.ird.r, 24)
                    color: sysPanel.theme.fgA(0.07)
                    border.width: 1
                    border.color: sysPanel.theme.fgA(0.09)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: parent.height * (micCol.off ? 0 : micCol.pct / 100)
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: sysPanel.theme.pal.accent2 }
                            GradientStop { position: 1.0; color: sysPanel.theme.pal.accent }
                        }
                    }

                    Text {
                        anchors.top: parent.top
                        anchors.topMargin: 9
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: micCol.off ? "Mute" : (micCol.pct + "%")
                        color: sysPanel.theme.pal.fg
                        opacity: 0.85
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: function(m) { micCol.setMic(1 - m.y / height) }
                        onPositionChanged: function(m) { if (pressed) micCol.setMic(1 - m.y / height) }
                    }
                }

                ShellIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 18
                    kind: micCol.off ? "micoff" : "mic"
                    iconColor: micCol.off ? sysPanel.theme.danger : sysPanel.theme.pal.fg

                    Rectangle {
                        z: -1
                        anchors.centerIn: parent
                        width: 32
                        height: 32
                        radius: 16
                        color: micBtn.containsMouse ? sysPanel.theme.fgA(0.18) : sysPanel.theme.fgA(0.08)
                        Behavior on color { ColorAnimation { duration: sysPanel.theme.tHover(); easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        id: micBtn
                        anchors.fill: parent
                        anchors.margins: -7
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (micCol.node) micCol.node.muted = !micCol.node.muted
                    }
                }
            }
        }
    }
}
