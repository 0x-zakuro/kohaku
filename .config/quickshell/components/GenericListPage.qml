import QtQuick

ListView {
    id: lv

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property bool isApp
    required property int expandedWidth
    required property int listHeight
    required property int rowHeight
    required property string page
    required property var items
    required property int selected
    required property var isActiveFn

    // === Signals ===
    signal hovered(int index)
    signal activated(int index)
    signal cycleIdleRequested(string act)

    readonly property string hdrTitle: page === "nightLight" ? "Night Light"
        : (page === "caffeine" ? "Caffeine"
        : (page === "wallTimer" ? "Cycle Wallpaper"
        : (page === "idleDim" ? "Dim Screen After"
        : (page === "idleLock" ? "Lock Screen After"
        : (page === "idleSuspend" ? "Suspend After"
        : (page === "idleLogout" ? "Logout After"
        : (page === "powerProfile" ? "Battery Profile" : "")))))))
    readonly property string hdrSub: page === "nightLight" ? "Color temperature"
        : (page === "caffeine" ? "Keep screen awake"
        : (page === "wallTimer" ? "Select interval"
        : (page === "powerProfile" ? "Select power mode"
        : (page.indexOf("idle") === 0 ? "Select timeout" : ""))))
    readonly property bool hasHdr: hdrTitle !== ""

    anchors.centerIn: parent
    anchors.verticalCenterOffset: isApp ? 26 : 0
    width: theme.isBar ? 280 : expandedWidth - 24
    height: listHeight + (hasHdr ? 44 : 0)
    clip: true
    interactive: false
    spacing: 0
    opacity: shown ? 1 : 0
    visible: opacity > 0
    model: items
    currentIndex: selected

    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

    header: hasHdr ? hdrComp : null
    Component {
        id: hdrComp
        Item {
            width: lv.width
            height: 44
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.top: parent.top
                spacing: 1
                Text {
                    text: lv.hdrTitle
                    color: lv.theme.pal.fg
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }
                Text {
                    text: lv.hdrSub
                    color: lv.theme.fgA(0.55)
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    Behavior on opacity {
        enabled: !lv.snap
        SequentialAnimation {
            PauseAnimation { duration: lv.theme.dur(lv.shown ? 110 : 0) }
            NumberAnimation {
                duration: lv.theme.tPanel(lv.shown)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: lv.shown ? lv.theme.curveEnter : lv.theme.curveExit
            }
        }
    }

    // === Delegate ===
    delegate: Item {
        id: mrow
        required property var modelData
        required property int index

        property bool sel: index === lv.selected
        property bool act: lv.isActiveFn(modelData)
        property bool hasIcon: modelData.icon !== undefined && modelData.icon !== ""
        property bool dangerous: modelData.act === "poweroff" || modelData.act === "reboot"

        width: ListView.view.width
        height: lv.rowHeight

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 2
            anchors.bottomMargin: 2
            radius: lv.theme.cr(height)
            color: mrow.act ? lv.theme.acA(0.16) : (mrow.sel ? lv.theme.fgA(0.09) : lv.theme.fgA(0.03))
            border.width: 1
            border.color: mrow.sel ? lv.theme.acA(0.65) : lv.theme.fgA(0.05)

            Behavior on color { enabled: lv.opacity === 1; ColorAnimation { duration: lv.theme.tHover(); easing.type: Easing.OutCubic } }
            Behavior on border.color { enabled: lv.opacity === 1; ColorAnimation { duration: lv.theme.tHover(); easing.type: Easing.OutCubic } }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: mrow.sel ? parent.height - 16 : 0
                radius: 2
                color: lv.theme.pal.accent
                Behavior on height { NumberAnimation { duration: lv.theme.tPop(); easing.type: Easing.BezierSpline; easing.bezierCurve: lv.theme.curveStandard } }
            }

            Rectangle {
                visible: mrow.hasIcon
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                radius: Math.min(lv.theme.ird.r, 9)
                color: mrow.sel ? lv.theme.acA(0.20) : lv.theme.fgA(0.07)

                ShellIcon {
                    anchors.centerIn: parent
                    size: 16
                    kind: mrow.hasIcon ? mrow.modelData.icon : ""
                    iconColor: mrow.dangerous ? lv.theme.danger : (mrow.sel ? lv.theme.pal.accent : lv.theme.fgA(0.8))
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: mrow.hasIcon ? 50 : 18
                anchors.right: parent.right
                anchors.rightMargin: 34
                text: modelData.label
                color: mrow.act ? lv.theme.pal.accent : (mrow.dangerous && mrow.sel ? lv.theme.danger : lv.theme.pal.fg)
                font.pixelSize: 13
                font.weight: mrow.sel || mrow.act ? Font.DemiBold : Font.Medium
                renderType: Text.NativeRendering
                elide: Text.ElideRight
            }

            Rectangle {
                visible: modelData.badge !== undefined
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 12
                width: badgeTxt.width + 14
                height: 20
                radius: 10
                color: modelData.badgeOn ? lv.theme.acA(0.22) : lv.theme.fgA(0.08)
                border.width: 1
                border.color: modelData.badgeOn ? lv.theme.acA(0.5) : lv.theme.fgA(0.10)

                Text {
                    id: badgeTxt
                    anchors.centerIn: parent
                    text: modelData.badge || ""
                    color: modelData.badgeOn ? lv.theme.pal.accent : lv.theme.fgA(0.65)
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }

            ShellIcon {
                visible: mrow.act || modelData.page !== undefined
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 12
                size: 14
                kind: mrow.act ? "check" : "chev"
                iconColor: mrow.act ? lv.theme.pal.accent : lv.theme.fgA(0.5)
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPositionChanged: lv.hovered(index)
            onClicked: function(m) {
                if (m.button !== Qt.RightButton) {
                    lv.activated(index)
                    return
                }
                lv.hovered(index)
                if (lv.page === "power" && modelData.badge !== undefined) {
                    lv.cycleIdleRequested(modelData.act)
                }
            }
        }
    }
}
