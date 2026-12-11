import QtQuick
import QtQuick.Effects

Item {
    id: settings

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int panelW
    required property int panelH
    required property int activeTab       // 0..5
    required property int rowIdx          // active row in right pane
    required property string userName
    required property string avatarPath

    // Connections
    required property bool wifiOn
    required property string wifiSsid
    required property bool btOn
    required property string btDevice
    required property bool hotspotOn
    required property string hotspotSsid

    // Sound & Display
    required property bool muted
    required property int volPct
    required property bool micMuted
    required property int micPct
    required property int briPct
    required property bool eyeCareOn
    required property string eyeWarmthLabel
    required property bool caffeineOn
    required property string cafDurationLabel

    // Wallpaper & Theme
    required property bool lightMode
    required property string paletteName
    required property string wallpaperName
    required property int wallEvery

    // Island & Layout
    required property string typeName
    required property string placeName
    required property string lengthVal
    required property string thickVal
    required property string roundingName
    required property string innerRoundingName
    required property string opacityStr
    required property string animSpeedName

    // Lock Screen
    required property string lockTypeName
    required property string dimLabel
    required property string lockLabel
    required property string suspendLabel
    required property string logoutLabel

    // Battery & System
    required property var monitor
    required property int batPct
    required property bool batCharging
    required property string powerProfile

    // === Signals ===
    signal tabSelected(int tab)
    signal rowHovered(int idx)
    signal rowActivated(int idx)
    signal rowSecondary(int idx)
    signal rowAdjusted(int idx, int delta)
    signal volumeChanged(int pct)
    signal micChanged(int pct)
    signal brightnessChanged(int pct)
    signal backRequested()

    readonly property var tabs: [
        { label: "Connections",       glyph: "󰤨", badge: "#3b82f6" },
        { label: "Sound & Display",   glyph: "󰕾", badge: "#10b981" },
        { label: "Battery & System",  glyph: "󰁹", badge: "#f59e0b" },
        { label: "Wallpaper & Theme", glyph: "󰏘", badge: "#ec4899" },
        { label: "Island & Layout",   glyph: "󰕮", badge: "#8b5cf6" },
        { label: "Lock Screen",       glyph: "󰌾", badge: "#6366f1" }
    ]

    readonly property int maxTabH: Math.max(
        tab0Col.implicitHeight, tab1Col.implicitHeight, tab2Col.implicitHeight,
        tab3Col.implicitHeight, tab4Col.implicitHeight, tab5Col.implicitHeight
    )
    readonly property int contentH: Math.max(leftCol.implicitHeight + 48, maxTabH + 62)

    anchors.fill: parent
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity {
        NumberAnimation { duration: settings.snap ? 0 : settings.theme.tFade(); easing.type: Easing.OutCubic }
    }

    // === Reusable Row Card Component ===
    component SettingCard: Rectangle {
        id: card
        required property int idx
        required property string title
        property string subtitle: ""
        property bool toggleOn: false
        property bool hasToggle: false
        property bool hasChevron: false
        property string valueText: ""
        property bool showSlider: false
        property int sliderVal: 0
        property string sliderIcon: ""
        property bool mutedIcon: false
        signal sliderEdited(int val)

        readonly property bool selected: settings.rowIdx === idx

        width: parent.width
        height: showSlider ? 66 : 46
        radius: 13
        color: selected ? settings.theme.acA(0.14) : settings.theme.fgA(0.045)
        border.width: 1
        border.color: selected ? settings.theme.acA(0.55) : settings.theme.fgA(0.08)

        Behavior on color { enabled: settings.opacity === 1; ColorAnimation { duration: settings.theme.tHover(); easing.type: Easing.OutCubic } }
        Behavior on border.color { enabled: settings.opacity === 1; ColorAnimation { duration: settings.theme.tHover(); easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onEntered: settings.rowHovered(card.idx)
            onClicked: function(m) {
                settings.rowHovered(card.idx)
                if (m.button === Qt.RightButton || (card.hasChevron && !card.hasToggle)) settings.rowSecondary(card.idx)
                else settings.rowActivated(card.idx)
            }
            onWheel: function(w) {
                if (card.showSlider) {
                    card.sliderEdited(Math.max(0, Math.min(100, card.sliderVal + (w.angleDelta.y > 0 ? 5 : -5))))
                } else {
                    settings.rowAdjusted(card.idx, w.angleDelta.y > 0 ? 1 : -1)
                }
            }
        }

        Column {
            anchors.fill: parent
            anchors.leftMargin: 13
            anchors.rightMargin: 13
            anchors.topMargin: card.showSlider ? 8 : 0
            spacing: 6

            Item {
                width: parent.width
                height: card.showSlider ? 20 : card.height

                Column {
                    anchors.left: parent.left
                    anchors.right: rightSlot.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: card.title
                        color: card.selected ? settings.theme.pal.fg : settings.theme.fgA(0.92)
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                    }
                    Text {
                        visible: card.subtitle !== ""
                        width: parent.width
                        text: card.subtitle
                        color: settings.theme.pal.accent
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                    }
                }

                Row {
                    id: rightSlot
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Text {
                        visible: card.valueText !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.valueText
                        color: settings.theme.fgA(0.68)
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    // Toggle pill
                    Rectangle {
                        visible: card.hasToggle
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34; height: 18; radius: 9
                        color: card.toggleOn ? settings.theme.pal.accent : settings.theme.fgA(0.18)
                        Behavior on color { ColorAnimation { duration: settings.theme.tHover() } }
                        Rectangle {
                            width: 14; height: 14; radius: 7
                            y: 2
                            x: card.toggleOn ? 18 : 2
                            color: card.toggleOn ? settings.theme.pal.bg : settings.theme.fgA(0.9)
                            Behavior on x { NumberAnimation { duration: settings.theme.tHover(); easing.type: Easing.OutCubic } }
                        }
                    }

                    // Chevron / open sub-list button
                    Text {
                        visible: card.hasChevron
                        anchors.verticalCenter: parent.verticalCenter
                        text: "›"
                        color: settings.theme.fgA(0.5)
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                settings.rowHovered(card.idx)
                                settings.rowSecondary(card.idx)
                            }
                        }
                    }
                }
            }

            // Optional slider bar
            Row {
                visible: card.showSlider
                width: parent.width
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.sliderIcon
                    color: card.mutedIcon ? settings.theme.danger : settings.theme.pal.accent
                    font.pixelSize: 13
                    renderType: Text.NativeRendering
                }

                Item {
                    width: parent.width - 54
                    height: 18
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 5; radius: 2.5
                        color: settings.theme.fgA(0.12)
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, card.sliderVal / 100))
                            height: parent.height; radius: 2.5
                            color: card.mutedIcon ? settings.theme.fgA(0.35) : settings.theme.pal.accent
                        }
                    }
                    Rectangle {
                        width: 13; height: 13; radius: 6.5
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, parent.width * (card.sliderVal / 100) - width / 2))
                        color: settings.theme.pal.fg
                        border.width: 2
                        border.color: card.mutedIcon ? settings.theme.fgA(0.4) : settings.theme.pal.accent
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onPressed: function(m) { card.sliderEdited(Math.round(Math.max(0, Math.min(1, m.x / width)) * 100)) }
                        onPositionChanged: function(m) {
                            if (pressed) card.sliderEdited(Math.round(Math.max(0, Math.min(1, m.x / width)) * 100))
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    horizontalAlignment: Text.AlignRight
                    text: card.mutedIcon ? "Mute" : (card.sliderVal + "%")
                    color: settings.theme.fgA(0.65)
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    // === Two-Pane Layout ===
    Row {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 14

        // ── Left Rail ──
        Rectangle {
            width: 188
            height: parent.height
            radius: 14
            color: settings.theme.fgA(0.035)
            border.width: 1
            border.color: settings.theme.fgA(0.07)

            Column {
                id: leftCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                // Header + user avatar
                Item {
                    width: parent.width
                    height: 156

                    Rectangle {
                        id: avatarBox
                        width: 156; height: 156; radius: settings.theme.cr(height)
                        anchors.centerIn: parent
                        color: settings.theme.acA(0.2)
                        border.width: 1
                        border.color: settings.theme.acA(0.5)

                        Rectangle {
                            id: avatarMask
                            anchors.fill: parent
                            radius: avatarBox.radius
                            visible: false
                            layer.enabled: true
                            layer.smooth: true
                        }

                        Image {
                            id: avatarImg
                            anchors.fill: parent
                            visible: false
                            source: settings.avatarPath !== "" ? ("file://" + settings.avatarPath) : ""
                            fillMode: Image.PreserveAspectCrop
                        }

                        MultiEffect {
                            anchors.fill: parent
                            anchors.margins: 1
                            visible: settings.avatarPath !== ""
                            source: avatarImg
                            maskEnabled: true
                            maskSource: avatarMask
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: avatarBox.radius
                            color: "transparent"
                            border.width: 2
                            border.color: settings.theme.acA(0.6)
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: settings.avatarPath === ""
                            text: settings.userName.length > 0 ? settings.userName[0].toUpperCase() : "K"
                            color: settings.theme.pal.accent
                            font.pixelSize: 48
                            font.weight: Font.Bold
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: settings.theme.fgA(0.08) }

                // Category List
                Repeater {
                    model: settings.tabs
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool active: settings.activeTab === index

                        width: parent.width
                        height: 36
                        radius: 10
                        color: active ? settings.theme.acA(0.16) : "transparent"
                        border.width: 1
                        border.color: active ? settings.theme.acA(0.45) : "transparent"
                        Behavior on color { enabled: settings.opacity === 1; ColorAnimation { duration: settings.theme.tHover(); easing.type: Easing.OutCubic } }
                        Behavior on border.color { enabled: settings.opacity === 1; ColorAnimation { duration: settings.theme.tHover(); easing.type: Easing.OutCubic } }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 9

                            Rectangle {
                                width: 22; height: 22; radius: 11
                                anchors.verticalCenter: parent.verticalCenter
                                color: modelData.badge
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.glyph
                                    color: "#ffffff"
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                color: active ? settings.theme.pal.fg : settings.theme.fgA(0.75)
                                font.pixelSize: 12
                                font.weight: active ? Font.DemiBold : Font.Normal
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: settings.tabSelected(index)
                        }
                    }
                }

                Item { width: 1; height: 1 }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Tab: category  ·  Arrows: adjust"
                    color: settings.theme.fgA(0.38)
                    font.pixelSize: 10
                    renderType: Text.NativeRendering
                }
            }
        }

        // ── Right Detail Pane ──
        Item {
            width: parent.width - 202
            height: parent.height

            Column {
                id: rightCol
                anchors.fill: parent
                spacing: 8

                Row {
                    width: parent.width
                    height: 26
                    spacing: 8

                    Rectangle {
                        width: 26; height: 26; radius: 13
                        anchors.verticalCenter: parent.verticalCenter
                        color: backArea.containsMouse ? settings.theme.fgA(0.10) : "transparent"
                        Behavior on color { ColorAnimation { duration: settings.theme.tHover() } }

                        Canvas {
                            id: backChevron
                            anchors.centerIn: parent
                            width: 12; height: 12
                            property color strokeCol: backArea.containsMouse ? settings.theme.pal.fg : settings.theme.fgA(0.75)
                            onStrokeColChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                ctx.strokeStyle = strokeCol
                                ctx.lineWidth = 2
                                ctx.lineCap = "round"
                                ctx.lineJoin = "round"
                                ctx.beginPath()
                                ctx.moveTo(8, 2)
                                ctx.lineTo(3.5, 6)
                                ctx.lineTo(8, 10)
                                ctx.stroke()
                            }
                        }

                        MouseArea {
                            id: backArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: settings.backRequested()
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: settings.tabs[settings.activeTab].label
                        color: settings.theme.pal.fg
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }

                // Tab 0: Connections
                Column {
                    id: tab0Col
                    visible: settings.activeTab === 0
                    width: parent.width
                    spacing: 7
                    SettingCard {
                        idx: 0; title: "Wi-Fi"
                        subtitle: settings.wifiOn ? (settings.wifiSsid !== "" ? settings.wifiSsid : "On") : "Off"
                        hasToggle: true; toggleOn: settings.wifiOn; hasChevron: true
                    }
                    SettingCard {
                        idx: 1; title: "Bluetooth"
                        subtitle: settings.btOn ? (settings.btDevice !== "" ? settings.btDevice : "On") : "Off"
                        hasToggle: true; toggleOn: settings.btOn; hasChevron: true
                    }
                    SettingCard {
                        idx: 2; title: "Hotspot"
                        subtitle: settings.hotspotOn ? settings.hotspotSsid : "Off"
                        hasToggle: true; toggleOn: settings.hotspotOn; hasChevron: true
                    }
                }

                // Tab 1: Sound & Display
                Column {
                    id: tab1Col
                    visible: settings.activeTab === 1
                    width: parent.width
                    spacing: 7
                    SettingCard {
                        idx: 0; title: "Volume"
                        showSlider: true; sliderVal: settings.volPct
                        sliderIcon: settings.muted ? "󰝟" : "󰕾"; mutedIcon: settings.muted
                        onSliderEdited: function(v) { settings.volumeChanged(v) }
                    }
                    SettingCard {
                        idx: 1; title: "Microphone"
                        showSlider: true; sliderVal: settings.micPct
                        sliderIcon: settings.micMuted ? "󰍭" : "󰍬"; mutedIcon: settings.micMuted
                        onSliderEdited: function(v) { settings.micChanged(v) }
                    }
                    SettingCard {
                        idx: 2; title: "Brightness"
                        showSlider: true; sliderVal: settings.briPct
                        sliderIcon: "󰃠"
                        onSliderEdited: function(v) { settings.brightnessChanged(v) }
                    }
                    SettingCard {
                        idx: 3; title: "Night Light"
                        subtitle: settings.eyeCareOn ? settings.eyeWarmthLabel : "Off"
                        hasToggle: true; toggleOn: settings.eyeCareOn; hasChevron: true
                    }
                    SettingCard {
                        idx: 4; title: "Caffeine"
                        subtitle: settings.caffeineOn ? settings.cafDurationLabel : "Off"
                        hasToggle: true; toggleOn: settings.caffeineOn; hasChevron: true
                    }
                }

                // Tab 3: Wallpaper & Theme
                Column {
                    id: tab2Col
                    visible: settings.activeTab === 3
                    width: parent.width
                    spacing: 7

                    // Light / Dark visual preview cards (One UI style)
                    Rectangle {
                        width: parent.width
                        height: 118
                        radius: 13
                        color: settings.rowIdx === 0 ? settings.theme.acA(0.14) : settings.theme.fgA(0.045)
                        border.width: 1
                        border.color: settings.rowIdx === 0 ? settings.theme.acA(0.55) : settings.theme.fgA(0.08)

                        Row {
                            anchors.centerIn: parent
                            spacing: 28

                            // Light card
                            Column {
                                spacing: 5
                                MouseArea {
                                    width: 82; height: 58; cursorShape: Qt.PointingHandCursor
                                    onClicked: { settings.rowHovered(0); if (!settings.lightMode) settings.rowActivated(0) }
                                    Rectangle {
                                        anchors.fill: parent; radius: 10
                                        color: "#f4f4f8"
                                        border.width: settings.lightMode ? 2 : 1
                                        border.color: settings.lightMode ? settings.theme.pal.accent : "#cccccc"
                                        Column {
                                            anchors.centerIn: parent; spacing: 5
                                            Rectangle { width: 54; height: 8; radius: 4; color: settings.theme.pal.accent }
                                            Rectangle { width: 42; height: 6; radius: 3; color: "#c8c8d2" }
                                            Rectangle { width: 48; height: 6; radius: 3; color: "#c8c8d2" }
                                        }
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: settings.lightMode ? "● Light" : "○ Light"
                                    color: settings.lightMode ? settings.theme.pal.accent : settings.theme.fgA(0.65)
                                    font.pixelSize: 12
                                    font.weight: settings.lightMode ? Font.DemiBold : Font.Normal
                                }
                            }

                            // Dark card
                            Column {
                                spacing: 5
                                MouseArea {
                                    width: 82; height: 58; cursorShape: Qt.PointingHandCursor
                                    onClicked: { settings.rowHovered(0); if (settings.lightMode) settings.rowActivated(0) }
                                    Rectangle {
                                        anchors.fill: parent; radius: 10
                                        color: "#16161c"
                                        border.width: !settings.lightMode ? 2 : 1
                                        border.color: !settings.lightMode ? settings.theme.pal.accent : "#33333c"
                                        Column {
                                            anchors.centerIn: parent; spacing: 5
                                            Rectangle { width: 54; height: 8; radius: 4; color: settings.theme.pal.accent }
                                            Rectangle { width: 42; height: 6; radius: 3; color: "#2c2c36" }
                                            Rectangle { width: 48; height: 6; radius: 3; color: "#2c2c36" }
                                        }
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: !settings.lightMode ? "● Dark" : "○ Dark"
                                    color: !settings.lightMode ? settings.theme.pal.accent : settings.theme.fgA(0.65)
                                    font.pixelSize: 12
                                    font.weight: !settings.lightMode ? Font.DemiBold : Font.Normal
                                }
                            }
                        }
                    }

                    SettingCard {
                        idx: 1; title: "Color Palette"
                        subtitle: settings.paletteName
                        hasChevron: true
                    }
                    SettingCard {
                        idx: 2; title: "Wallpaper"
                        subtitle: settings.wallpaperName !== "" ? settings.wallpaperName : "None selected"
                        hasChevron: true
                    }
                    SettingCard {
                        idx: 3; title: "Cycle Wallpaper"
                        subtitle: settings.wallEvery > 0 ? ("Every " + settings.wallEvery + " mins") : "Off"
                        hasToggle: true; toggleOn: settings.wallEvery > 0; hasChevron: true
                    }
                    SettingCard {
                        idx: 4; title: "Avatar"
                        subtitle: settings.avatarPath !== "" ? settings.avatarPath.split("/").pop().replace(/\.[^.]+$/, "") : "Default"
                        hasChevron: true
                    }
                }

                // Tab 4: Island & Layout
                Column {
                    id: tab3Col
                    visible: settings.activeTab === 4
                    width: parent.width
                    spacing: 6
                    SettingCard { idx: 0; title: "Style";           valueText: settings.typeName; hasChevron: true }
                    SettingCard { idx: 1; title: "Placement";       valueText: settings.placeName; hasChevron: true }
                    SettingCard { idx: 2; title: "Length";          valueText: settings.lengthVal; hasChevron: true }
                    SettingCard { idx: 3; title: "Thickness";       valueText: settings.thickVal; hasChevron: true }
                    SettingCard { idx: 4; title: "Outer Rounding";  valueText: settings.roundingName; hasChevron: true }
                    SettingCard { idx: 5; title: "Inner Rounding";  valueText: settings.innerRoundingName; hasChevron: true }
                    SettingCard { idx: 6; title: "Opacity";         valueText: settings.opacityStr; hasChevron: true }
                    SettingCard { idx: 7; title: "Animation Speed"; valueText: settings.animSpeedName; hasChevron: true }
                }

                // Tab 5: Lock Screen
                Column {
                    id: tab4Col
                    visible: settings.activeTab === 5
                    width: parent.width
                    spacing: 7
                    SettingCard { idx: 0; title: "Lock Style";         valueText: settings.lockTypeName; hasChevron: true }
                    SettingCard { idx: 1; title: "Dim Screen After";   subtitle: settings.dimLabel;     hasToggle: true; toggleOn: settings.dimLabel !== "Off";     hasChevron: true }
                    SettingCard { idx: 2; title: "Lock Screen After";  subtitle: settings.lockLabel;    hasToggle: true; toggleOn: settings.lockLabel !== "Off";    hasChevron: true }
                    SettingCard { idx: 3; title: "Suspend After";      subtitle: settings.suspendLabel; hasToggle: true; toggleOn: settings.suspendLabel !== "Off"; hasChevron: true }
                    SettingCard { idx: 4; title: "Logout After";       subtitle: settings.logoutLabel;  hasToggle: true; toggleOn: settings.logoutLabel !== "Off";  hasChevron: true }
                }

                // Tab 2: Battery & System
                Column {
                    id: tab5Col
                    visible: settings.activeTab === 2
                    width: parent.width
                    spacing: 7

                    // Live CPU & Memory sparkline cards (same format as MonitorPage)
                    Row {
                        width: parent.width
                        height: 112
                        spacing: 8

                        // CPU
                        Rectangle {
                            width: (parent.width - 8) / 2
                            height: parent.height
                            radius: 13
                            color: settings.theme.fgA(0.045)
                            border.width: 1
                            border.color: settings.theme.fgA(0.08)

                            Text {
                                x: 14; y: 10
                                text: "CPU"
                                color: settings.theme.pal.accent
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                            }
                            Text {
                                x: 14; y: 22
                                text: settings.monitor.cpuPct + "%"
                                color: settings.theme.pal.fg
                                font.pixelSize: 24
                                font.weight: Font.Bold
                            }
                            Canvas {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 10
                                height: 38
                                property int tick: settings.monitor.monTick
                                onTickChanged: requestPaint()
                                onWidthChanged: requestPaint()
                                onPaint: settings.monitor.drawSpark(getContext("2d"), width, height, settings.monitor.cpuHist, settings.theme.pal.accent, 100, false)
                            }
                        }

                        // Memory
                        Rectangle {
                            width: (parent.width - 8) / 2
                            height: parent.height
                            radius: 13
                            color: settings.theme.fgA(0.045)
                            border.width: 1
                            border.color: settings.theme.fgA(0.08)

                            Text {
                                x: 14; y: 10
                                text: "MEMORY"
                                color: settings.theme.pal.accent2
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                            }
                            Text {
                                x: 14; y: 22
                                text: settings.monitor.ramPct + "%"
                                color: settings.theme.pal.fg
                                font.pixelSize: 24
                                font.weight: Font.Bold
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                y: 31
                                text: settings.monitor.ramUsed.toFixed(1) + " / " + settings.monitor.ramTotal.toFixed(1) + " GB"
                                color: settings.theme.fgA(0.6)
                                font.pixelSize: 10
                            }
                            Canvas {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 10
                                height: 38
                                property int tick: settings.monitor.monTick
                                onTickChanged: requestPaint()
                                onWidthChanged: requestPaint()
                                onPaint: settings.monitor.drawSpark(getContext("2d"), width, height, settings.monitor.ramHist, settings.theme.pal.accent2, 100, false)
                            }
                        }
                    }

                    // Network sparkline card
                    Rectangle {
                        width: parent.width
                        height: 110
                        radius: 13
                        color: settings.theme.fgA(0.045)
                        border.width: 1
                        border.color: settings.theme.fgA(0.08)

                        Text {
                            x: 14; y: 10
                            text: "NETWORK"
                            color: settings.theme.fgA(0.6)
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            font.letterSpacing: 1.4
                        }
                        Row {
                            x: 14; y: 24
                            spacing: 24
                            Row {
                                spacing: 6
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "↓"; color: settings.theme.pal.accent; font.pixelSize: 12; font.weight: Font.Bold }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: settings.monitor.fmtSpeed(settings.monitor.dlSpeed); color: settings.theme.pal.accent; font.pixelSize: 14; font.weight: Font.Bold }
                            }
                            Row {
                                spacing: 6
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "↑"; color: settings.theme.pal.accent2; font.pixelSize: 12; font.weight: Font.Bold }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: settings.monitor.fmtSpeed(settings.monitor.ulSpeed); color: settings.theme.pal.accent2; font.pixelSize: 14; font.weight: Font.Bold }
                            }
                        }
                        Canvas {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 10
                            height: 36
                            property int tick: settings.monitor.monTick
                            onTickChanged: requestPaint()
                            onWidthChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d")
                                settings.monitor.drawSpark(ctx, width, height, settings.monitor.dlHist, settings.theme.pal.accent, settings.monitor.netMax, false)
                                settings.monitor.drawSpark(ctx, width, height, settings.monitor.ulHist, settings.theme.pal.accent2, settings.monitor.netMax, true)
                            }
                        }
                    }

                    SettingCard {
                        idx: 0; title: "Battery Profile"
                        subtitle: settings.powerProfile
                            + (settings.batPct >= 0 ? ("  ·  " + settings.batPct + "%" + (settings.batCharging ? " ⚡" : "")) : "")
                            + (settings.monitor.batPower !== "" ? ("  ·  " + settings.monitor.batPower) : "")
                            + (settings.monitor.batHealth !== "" ? ("  ·  Health " + settings.monitor.batHealth) : "")
                        hasChevron: true
                    }
                }
            }
        }
    }
}
