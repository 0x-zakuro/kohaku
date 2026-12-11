import QtQuick

Item {
    id: netPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int netW
    required property int expandedHeight
    required property int rowHeight
    required property string page
    required property var items
    required property int selected
    required property bool wifiPassMode
    required property string wifiTarget
    required property string netStatus
    required property bool scanning

    // === Signals ===
    signal hovered(int index)
    signal activated(int index)
    signal submitPassword(string password)
    signal backRequested()

    anchors.centerIn: parent
    width: netW - 32
    height: expandedHeight - 28
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !netPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: netPanel.theme.dur(netPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: netPanel.theme.tPanel(netPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: netPanel.shown ? netPanel.theme.curveEnter : netPanel.theme.curveExit
            }
        }
    }

    // === JS Helpers ===
    function focusPasswordInput(clearText) {
        if (clearText) passInput.text = ""
        passInput.forceActiveFocus()
    }

    // === Child Items ===
    Row {
        id: netHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 24
        spacing: 8

        ShellIcon {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            kind: netPanel.page === "wifi" ? "wifi" : "bt"
            iconColor: netPanel.theme.pal.accent
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: netPanel.page === "wifi" ? "Wi-Fi Networks" : "Bluetooth Devices"
            color: netPanel.theme.pal.fg
            font.pixelSize: 14
            font.weight: Font.Bold
            width: parent.width * 0.5 - 24
            elide: Text.ElideRight
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: netPanel.netStatus !== "" ? netPanel.netStatus : "↵ connect   esc back"
            color: netPanel.netStatus.indexOf("Failed") >= 0 ? netPanel.theme.danger : netPanel.theme.pal.accent
            opacity: netPanel.netStatus !== "" ? 1 : 0.7
            font.pixelSize: 11
            width: parent.width * 0.5
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
        }
    }

    ListView {
        id: netLv
        anchors.top: netHeader.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        spacing: 4
        interactive: true
        visible: !netPanel.wifiPassMode
        model: (netPanel.page === "wifi" || netPanel.page === "bluetooth") ? netPanel.items : []
        currentIndex: netPanel.selected
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

        delegate: Rectangle {
            id: nrow
            required property var modelData
            required property int index
            property bool conn: modelData.inUse === true || modelData.connected === true

            width: ListView.view.width
            height: netPanel.rowHeight - 4
            radius: netPanel.theme.cr(height)
            color: conn ? netPanel.theme.acA(0.14) : (index === netPanel.selected ? netPanel.theme.fgA(0.09) : netPanel.theme.fgA(0.04))
            border.width: 1
            border.color: index === netPanel.selected ? netPanel.theme.acA(0.65) : netPanel.theme.fgA(0.06)

            Behavior on color { enabled: netPanel.opacity === 1; ColorAnimation { duration: netPanel.theme.tHover(); easing.type: Easing.OutCubic } }

            ShellIcon {
                id: nIcon
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                kind: netPanel.page === "wifi" ? "wifi" : "bt"
                iconColor: nrow.conn ? netPanel.theme.pal.accent : netPanel.theme.fgA(0.6)
            }

            Text {
                anchors.left: nIcon.right
                anchors.leftMargin: 10
                anchors.right: statusLbl.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.label
                color: nrow.conn ? netPanel.theme.pal.accent : netPanel.theme.pal.fg
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Row {
                id: statusLbl
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                ShellIcon {
                    visible: netPanel.page === "wifi" && modelData.secured === true
                    anchors.verticalCenter: parent.verticalCenter
                    size: 12
                    kind: "lock"
                    iconColor: netPanel.theme.fgA(0.5)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: netPanel.page === "wifi"
                        ? ((modelData.inUse ? "Connected · " : "") + modelData.signal + "%")
                        : (modelData.connected ? "Connected" : "")
                    color: nrow.conn ? netPanel.theme.pal.accent : netPanel.theme.fgA(0.6)
                    font.pixelSize: 11
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: netPanel.hovered(index)
                onClicked: netPanel.activated(index)
            }
        }
    }

    Text {
        visible: !netPanel.wifiPassMode && netPanel.shown && netPanel.items.length === 0
        anchors.centerIn: netLv
        text: netPanel.scanning ? "Scanning..." : (netPanel.page === "wifi" ? "No networks found" : "No devices found")
        color: netPanel.theme.fgA(0.55)
        font.pixelSize: 13
    }

    Column {
        visible: netPanel.wifiPassMode
        anchors.top: netHeader.bottom
        anchors.topMargin: 10
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 8

        Text {
            text: "Password for " + netPanel.wifiTarget
            color: netPanel.theme.fgA(0.8)
            font.pixelSize: 12
            elide: Text.ElideRight
            width: parent.width
        }

        Rectangle {
            width: parent.width
            height: 38
            radius: netPanel.theme.cr(height)
            color: netPanel.theme.fgA(0.07)
            border.width: 1
            border.color: passInput.activeFocus ? netPanel.theme.pal.accent : netPanel.theme.fgA(0.12)
            Behavior on border.color { ColorAnimation { duration: netPanel.theme.tHover(); easing.type: Easing.OutCubic } }

            TextInput {
                id: passInput
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                color: netPanel.theme.pal.fg
                font.pixelSize: 13
                echoMode: TextInput.Password
                clip: true
                focus: netPanel.wifiPassMode

                Keys.onReturnPressed: if (text !== "") netPanel.submitPassword(text)
                Keys.onEnterPressed: if (text !== "") netPanel.submitPassword(text)
                Keys.onEscapePressed: netPanel.backRequested()
            }

            Text {
                anchors.fill: parent
                anchors.leftMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                text: "Enter Wi-Fi password..."
                color: netPanel.theme.fgA(0.45)
                font.pixelSize: 13
                visible: passInput.text === ""
            }
        }
    }
}
