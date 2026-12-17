import QtQuick
import Quickshell.Widgets

Item {
    id: mediaPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int mediaW
    required property int mediaH
    required property bool playing
    property bool canPrev: true
    property bool canNext: true
    required property string title
    required property string artist
    required property string artUrl
    required property real lengthSec
    required property real positionSec
    property var lyrics: []
    property bool lyricsSynced: false
    property bool lyricsLoading: false

    // === Signals ===
    signal mediaCommand(var args)

    readonly property int activeLyricIndex: {
        if (!lyricsSynced || !lyrics || lyrics.length === 0) return -1
        var idx = -1
        for (var i = 0; i < lyrics.length; i++) {
            if (lyrics[i].t <= positionSec + 0.35) idx = i
            else break
        }
        return idx
    }

    anchors.centerIn: parent
    width: mediaW - 32
    height: mediaH - 32
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !mediaPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: mediaPanel.theme.dur(mediaPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: mediaPanel.theme.tPanel(mediaPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: mediaPanel.shown ? mediaPanel.theme.curveEnter : mediaPanel.theme.curveExit
            }
        }
    }

    // === Child Items ===
    Column {
        anchors.fill: parent
        spacing: 12

        Row {
            width: parent.width
            height: 120
            spacing: 16

        // Album art
        Item {
            width: parent.height
            height: parent.height

            Rectangle {
                anchors.fill: parent
                radius: mediaPanel.theme.ird.r
                color: mediaPanel.theme.fgA(0.06)
                border.width: 1
                border.color: mediaPanel.theme.fgA(0.10)
            }

            ShellIcon {
                anchors.centerIn: parent
                size: 28
                iconScale: 1.75
                visible: artImg.status !== Image.Ready
                kind: "media"
                iconColor: mediaPanel.theme.fgA(0.45)
            }

            ClippingRectangle {
                anchors.fill: parent
                radius: mediaPanel.theme.ird.r
                color: "transparent"
                visible: artImg.status === Image.Ready

                Image {
                    id: artImg
                    anchors.fill: parent
                    source: mediaPanel.artUrl
                    sourceSize.width: 240
                    sourceSize.height: 240
                    asynchronous: true
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                }
            }
        }

        // Track info + progress + controls
        Column {
            width: parent.width - parent.height - 16
            height: parent.height
            spacing: 6

            Text {
                width: parent.width
                text: mediaPanel.title !== "" ? mediaPanel.title : "Nothing playing"
                color: mediaPanel.theme.pal.fg
                font.pixelSize: 15
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: mediaPanel.artist !== "" ? mediaPanel.artist : "Open a media app to play"
                color: mediaPanel.theme.fgA(0.62)
                font.pixelSize: 12
                elide: Text.ElideRight
            }

            Item {
                width: parent.width
                height: 16

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 5
                    radius: 3
                    color: mediaPanel.theme.fgA(0.12)
                }

                Rectangle {
                    id: progFill
                    anchors.verticalCenter: parent.verticalCenter
                    width: mediaPanel.lengthSec > 0 ? parent.width * Math.max(0, Math.min(1, mediaPanel.positionSec / mediaPanel.lengthSec)) : 0
                    height: 5
                    radius: 3
                    Behavior on width { enabled: mediaPanel.visible; NumberAnimation { duration: 500; easing.type: Easing.Linear } }
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: mediaPanel.theme.pal.accent }
                        GradientStop { position: 1.0; color: mediaPanel.theme.pal.accent2 }
                    }
                }

                Rectangle {
                    visible: mediaPanel.lengthSec > 0
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(parent.width - width, progFill.width - width / 2))
                    width: 11
                    height: 11
                    radius: 6
                    color: mediaPanel.theme.pal.fg
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: mediaPanel.lengthSec > 0
                    onClicked: function(m) {
                        var sec = Math.max(0, Math.min(mediaPanel.lengthSec, (m.x / width) * mediaPanel.lengthSec))
                        mediaPanel.mediaCommand(["position", String(Math.floor(sec))])
                    }
                }
            }

            Row {
                width: parent.width
                Text {
                    text: mediaPanel.theme.fmtTime(mediaPanel.positionSec)
                    color: mediaPanel.theme.fgA(0.55)
                    font.pixelSize: 10
                    width: parent.width / 2
                }
                Text {
                    text: mediaPanel.theme.fmtTime(mediaPanel.lengthSec)
                    color: mediaPanel.theme.fgA(0.55)
                    font.pixelSize: 10
                    width: parent.width / 2
                    horizontalAlignment: Text.AlignRight
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10

                Rectangle {
                    width: 46
                    height: 32
                    radius: mediaPanel.theme.cr(height)
                    opacity: mediaPanel.canPrev ? 1 : 0.35
                    color: (mediaPanel.canPrev && prevMouseArea.containsMouse) ? mediaPanel.theme.fgA(0.14) : mediaPanel.theme.fgA(0.07)
                    border.width: 1
                    border.color: mediaPanel.theme.fgA(0.09)
                    Behavior on color { ColorAnimation { duration: mediaPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                    ShellIcon { anchors.centerIn: parent; size: 16; kind: "prev"; iconColor: mediaPanel.theme.pal.fg }
                    MouseArea { id: prevMouseArea; anchors.fill: parent; enabled: mediaPanel.canPrev; hoverEnabled: true; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: mediaPanel.mediaCommand(["previous"]) }
                }

                Rectangle {
                    width: 62
                    height: 32
                    radius: mediaPanel.theme.cr(height)
                    color: mediaPanel.playing ? "transparent" : (playMouseArea.containsMouse ? mediaPanel.theme.fgA(0.18) : mediaPanel.theme.fgA(0.10))
                    border.width: mediaPanel.playing ? 0 : 1
                    border.color: mediaPanel.theme.fgA(0.12)
                    Behavior on color { ColorAnimation { duration: mediaPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        opacity: mediaPanel.playing ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: mediaPanel.theme.tFade(); easing.type: Easing.OutCubic } }
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: mediaPanel.theme.pal.accent }
                            GradientStop { position: 1.0; color: mediaPanel.theme.pal.accent2 }
                        }
                    }

                    ShellIcon {
                        anchors.centerIn: parent
                        size: 16
                        kind: mediaPanel.playing ? "pause" : "play"
                        iconColor: mediaPanel.playing ? mediaPanel.theme.pal.bg : mediaPanel.theme.pal.fg
                    }
                    MouseArea { id: playMouseArea; anchors.fill: parent; hoverEnabled: true; onClicked: mediaPanel.mediaCommand(["play-pause"]) }
                }

                Rectangle {
                    width: 46
                    height: 32
                    radius: mediaPanel.theme.cr(height)
                    opacity: mediaPanel.canNext ? 1 : 0.35
                    color: (mediaPanel.canNext && nextMouseArea.containsMouse) ? mediaPanel.theme.fgA(0.14) : mediaPanel.theme.fgA(0.07)
                    border.width: 1
                    border.color: mediaPanel.theme.fgA(0.09)
                    Behavior on color { ColorAnimation { duration: mediaPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                    ShellIcon { anchors.centerIn: parent; size: 16; kind: "next"; iconColor: mediaPanel.theme.pal.fg }
                    MouseArea { id: nextMouseArea; anchors.fill: parent; enabled: mediaPanel.canNext; hoverEnabled: true; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: mediaPanel.mediaCommand(["next"]) }
                }
            }
        }
        }

        // Synced / plain lyrics below the player
        Rectangle {
            visible: mediaPanel.lyrics.length > 0 || mediaPanel.lyricsLoading
            width: parent.width
            height: Math.max(0, parent.height - 132)
            radius: mediaPanel.theme.cr(14)
            color: mediaPanel.theme.fgA(0.04)
            border.width: 1
            border.color: mediaPanel.theme.fgA(0.07)

            Text {
                anchors.centerIn: parent
                visible: mediaPanel.lyrics.length === 0
                text: "Fetching lyrics…"
                color: mediaPanel.theme.fgA(0.5)
                font.pixelSize: 12
            }

            ListView {
                id: lyricsList
                anchors.fill: parent
                anchors.margins: 10
                visible: mediaPanel.lyrics.length > 0
                clip: true
                spacing: 6
                model: mediaPanel.lyrics
                currentIndex: mediaPanel.activeLyricIndex
                highlightRangeMode: mediaPanel.lyricsSynced ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
                preferredHighlightBegin: height / 2 - 12
                preferredHighlightEnd: height / 2 + 12
                highlightMoveDuration: 300

                delegate: Text {
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: index === mediaPanel.activeLyricIndex
                    width: lyricsList.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.text
                    wrapMode: Text.WordWrap
                    color: isCurrent ? mediaPanel.theme.pal.fg : mediaPanel.theme.fgA(0.30)
                    font.pixelSize: isCurrent ? 15 : 11
                    font.weight: isCurrent ? Font.Bold : Font.Normal
                    Behavior on color { ColorAnimation { duration: mediaPanel.theme.tFade(); easing.type: Easing.OutCubic } }

                    MouseArea {
                        anchors.fill: parent
                        enabled: mediaPanel.lyricsSynced && modelData.t >= 0
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: mediaPanel.mediaCommand(["position", String(Math.floor(modelData.t))])
                    }
                }
            }
        }
    }
}
