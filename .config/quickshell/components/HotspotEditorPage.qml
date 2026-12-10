import QtQuick

Column {
    id: hsEdit

    // === Properties ===
    required property var theme
    required property bool shown
    required property string hotspotSsid
    required property string hotspotPass

    property string hint: "Enter: next / save    Esc: cancel"

    // === Signals ===
    signal saveRequested(string ssid, string pass)
    signal cancelRequested()

    anchors.centerIn: parent
    width: parent.width - 28
    spacing: 8
    opacity: shown ? 1 : 0
    visible: shown || opacity > 0

    Behavior on opacity {
        NumberAnimation { duration: hsEdit.theme.tFade(); easing.type: Easing.OutCubic }
    }

    onShownChanged: {
        if (shown) {
            hsName.text = hotspotSsid
            hsPass.text = hotspotPass
            hsMsg.text = hint
            Qt.callLater(function() { hsName.forceActiveFocus() })
        }
    }

    // === JS Helpers ===
    function save() {
        var n = hsName.text.trim()
        var p = hsPass.text
        if (n === "") { hsMsg.text = "Name can't be empty"; return }
        if (p.length < 8) { hsMsg.text = "Password needs 8 or more characters"; return }
        saveRequested(n, p)
    }

    // === Child Items ===
    Rectangle {
        width: parent.width
        height: 34
        radius: hsEdit.theme.cr(height)
        color: hsEdit.theme.fgA(0.07)
        border.width: 1
        border.color: hsName.activeFocus ? hsEdit.theme.pal.accent : hsEdit.theme.fgA(0.12)
        Behavior on border.color { ColorAnimation { duration: hsEdit.theme.tHover(); easing.type: Easing.OutCubic } }

        TextInput {
            id: hsName
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            color: hsEdit.theme.pal.fg
            font.pixelSize: 13
            clip: true
            onTextChanged: if (hsMsg.text !== hsEdit.hint) hsMsg.text = hsEdit.hint
            Keys.onReturnPressed: hsPass.forceActiveFocus()
            Keys.onEnterPressed: hsPass.forceActiveFocus()
            Keys.onDownPressed: hsPass.forceActiveFocus()
            Keys.onEscapePressed: hsEdit.cancelRequested()
        }

        Text {
            anchors.fill: parent
            anchors.leftMargin: 14
            verticalAlignment: Text.AlignVCenter
            text: "Hotspot name"
            color: hsEdit.theme.fgA(0.45)
            font.pixelSize: 13
            visible: hsName.text === ""
        }
    }

    Rectangle {
        width: parent.width
        height: 34
        radius: hsEdit.theme.cr(height)
        color: hsEdit.theme.fgA(0.07)
        border.width: 1
        border.color: hsPass.activeFocus ? hsEdit.theme.pal.accent : hsEdit.theme.fgA(0.12)
        Behavior on border.color { ColorAnimation { duration: hsEdit.theme.tHover(); easing.type: Easing.OutCubic } }

        TextInput {
            id: hsPass
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            color: hsEdit.theme.pal.fg
            font.pixelSize: 13
            clip: true
            onTextChanged: if (hsMsg.text !== hsEdit.hint) hsMsg.text = hsEdit.hint
            Keys.onReturnPressed: hsEdit.save()
            Keys.onEnterPressed: hsEdit.save()
            Keys.onUpPressed: hsName.forceActiveFocus()
            Keys.onEscapePressed: hsEdit.cancelRequested()
        }

        Text {
            anchors.fill: parent
            anchors.leftMargin: 14
            verticalAlignment: Text.AlignVCenter
            text: "Password (8 or more characters)"
            color: hsEdit.theme.fgA(0.45)
            font.pixelSize: 13
            visible: hsPass.text === ""
        }
    }

    Text {
        id: hsMsg
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: hsEdit.theme.fgA(0.55)
        font.pixelSize: 11
        text: hsEdit.hint
    }
}
