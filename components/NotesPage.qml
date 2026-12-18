import QtQuick
import Quickshell

Item {
    id: notesPanel

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int notesW
    required property int notesH
    required property string savedNotesText

    property string notesMsg: ""
    readonly property real editImplicitHeight: notesEdit.implicitHeight

    // === Signals ===
    signal saveNotes(string text)
    signal stepToPage(string pg)
    signal backRequested()

    anchors.top: parent.top
    anchors.topMargin: 16
    anchors.horizontalCenter: parent.horizontalCenter
    width: notesW - 32
    height: notesH - 32
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !notesPanel.snap
        SequentialAnimation {
            PauseAnimation { duration: notesPanel.theme.dur(notesPanel.shown ? 110 : 0) }
            NumberAnimation {
                duration: notesPanel.theme.tPanel(notesPanel.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: notesPanel.shown ? notesPanel.theme.curveEnter : notesPanel.theme.curveExit
            }
        }
    }

    function flushNotes() {
        if (notesSaveTimer.running) {
            notesSaveTimer.stop()
            notesPanel.saveNotes(notesEdit.text)
        }
    }

    onShownChanged: {
        if (shown) Qt.callLater(notesEdit.forceActiveFocus)
        else flushNotes()
    }
    Component.onCompleted: if (shown) Qt.callLater(notesEdit.forceActiveFocus)
    Component.onDestruction: flushNotes()

    // === Child Timers & Items ===
    Timer {
        id: notesSaveTimer
        interval: 250
        repeat: false
        onTriggered: notesPanel.saveNotes(notesEdit.text)
    }

    Timer {
        id: notesMsgTimer
        interval: 1500
        repeat: false
        onTriggered: notesPanel.notesMsg = ""
    }

    Item {
        id: notesHead
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 38

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: "Notes"
                color: notesPanel.theme.pal.fg
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                text: notesPanel.notesMsg !== "" ? notesPanel.notesMsg
                    : (notesEdit.text.length > 0 ? notesEdit.text.length + " characters" : "Auto-saves as you type")
                color: notesPanel.notesMsg !== "" ? notesPanel.theme.pal.accent : notesPanel.theme.fgA(0.55)
                font.pixelSize: 11
            }
        }

        // Reserve space on the right for the overlay SegmentedTabs pill
        Item {
            id: notesTabs
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 128
            height: 32
        }

        Rectangle {
            visible: notesEdit.text.length > 0
            anchors.right: notesTabs.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: 32
            width: notesBtns.implicitWidth + 8
            radius: notesPanel.theme.cr(height)
            color: notesPanel.theme.fgA(0.05)
            border.width: 1
            border.color: notesPanel.theme.fgA(0.08)

            Row {
                id: notesBtns
                anchors.centerIn: parent
                spacing: 0

                Repeater {
                    model: [
                        { t: "Copy",  a: "copy" },
                        { t: "Clear", a: "clear" }
                    ]
                    delegate: Rectangle {
                        id: nbtn
                        required property var modelData
                        height: 26
                        width: nbtnText.implicitWidth + 24
                        radius: notesPanel.theme.cr(height)
                        color: nbMa.containsMouse ? notesPanel.theme.acA(0.20) : "transparent"
                        Behavior on color { ColorAnimation { duration: notesPanel.theme.tHover(); easing.type: Easing.OutCubic } }

                        Text {
                            id: nbtnText
                            anchors.centerIn: parent
                            text: nbtn.modelData.t
                            color: nbMa.containsMouse ? notesPanel.theme.pal.fg : notesPanel.theme.fgA(0.7)
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: nbMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (nbtn.modelData.a === "copy") {
                                    Quickshell.execDetached(["wl-copy", "--", notesEdit.text])
                                    notesPanel.notesMsg = "Copied to clipboard"
                                    notesMsgTimer.restart()
                                } else {
                                    notesEdit.text = ""
                                    notesPanel.saveNotes("")
                                    notesEdit.forceActiveFocus()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.top: notesHead.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        radius: Math.min(notesPanel.theme.ird.r, 12)
        color: notesPanel.theme.fgA(0.045)
        border.width: 1
        border.color: notesEdit.activeFocus ? notesPanel.theme.acA(0.45) : notesPanel.theme.fgA(0.09)

        Flickable {
            id: notesFlick
            anchors.fill: parent
            anchors.margins: 10
            contentWidth: width
            contentHeight: Math.max(height, notesEdit.implicitHeight)
            clip: true

            TextEdit {
                id: notesEdit
                width: notesFlick.width
                height: Math.max(notesFlick.height, implicitHeight)
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                color: notesPanel.theme.pal.fg
                selectionColor: notesPanel.theme.acA(0.35)
                selectedTextColor: notesPanel.theme.pal.fg
                font.pixelSize: 13
                text: notesPanel.savedNotesText
                onTextChanged: if (text !== notesPanel.savedNotesText) notesSaveTimer.restart()
                Keys.onEscapePressed: { notesPanel.saveNotes(notesEdit.text); notesPanel.backRequested() }
                Keys.onTabPressed: { notesPanel.saveNotes(notesEdit.text); notesPanel.stepToPage("shelf") }
                Keys.onBacktabPressed: { notesPanel.saveNotes(notesEdit.text); notesPanel.stepToPage("shelf") }
            }

            Text {
                visible: notesEdit.text === ""
                text: "Write a quick note... (auto-saves)"
                color: notesPanel.theme.fgA(0.38)
                font.pixelSize: 13
            }
        }
    }
}
