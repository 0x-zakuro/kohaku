import QtQuick
import Quickshell
import Quickshell.Wayland

Variants {
    id: wallpaperLayer

    // === Properties ===
    required property string wallpaperPath
    required property int animDuration

    model: Quickshell.screens

    // === Child Items ===
    PanelWindow {
        id: wallWin
        required property var modelData

        property string url: wallpaperLayer.wallpaperPath !== ""
            ? "file://" + wallpaperLayer.wallpaperPath.replace(/^~(?=\/|$)/, Quickshell.env("HOME")).split("/").map(encodeURIComponent).join("/")
            : ""
        property bool useB: false

        screen: modelData
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "island-wallpaper"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        visible: wallpaperLayer.wallpaperPath !== ""
        color: "black"

        onUrlChanged: load()
        Component.onCompleted: load()

        // === JS Helpers ===
        // Load into the hidden image, then slide it in from a random side
        function load() {
            var next = useB ? imgA : imgB
            if (url === "") return
            if (String(next.source) === url) reveal(next)
            else next.source = url
        }

        function reveal(img) {
            if (img.status !== Image.Ready || String(img.source) !== url) return
            var old = img === imgA ? imgB : imgA
            useB = img === imgB

            if (slideTransition.running) slideTransition.complete()

            // 0 = from right, 1 = from left, 2 = from bottom, 3 = from top
            var d = Math.floor(Math.random() * 4)
            slideTransition.sx = d === 0 ? width : (d === 1 ? -width : 0)
            slideTransition.sy = d === 2 ? height : (d === 3 ? -height : 0)

            old.z = 0
            img.z = 1
            img.x = slideTransition.sx
            img.y = slideTransition.sy
            img.opacity = 1
            img.scale = 1
            slideTransition.newImg = img
            slideTransition.oldImg = old
            slideTransition.start()
        }

        // === Transitions & Images ===
        ParallelAnimation {
            id: slideTransition
            property Item newImg
            property Item oldImg
            property real sx: 0
            property real sy: 0

            NumberAnimation { target: slideTransition.newImg; property: "x"; to: 0; duration: wallpaperLayer.animDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
            NumberAnimation { target: slideTransition.newImg; property: "y"; to: 0; duration: wallpaperLayer.animDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
            NumberAnimation { target: slideTransition.oldImg; property: "x"; to: -slideTransition.sx * 0.3; duration: wallpaperLayer.animDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
            NumberAnimation { target: slideTransition.oldImg; property: "y"; to: -slideTransition.sy * 0.3; duration: wallpaperLayer.animDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
            onFinished: if (oldImg) oldImg.source = ""
        }

        Image {
            id: imgA
            width: parent.width
            height: parent.height
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize.width: wallWin.modelData.width
            sourceSize.height: wallWin.modelData.height
            opacity: 0
            onStatusChanged: wallWin.reveal(imgA)
        }

        Image {
            id: imgB
            width: parent.width
            height: parent.height
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize.width: wallWin.modelData.width
            sourceSize.height: wallWin.modelData.height
            opacity: 0
            onStatusChanged: wallWin.reveal(imgB)
        }
    }
}
