import QtQuick
import QtQuick.Effects

Item {
    id: settings

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int activeTab       // 0..6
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
    required property bool soundsEnabled

    // Wallpaper & Theme
    required property bool lightMode
    required property string paletteName
    required property string wallpaperName
    required property int wallEvery
    required property var themeApps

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
    required property string displayRes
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

    readonly property var tabs: [
        { label: "About",             glyph: "󰋼", badge: "#06b6d4" },
        { label: "Connections",       glyph: "󰤨", badge: "#3b82f6" },
        { label: "Sound & Display",   glyph: "󰕾", badge: "#10b981" },
        { label: "Battery & System",  glyph: "󰁹", badge: "#f59e0b" },
        { label: "Wallpaper & Theme", glyph: "󰏘", badge: "#ec4899" },
        { label: "Island & Layout",   glyph: "󰕮", badge: "#8b5cf6" },
        { label: "Lock Screen",       glyph: "󰌾", badge: "#6366f1" }
    ]

    readonly property int maxTabH: Math.max(
        aboutTabCol.implicitHeight, connectionsTabCol.implicitHeight, soundTabCol.implicitHeight,
        batteryTabCol.implicitHeight, themeTabCol.implicitHeight, layoutTabCol.implicitHeight,
        lockTabCol.implicitHeight
    )
    readonly property int contentH: Math.max(leftCol.implicitHeight + 48, maxTabH + 82)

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
        height: 46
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
            spacing: 6

            Item {
                width: parent.width
                height: card.height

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
                        Behavior on color { enabled: settings.visible; ColorAnimation { duration: settings.theme.tHover() } }
                        Rectangle {
                            width: 14; height: 14; radius: 7
                            y: 2
                            x: card.toggleOn ? 18 : 2
                            color: card.toggleOn ? settings.theme.pal.bg : settings.theme.fgA(0.9)
                            Behavior on x { enabled: settings.visible; NumberAnimation { duration: settings.theme.tHover(); easing.type: Easing.OutCubic } }
                        }
                    }

                    // Inline slider bar (same row as title)
                    Row {
                        visible: card.showSlider
                        anchors.verticalCenter: parent.verticalCenter
                        width: 230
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
                            height: 24
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width; height: 16; radius: 8
                                color: settings.theme.fgA(0.12)
                                Rectangle {
                                    width: parent.width * Math.max(0, Math.min(1, card.sliderVal / 100))
                                    height: parent.height; radius: 8
                                    color: card.mutedIcon ? settings.theme.fgA(0.35) : settings.theme.pal.accent
                                }
                            }
                            Rectangle {
                                width: 22; height: 22; radius: 11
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

                Item {
                    width: parent.width
                    height: 44

                    Text {
                        anchors.top: parent.top
                        anchors.topMargin: 2
                        text: settings.tabs[settings.activeTab].label
                        color: settings.theme.pal.fg
                        font.pixelSize: 21
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }

                // Tab 0: About
                Item {
                    id: aboutTabCol
                    visible: settings.activeTab === 0
                    width: parent.width
                    height: settings.maxTabH
                    readonly property int implicitHeight: aboutTopRow.height + 10 + aboutSpecsCard.height

                    // Top row: User/Host/OS/Compositor/Shell on left, Avatar on top right
                    Row {
                        id: aboutTopRow
                        anchors.top: parent.top
                        width: parent.width
                        height: avatarBox.height
                        spacing: 14

                        Column {
                            id: aboutInfoCol
                            width: parent.width - avatarBox.width - 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            Row {
                                width: parent.width
                                Text { width: 96; text: "User"; color: settings.theme.fgA(0.55); font.pixelSize: 16 }
                                Text { width: parent.width - 96; text: settings.userName; color: settings.theme.pal.fg; font.pixelSize: 16; font.weight: Font.Bold; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                visible: settings.monitor.hostName !== ""
                                Text { width: 96; text: "Host"; color: settings.theme.fgA(0.55); font.pixelSize: 14 }
                                Text { width: parent.width - 96; text: settings.monitor.hostName; color: settings.theme.pal.fg; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                Text { width: 96; text: "OS"; color: settings.theme.fgA(0.55); font.pixelSize: 14 }
                                Text { width: parent.width - 96; text: settings.monitor.osName !== "" ? settings.monitor.osName : "Linux"; color: settings.theme.pal.fg; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                Text { width: 96; text: "Compositor"; color: settings.theme.fgA(0.55); font.pixelSize: 14 }
                                Text { width: parent.width - 96; text: settings.monitor.wmName !== "" ? settings.monitor.wmName : "Wayland"; color: settings.theme.pal.fg; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                visible: settings.monitor.shellName !== ""
                                Text { width: 96; text: "Shell"; color: settings.theme.fgA(0.55); font.pixelSize: 14 }
                                Text { width: parent.width - 96; text: settings.monitor.shellName; color: settings.theme.pal.fg; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                        }

                        Rectangle {
                            id: avatarBox
                            readonly property int boxSize: Math.max(140, aboutInfoCol.implicitHeight)
                            width: boxSize; height: boxSize; radius: settings.theme.cr(height)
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
                                sourceSize.width: 256
                                sourceSize.height: 256
                                asynchronous: true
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
                                font.pixelSize: 56
                                font.weight: Font.Bold
                            }
                        }
                    }

                    // Hardware & OS specs (pinned to bottom of tab)
                    Rectangle {
                        id: aboutSpecsCard
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: aboutSpecsCol.implicitHeight + 32
                        radius: 13
                        color: settings.theme.fgA(0.045)
                        border.width: 1
                        border.color: settings.theme.fgA(0.08)

                        Column {
                            id: aboutSpecsCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 14
                            spacing: 8

                            Row {
                                width: parent.width
                                Text { width: 92; text: "Display"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.displayMode !== "" ? settings.monitor.displayMode : settings.displayRes; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "CPU"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.cpuName || "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "GPU"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.gpuName || "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "Memory"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.ramTotal > 0 ? (settings.monitor.ramUsed.toFixed(1) + " / " + settings.monitor.ramTotal.toFixed(1) + " GB (" + settings.monitor.ramPct + "%)") : "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "Disk /"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.diskText || "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "Kernel"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.kernel || "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideRight }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "Packages"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.pkgCount || "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "Local IP"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.localIp || "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium }
                            }
                            Row {
                                width: parent.width
                                Text { width: 92; text: "Uptime"; color: settings.theme.fgA(0.55); font.pixelSize: 12 }
                                Text { width: parent.width - 92; text: settings.monitor.uptimeText || "—"; color: settings.theme.pal.fg; font.pixelSize: 12; font.weight: Font.Medium }
                            }
                        }
                    }
                }

                // Tab 1: Connections
                Column {
                    id: connectionsTabCol
                    visible: settings.activeTab === 1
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

                // Tab 2: Sound & Display
                Column {
                    id: soundTabCol
                    visible: settings.activeTab === 2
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
                    SettingCard {
                        idx: 5; title: "Shell Sounds"
                        subtitle: settings.soundsEnabled ? "On" : "Off"
                        hasToggle: true; toggleOn: settings.soundsEnabled
                    }
                }

                // Tab 4: Wallpaper & Theme
                Column {
                    id: themeTabCol
                    visible: settings.activeTab === 4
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

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: settings.rowHovered(0)
                        }

                        Row {
                            anchors.centerIn: parent
                            spacing: 28

                            // Light card
                            Column {
                                spacing: 5
                                MouseArea {
                                    width: 82; height: 58; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onEntered: settings.rowHovered(0)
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
                                    width: 82; height: 58; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onEntered: settings.rowHovered(0)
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

                    SettingCard {
                        idx: 5; title: "App Themes"
                        subtitle: {
                            var count = 0
                            for (var i = 0; i < (settings.themeApps ? settings.themeApps.length : 0); i++)
                                if (settings.themeApps[i].enabled) count++
                            return count + " enabled"
                        }
                        hasChevron: true
                    }
                }

                // Tab 5: Island & Layout
                Column {
                    id: layoutTabCol
                    visible: settings.activeTab === 5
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

                // Tab 6: Lock Screen
                Column {
                    id: lockTabCol
                    visible: settings.activeTab === 6
                    width: parent.width
                    spacing: 7
                    SettingCard { idx: 0; title: "Lock Style";         valueText: settings.lockTypeName; hasChevron: true }
                    SettingCard { idx: 1; title: "Dim Screen After";   subtitle: settings.dimLabel;     hasToggle: true; toggleOn: settings.dimLabel !== "Off";     hasChevron: true }
                    SettingCard { idx: 2; title: "Lock Screen After";  subtitle: settings.lockLabel;    hasToggle: true; toggleOn: settings.lockLabel !== "Off";    hasChevron: true }
                    SettingCard { idx: 3; title: "Suspend After";      subtitle: settings.suspendLabel; hasToggle: true; toggleOn: settings.suspendLabel !== "Off"; hasChevron: true }
                    SettingCard { idx: 4; title: "Logout After";       subtitle: settings.logoutLabel;  hasToggle: true; toggleOn: settings.logoutLabel !== "Off";  hasChevron: true }
                }

                // Tab 3: Battery & System
                Column {
                    id: batteryTabCol
                    visible: settings.activeTab === 3
                    width: parent.width
                    spacing: 7

                    // Live CPU, Memory & Network sparkline cards
                    MonitorCards {
                        width: parent.width
                        theme: settings.theme
                        monitor: settings.monitor
                        topHeight: 112
                        netHeight: 110
                        cardSpacing: 7
                        cardRadius: 13
                        cardColor: settings.theme.fgA(0.045)
                        statFontSize: 24
                        topSparkHeight: 38
                        netSparkHeight: 36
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
