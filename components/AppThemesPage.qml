import QtQuick

Item {
    id: appThemesPage

    // === Properties ===
    required property var theme
    required property bool snap
    required property var items
    required property int selected
    property string searchQuery: ""

    // === Signals ===
    signal hovered(int index)
    signal toggled(string appName, bool enabled)
    signal searchQueryEdited(string query)
    signal moveSelection(int step)
    signal activateSelected()
    signal backRequested()

    anchors.fill: parent
    anchors.margins: 12
    focus: true
    opacity: appThemesPage.snap ? 1 : 0
    visible: opacity > 0
    Keys.onEscapePressed: {
        if (searchInput.text !== "") searchInput.text = ""
        else appThemesPage.backRequested()
    }

    // Loader destroys/recreates this page on open, so animate opacity explicitly on completion
    NumberAnimation {
        id: enterAnim
        target: appThemesPage
        property: "opacity"
        from: 0
        to: 1
        duration: appThemesPage.theme.tPanel(true)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: appThemesPage.theme.curveEnter
    }
    Component.onCompleted: {
        if (!appThemesPage.snap) enterAnim.start()
        Qt.callLater(searchInput.forceActiveFocus)
    }

    onSearchQueryChanged: {
        if (searchInput.text !== searchQuery) searchInput.text = searchQuery
    }

    onItemsChanged: {
        var maxY = Math.max(0, appGrid.implicitHeight - appFlick.height)
        if (appFlick.contentY > maxY) appFlick.contentY = maxY
    }

    function focusSearch() {
        searchInput.forceActiveFocus()
    }

    onSelectedChanged: {
        var row = Math.floor(selected / 2)
        var rowY = row * 44
        if (rowY < appFlick.contentY) appFlick.contentY = rowY
        else if (rowY + 36 > appFlick.contentY + appFlick.height) appFlick.contentY = Math.max(0, rowY + 36 - appFlick.height)
    }

    // === Header & Search ===
    Row {
        id: appHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 38
        spacing: 10

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "App Themes"
            color: appThemesPage.theme.pal.fg
            font.pixelSize: 15
            font.weight: Font.Bold
        }

        Rectangle {
            width: parent.width - x
            height: 34
            anchors.verticalCenter: parent.verticalCenter
            radius: appThemesPage.theme.cr(height)
            color: appThemesPage.theme.fgA(0.06)
            border.width: 1
            border.color: searchInput.activeFocus ? appThemesPage.theme.acA(0.55) : appThemesPage.theme.fgA(0.1)

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: searchInput.text === ""
                text: "Search app themes..."
                color: appThemesPage.theme.fgA(0.45)
                font.pixelSize: 12
            }

            TextInput {
                id: searchInput
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                color: appThemesPage.theme.pal.fg
                selectionColor: appThemesPage.theme.acA(0.35)
                font.pixelSize: 12
                clip: true
                onTextChanged: appThemesPage.searchQueryEdited(text)
                Keys.onUpPressed: appThemesPage.moveSelection(appThemesPage.selected >= 2 ? -2 : 0)
                Keys.onDownPressed: appThemesPage.moveSelection(appThemesPage.selected + 2 < appThemesPage.items.length ? 2 : 0)
                Keys.onLeftPressed: function(event) {
                    if (text === "") appThemesPage.moveSelection(-1)
                    else event.accepted = false
                }
                Keys.onRightPressed: function(event) {
                    if (text === "") appThemesPage.moveSelection(1)
                    else event.accepted = false
                }
                Keys.onReturnPressed: appThemesPage.activateSelected()
                Keys.onEnterPressed: appThemesPage.activateSelected()
                Keys.onEscapePressed: {
                    if (text !== "") text = ""
                    else appThemesPage.backRequested()
                }
            }
        }
    }

    // === 2-Column App Grid ===
    Flickable {
        id: appFlick
        anchors.top: appHeader.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentWidth: width
        contentHeight: appGrid.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Behavior on contentY { enabled: appThemesPage.visible && !appThemesPage.snap; NumberAnimation { duration: appThemesPage.theme.tHover(); easing.type: Easing.OutCubic } }

        Grid {
            id: appGrid
            width: parent.width
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: appThemesPage.items ? appThemesPage.items.length : 0
                delegate: Rectangle {
                    required property int index
                    readonly property var appItem: appThemesPage.items[index] || ({ label: "", enabled: false })
                    readonly property bool sel: appThemesPage.selected === index
                    width: (appGrid.width - appGrid.columnSpacing) / 2
                    height: 36
                    radius: Math.min(appThemesPage.theme.ird.r, 10)
                    color: sel ? appThemesPage.theme.acA(0.16) : appThemesPage.theme.fgA(0.05)
                    border.width: 1
                    border.color: sel ? appThemesPage.theme.acA(0.55) : appThemesPage.theme.fgA(0.08)
                    scale: sel ? 1.0 : 0.985

                    Behavior on color { enabled: appThemesPage.visible && !appThemesPage.snap; ColorAnimation { duration: appThemesPage.theme.tHover(); easing.type: Easing.OutCubic } }
                    Behavior on border.color { enabled: appThemesPage.visible && !appThemesPage.snap; ColorAnimation { duration: appThemesPage.theme.tHover(); easing.type: Easing.OutCubic } }
                    Behavior on scale { enabled: appThemesPage.visible && !appThemesPage.snap; NumberAnimation { duration: appThemesPage.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: appThemesPage.theme.curveStandard } }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: appPill.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: appItem.label.replace(/-/g, " ")
                        color: appThemesPage.theme.pal.fg
                        font.pixelSize: 12
                        font.weight: sel ? Font.DemiBold : Font.Medium
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        id: appPill
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 18
                        radius: 9
                        color: appItem.enabled ? appThemesPage.theme.pal.accent : appThemesPage.theme.fgA(0.16)
                        Behavior on color { enabled: appThemesPage.visible && !appThemesPage.snap; ColorAnimation { duration: appThemesPage.theme.tHover(); easing.type: Easing.OutCubic } }

                        Rectangle {
                            width: 14
                            height: 14
                            radius: 7
                            y: 2
                            x: appItem.enabled ? parent.width - width - 2 : 2
                            color: appItem.enabled ? appThemesPage.theme.pal.bg : appThemesPage.theme.pal.fg
                            Behavior on x { enabled: appThemesPage.visible && !appThemesPage.snap; NumberAnimation { duration: appThemesPage.theme.tHover(); easing.type: Easing.OutCubic } }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: appThemesPage.hovered(index)
                        onClicked: {
                            searchInput.forceActiveFocus()
                            appThemesPage.toggled(appItem.label, !appItem.enabled)
                        }
                    }
                }
            }
        }
    }
}
