import QtQuick
import Quickshell.Widgets

Item {
    id: mediaIsland

    // === Properties ===
    required property var theme
    required property bool shown
    required property bool snap
    required property int targetWidth
    required property int targetHeight
    required property bool playing
    property bool canPrev: true
    property bool canNext: true
    required property string title
    required property string artist
    required property string artUrl
    required property real lengthSec
    required property real positionSec

    property int artS: Math.max(0, Math.min(height, 56))

    // === Signals ===
    signal mediaCommand(var args)

    anchors.centerIn: parent
    width: Math.min(targetWidth - 28, 420)
    height: targetHeight - 20
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !mediaIsland.snap
        NumberAnimation { duration: mediaIsland.theme.tFade(); easing.type: Easing.OutCubic }
    }

    // === Child Items ===
    Item {
        id: miBody
        anchors.fill: parent

        ClippingRectangle {
            id: mediaArtBox
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: mediaIsland.artS
            height: mediaIsland.artS
            radius: Math.min(mediaIsland.theme.ird.r, 12)
            color: mediaIsland.theme.fgA(0.08)

            ShellIcon {
                anchors.centerIn: parent
                size: 20
                iconScale: 1.25
                visible: mediaArtImage.status !== Image.Ready
                kind: "media"
                iconColor: mediaIsland.theme.fgA(0.5)
            }

            Image {
                id: mediaArtImage
                anchors.fill: parent
                source: mediaIsland.artUrl
                sourceSize.width: 128
                sourceSize.height: 128
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop
            }
        }

        Column {
            anchors.left: mediaArtBox.right
            anchors.leftMargin: 12
            anchors.right: mediaControlsRow.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -4
            spacing: 2

            Text {
                width: parent.width
                text: mediaIsland.title !== "" ? mediaIsland.title : "Playing"
                color: mediaIsland.theme.pal.fg
                font.pixelSize: 13
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: mediaIsland.artist
                color: mediaIsland.theme.fgA(0.62)
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        // Minimalist transport controls above the progress bar, right of track name
        Row {
            id: mediaControlsRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -4
            spacing: 3

            Rectangle {
                width: 24
                height: 24
                radius: mediaIsland.theme.cr(height)
                opacity: mediaIsland.canPrev ? 1 : 0.3
                color: (mediaIsland.canPrev && prevMouseArea.containsMouse) ? mediaIsland.theme.fgA(0.12) : "transparent"
                Behavior on color { enabled: mediaIsland.visible; ColorAnimation { duration: mediaIsland.theme.tHover(); easing.type: Easing.OutCubic } }

                ShellIcon { anchors.centerIn: parent; size: 12; kind: "prev"; iconColor: mediaIsland.theme.fgA(0.85) }
                MouseArea {
                    id: prevMouseArea
                    anchors.fill: parent
                    enabled: mediaIsland.canPrev
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mediaIsland.mediaCommand(["previous"])
                }
            }

            Rectangle {
                width: 28
                height: 28
                radius: mediaIsland.theme.cr(height)
                color: mediaIsland.playing
                    ? (playMouseArea.containsMouse ? mediaIsland.theme.acA(0.30) : mediaIsland.theme.acA(0.20))
                    : (playMouseArea.containsMouse ? mediaIsland.theme.fgA(0.16) : mediaIsland.theme.fgA(0.08))
                border.width: 1
                border.color: mediaIsland.playing ? mediaIsland.theme.acA(0.45) : mediaIsland.theme.fgA(0.10)
                Behavior on color { enabled: mediaIsland.visible; ColorAnimation { duration: mediaIsland.theme.tHover(); easing.type: Easing.OutCubic } }

                ShellIcon {
                    anchors.centerIn: parent
                    size: 12
                    kind: mediaIsland.playing ? "pause" : "play"
                    iconColor: mediaIsland.playing ? mediaIsland.theme.pal.accent : mediaIsland.theme.pal.fg
                }
                MouseArea {
                    id: playMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mediaIsland.mediaCommand(["play-pause"])
                }
            }

            Rectangle {
                width: 24
                height: 24
                radius: mediaIsland.theme.cr(height)
                opacity: mediaIsland.canNext ? 1 : 0.3
                color: (mediaIsland.canNext && nextMouseArea.containsMouse) ? mediaIsland.theme.fgA(0.12) : "transparent"
                Behavior on color { enabled: mediaIsland.visible; ColorAnimation { duration: mediaIsland.theme.tHover(); easing.type: Easing.OutCubic } }

                ShellIcon { anchors.centerIn: parent; size: 12; kind: "next"; iconColor: mediaIsland.theme.fgA(0.85) }
                MouseArea {
                    id: nextMouseArea
                    anchors.fill: parent
                    enabled: mediaIsland.canNext
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mediaIsland.mediaCommand(["next"])
                }
            }
        }
    }

    // Progress line
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: mediaIsland.artS + 12
        anchors.right: parent.right
        height: 3
        radius: 2
        color: mediaIsland.theme.fgA(0.12)

        Rectangle {
            width: mediaIsland.lengthSec > 0 ? parent.width * Math.max(0, Math.min(1, mediaIsland.positionSec / mediaIsland.lengthSec)) : 0
            height: parent.height
            radius: 2
            Behavior on width { enabled: mediaIsland.visible; NumberAnimation { duration: 500; easing.type: Easing.Linear } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: mediaIsland.theme.pal.accent }
                GradientStop { position: 1.0; color: mediaIsland.theme.pal.accent2 }
            }
        }
    }
}
