import QtQuick
import Quickshell
import Quickshell.Wayland

Variants {
    id: idleDimLayer

    // === Properties ===
    required property bool dimmed
    required property bool locked

    model: Quickshell.screens

    // === Child Items ===
    PanelWindow {
        id: dimWin
        required property var modelData

        screen: modelData
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "island-dim"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: Region {} // Empty input region: clicks and keys pass straight through
        visible: dimRect.opacity > 0

        Rectangle {
            id: dimRect
            anchors.fill: parent
            color: "black"
            opacity: idleDimLayer.dimmed && !idleDimLayer.locked ? 0.55 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: idleDimLayer.dimmed ? 1200 : 150
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
