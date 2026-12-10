import QtQuick

Item {
    id: themeCar

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property string page
    required property var filteredThemes
    required property int selected
    required property string searchQuery
    required property string activePalette

    // === Signals ===
    signal hovered(int index)
    signal activated(int index)
    signal moveSelection(int step)

    anchors.bottom: parent.bottom
    anchors.bottomMargin: 15
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(parent.width - 30, 790)
    height: 150
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !themeCar.snap
        SequentialAnimation {
            PauseAnimation { duration: themeCar.theme.dur(themeCar.shown ? 110 : 0) }
            NumberAnimation {
                duration: themeCar.theme.tPanel(themeCar.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: themeCar.shown ? themeCar.theme.curveEnter : themeCar.theme.curveExit
            }
        }
    }

    // === Child Items ===
    ListView {
        id: themes
        width: parent.width
        height: 120
        clip: true
        orientation: ListView.Horizontal
        interactive: false
        spacing: 10
        model: themeCar.page === "theme" ? themeCar.filteredThemes : []
        currentIndex: themeCar.selected
        onCountChanged: currentIndex = Qt.binding(() => themeCar.selected)
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - 150) / 2
        preferredHighlightEnd: (width + 150) / 2
        highlightMoveDuration: 220

        delegate: Rectangle {
            id: tcard
            required property var modelData
            required property int index
            property bool sel: index === themeCar.selected

            width: 150
            height: 120
            radius: themeCar.theme.ird.r
            color: modelData.bg
            border.width: sel ? 2.5 : 1
            border.color: sel ? modelData.accent : modelData.hover
            opacity: sel ? 1 : 0.6
            scale: sel ? 1 : 0.92

            Behavior on opacity { NumberAnimation { duration: themeCar.theme.tFade(); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: themeCar.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: themeCar.theme.curveStandard } }

            Column {
                anchors.centerIn: parent
                width: parent.width - 28
                spacing: 8

                Rectangle {
                    width: parent.width
                    height: 24
                    radius: 7
                    color: modelData.hover
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        spacing: 6
                        Rectangle { width: 9; height: 9; radius: 5; color: modelData.accent; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle { width: 54; height: 5; radius: 3; color: modelData.fg; anchors.verticalCenter: parent.verticalCenter }
                    }
                }

                Rectangle { width: parent.width * 0.75; height: 5; radius: 3; color: modelData.fg; opacity: 0.45 }
                Rectangle { width: parent.width * 0.55; height: 5; radius: 3; color: modelData.fg; opacity: 0.25 }

                Rectangle {
                    width: parent.width
                    height: 8
                    radius: 4
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: modelData.accent }
                        GradientStop { position: 1.0; color: modelData.accent2 }
                    }
                }

                Text {
                    text: modelData.name
                    color: modelData.fg
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: parent.width
                }
            }

            Rectangle {
                visible: modelData.name === themeCar.activePalette
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 8
                width: 18
                height: 18
                radius: 9
                color: modelData.accent

                ShellIcon {
                    anchors.centerIn: parent
                    size: 12
                    kind: "check"
                    iconColor: modelData.bg
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: { themeCar.hovered(tcard.index); themeCar.activated(tcard.index) }
                onWheel: function(w) { themeCar.moveSelection(w.angleDelta.y < 0 ? 1 : -1) }
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        horizontalAlignment: Text.AlignLeft
        elide: Text.ElideRight
        color: themeCar.theme.fgA(0.85)
        font.pixelSize: 12
        font.weight: Font.DemiBold
        text: themeCar.filteredThemes[themeCar.selected]
            ? themeCar.filteredThemes[themeCar.selected].name
              + "   ·   " + (themeCar.selected + 1) + " / " + themeCar.filteredThemes.length
            : "No matches for \"" + themeCar.searchQuery + "\""
    }
}
