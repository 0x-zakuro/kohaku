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
            id: miArt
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
                visible: miImg.status !== Image.Ready
                kind: "media"
                iconColor: mediaIsland.theme.fgA(0.5)
            }

            Image {
                id: miImg
                anchors.fill: parent
                source: mediaIsland.artUrl
                sourceSize.width: 128
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
            }
        }

        Column {
            anchors.left: miArt.right
            anchors.leftMargin: 12
            anchors.right: miCtl.left
            anchors.rightMargin: 10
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

        Row {
            id: miCtl
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -4
            spacing: 4

            Repeater {
                model: ["prev", "toggle", "next"]
                delegate: Rectangle {
                    id: miBtn
                    required property string modelData
                    property bool main: modelData === "toggle"

                    anchors.verticalCenter: parent.verticalCenter
                    width: main ? 34 : 28
                    height: width
                    radius: mediaIsland.theme.cr(height)
                    color: main ? (miMa.containsMouse ? mediaIsland.theme.pal.accent2 : mediaIsland.theme.pal.accent)
                                : (miMa.containsMouse ? mediaIsland.theme.fgA(0.14) : "transparent")
                    Behavior on color { ColorAnimation { duration: mediaIsland.theme.tHover(); easing.type: Easing.OutCubic } }

                    ShellIcon {
                        anchors.centerIn: parent
                        size: 14
                        iconScale: 0.875
                        kind: miBtn.main ? (mediaIsland.playing ? "pause" : "play") : miBtn.modelData
                        iconColor: miBtn.main ? mediaIsland.theme.pal.bg : mediaIsland.theme.pal.fg
                    }

                    MouseArea {
                        id: miMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: mediaIsland.mediaCommand([miBtn.main ? "play-pause" : (miBtn.modelData === "prev" ? "previous" : "next")])
                    }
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
            Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.Linear } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: mediaIsland.theme.pal.accent }
                GradientStop { position: 1.0; color: mediaIsland.theme.pal.accent2 }
            }
        }
    }
}
