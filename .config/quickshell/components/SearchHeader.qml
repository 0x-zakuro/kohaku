import QtQuick

Item {
    id: searchHeader

    // === Properties ===
    required property var theme
    required property bool snap
    required property string page
    required property string searchQuery
    required property int expandedWidth
    required property int launchWidth
    required property real pillWidth
    required property real pillTopLeftRadius
    required property real pillTopRightRadius
    required property bool isLauncher
    required property bool isNotif
    required property bool isApp
    required property bool isWall
    required property bool isCarousel
    required property bool hasSearch
    required property int itemCount
    required property int notifCount
    required property int clipCount
    required property var appPages

    property string appPg: "theme" // Keeps the last appearance page so text doesn't flip while fading out

    // === Signals ===
    signal searchQueryEdited(string query)
    signal stepToPage(string pg)
    signal gotoAppPage(string pg)
    signal clearAction()
    signal moveSelection(int step)
    signal tabSwitch(int dir)
    signal cycleWallTimer()
    signal toggleDarkLight()
    signal activateSelected()
    signal backRequested()

    anchors.fill: parent

    onPageChanged: {
        if (appPages.indexOf(page) >= 0) appPg = page
    }

    onSearchQueryChanged: {
        if (searchInput.text !== searchQuery) searchInput.text = searchQuery
    }

    // === JS Helpers ===
    function focusInput() {
        searchInput.forceActiveFocus()
    }

    // === Child Items ===
    // Shared header: Apps / Clipboard / Notifications
    Item {
        id: launchHeader
        width: searchHeader.launchWidth - 32
        x: (parent.width - width) / 2
        y: 16
        height: 38
        property bool shown: searchHeader.isLauncher || searchHeader.isNotif
        opacity: shown ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: !searchHeader.snap
            SequentialAnimation {
                PauseAnimation { duration: searchHeader.theme.dur(launchHeader.shown ? 110 : 0) }
                NumberAnimation {
                    duration: searchHeader.theme.tPanel(launchHeader.shown)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: launchHeader.shown ? searchHeader.theme.curveEnter : searchHeader.theme.curveExit
                }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: searchHeader.isNotif ? "Notifications"
                    : (searchHeader.page === "clipboard" ? "Clipboard"
                    : (searchHeader.page === "terminal" ? "Terminal" : "Apps"))
                color: searchHeader.theme.pal.fg
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                text: searchHeader.isNotif
                    ? (searchHeader.searchQuery !== "" ? searchHeader.notifCount + " results"
                        : (searchHeader.notifCount > 0 ? searchHeader.notifCount + (searchHeader.notifCount === 1 ? " notification" : " notifications") : "All caught up"))
                    : (searchHeader.searchQuery !== "" ? searchHeader.itemCount + " results"
                        : (searchHeader.page === "clipboard" ? searchHeader.itemCount + " items"
                        : (searchHeader.page === "terminal" ? searchHeader.itemCount + " commands" : searchHeader.itemCount + " apps")))
                color: searchHeader.theme.fgA(0.55)
                font.pixelSize: 11
            }
        }

        SegmentedTabs {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            theme: searchHeader.theme
            current: searchHeader.page
            tabs: [
                { t: "Apps", p: "launcher" },
                { t: "Clipboard", p: "clipboard" },
                { t: "Terminal", p: "terminal" },
                { t: "Notifs", p: "notifications" }
            ]
            onSelected: function(v) { searchHeader.stepToPage(v) }
        }
    }

    // Appearance header: Theme / Wallpaper / Layout / Animation
    Item {
        id: appHeader
        width: Math.min(searchHeader.expandedWidth - 32, 790)
        x: (parent.width - width) / 2
        y: 16
        height: 38
        property bool shown: searchHeader.isApp
        opacity: shown ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: !searchHeader.snap
            SequentialAnimation {
                PauseAnimation { duration: searchHeader.theme.dur(appHeader.shown ? 110 : 0) }
                NumberAnimation {
                    duration: searchHeader.theme.tPanel(appHeader.shown)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: appHeader.shown ? searchHeader.theme.curveEnter : searchHeader.theme.curveExit
                }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: searchHeader.appPg === "wallpaper" ? "Wallpaper"
                    : (searchHeader.appPg === "layout" ? "Layout"
                    : (searchHeader.appPg === "anim" ? "Animation" : "Theme"))
                color: searchHeader.theme.pal.fg
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                text: searchHeader.appPg === "theme"
                    ? (searchHeader.searchQuery !== "" ? searchHeader.itemCount + " results" : searchHeader.itemCount + " themes")
                    : (searchHeader.appPg === "wallpaper"
                        ? (searchHeader.searchQuery !== "" ? searchHeader.itemCount + " results" : searchHeader.itemCount + " wallpapers")
                        : (searchHeader.appPg === "layout" ? "Shape, size and placement" : "Animation speed"))
                color: searchHeader.theme.fgA(0.55)
                font.pixelSize: 11
            }
        }

        SegmentedTabs {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            theme: searchHeader.theme
            current: searchHeader.page
            tabs: [
                { t: "Theme", p: "theme" },
                { t: "Wallpaper", p: "wallpaper" },
                { t: "Layout", p: "layout" },
                { t: "Animation", p: "anim" }
            ]
            onSelected: function(v) { searchHeader.gotoAppPage(v) }
        }
    }

    // Clear all notifications / clipboard history (right of search bar)
    Rectangle {
        id: navClear
        x: searchBar.x + searchBar.width + 8
        y: searchBar.y
        width: 60
        height: searchBar.height
        radius: searchHeader.theme.cr(height)
        visible: searchBar.clearGap > 0 && searchBar.opacity > 0
        opacity: searchBar.opacity
        color: navClearMa.containsMouse ? Qt.alpha(searchHeader.theme.danger, 0.22) : searchHeader.theme.fgA(0.07)
        border.width: 1
        border.color: navClearMa.containsMouse ? Qt.alpha(searchHeader.theme.danger, 0.7) : searchHeader.theme.fgA(0.10)

        Behavior on color { ColorAnimation { duration: searchHeader.theme.tHover(); easing.type: Easing.OutCubic } }

        Text {
            anchors.centerIn: parent
            text: "Clear"
            color: navClearMa.containsMouse ? searchHeader.theme.danger : searchHeader.theme.fgA(0.8)
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: navClearMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: searchHeader.clearAction()
        }
    }

    // Search bar (wallpaper, theme, launcher, clipboard, notifications)
    Rectangle {
        id: searchBar
        property int edge: 15
        property int topM: (searchHeader.isLauncher || searchHeader.isNotif || searchHeader.isCarousel) ? 62 : 18
        property real leftInset: searchHeader.theme.curveInset(searchHeader.pillTopLeftRadius, topM, edge)
        property real rightInset: searchHeader.theme.curveInset(searchHeader.pillTopRightRadius, topM, edge)
        property real avail: searchHeader.pillWidth - leftInset - rightInset
        property real clearGap: ((searchHeader.isNotif && searchHeader.notifCount > 0)
            || (searchHeader.isLauncher && searchHeader.page === "clipboard" && searchHeader.clipCount > 0)) ? 68 : 0
        property bool shown: searchHeader.hasSearch

        width: Math.max(0, Math.min(avail, (searchHeader.isLauncher || searchHeader.isNotif) ? searchHeader.launchWidth - 30 : 790) - clearGap)
        x: leftInset + (avail - width - clearGap) / 2
        y: topM
        height: 34
        radius: searchHeader.theme.cr(height)
        color: searchHeader.theme.fgA(0.07)
        border.width: 1
        border.color: searchInput.activeFocus ? searchHeader.theme.acA(0.8) : searchHeader.theme.fgA(0.10)
        opacity: shown ? 1 : 0
        visible: opacity > 0

        Behavior on border.color { ColorAnimation { duration: searchHeader.theme.tHover(); easing.type: Easing.OutCubic } }
        Behavior on opacity {
            enabled: !searchHeader.snap
            SequentialAnimation {
                PauseAnimation { duration: searchHeader.theme.dur(searchBar.shown ? 110 : 0) }
                NumberAnimation {
                    duration: searchHeader.theme.tPanel(searchBar.shown)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: searchBar.shown ? searchHeader.theme.curveEnter : searchHeader.theme.curveExit
                }
            }
        }

        ShellIcon {
            anchors.left: parent.left
            anchors.leftMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            kind: "search"
            iconColor: searchInput.activeFocus ? searchHeader.theme.pal.accent : searchHeader.theme.fgA(0.5)
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 18
            radius: 5
            color: searchHeader.theme.fgA(0.08)

            Text {
                anchors.centerIn: parent
                text: "esc"
                color: searchHeader.theme.fgA(0.55)
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }
        }

        TextInput {
            id: searchInput
            anchors.fill: parent
            anchors.leftMargin: 36
            anchors.rightMargin: 46
            verticalAlignment: TextInput.AlignVCenter
            color: searchHeader.theme.pal.fg
            font.pixelSize: 13
            clip: true
            focus: searchHeader.hasSearch
            text: searchHeader.searchQuery

            onTextChanged: {
                if (searchHeader.searchQuery !== text) {
                    searchHeader.searchQueryEdited(text)
                }
            }

            // Carousels: left/right move selection. Launcher: left/right move the text cursor.
            Keys.onLeftPressed: function(e) { if (searchHeader.isCarousel) searchHeader.moveSelection(-1); else e.accepted = false }
            Keys.onRightPressed: function(e) { if (searchHeader.isCarousel) searchHeader.moveSelection(1); else e.accepted = false }
            Keys.onTabPressed: searchHeader.tabSwitch(1)
            Keys.onBacktabPressed: searchHeader.tabSwitch(-1)
            Keys.onUpPressed: function(e) { if (searchHeader.isLauncher || searchHeader.isNotif || searchHeader.isCarousel) searchHeader.moveSelection(-1); else e.accepted = false }
            Keys.onDownPressed: function(e) { if (searchHeader.isLauncher || searchHeader.isNotif || searchHeader.isCarousel) searchHeader.moveSelection(1); else e.accepted = false }
            Keys.onSpacePressed: function(e) { if (searchHeader.isWall) searchHeader.cycleWallTimer(); else if (searchHeader.page === "theme") searchHeader.toggleDarkLight(); else e.accepted = false }
            Keys.onReturnPressed: searchHeader.activateSelected()
            Keys.onEnterPressed: searchHeader.activateSelected()
            Keys.onEscapePressed: { searchHeader.searchQueryEdited(""); searchHeader.backRequested() }

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                color: searchHeader.theme.fgA(0.45)
                font.pixelSize: 13
                text: searchHeader.page === "clipboard" ? "Search clipboard..."
                    : (searchHeader.page === "terminal" ? "Search terminal history..."
                    : (searchHeader.isNotif ? "Search notifications..."
                    : (searchHeader.isLauncher ? "Search apps..."
                    : (searchHeader.isWall ? "Search wallpapers..." : "Search themes..."))))
                visible: searchInput.text === ""
            }
        }
    }
}
