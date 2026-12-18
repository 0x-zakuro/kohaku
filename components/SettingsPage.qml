import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

Item {
    id: settings

    // === Properties ===
    required property var theme
    required property bool snap
    required property bool shown
    required property int activeTab       // 0..7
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

    // Kohaku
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
        { label: "Kohaku",            glyph: "󰕮", badge: "#8b5cf6" },
        { label: "Lock Screen",       glyph: "󰌾", badge: "#6366f1" },
        { label: "Umbriel",           glyph: "󰖲", badge: "#14b8a6" }
    ]

    readonly property int maxTabH: Math.max(
        aboutTabCol.implicitHeight, connectionsTabCol.implicitHeight, soundTabCol.implicitHeight,
        batteryTabCol.implicitHeight, themeTabCol.implicitHeight, layoutTabCol.implicitHeight,
        lockTabCol.implicitHeight, umbrielTabCol.implicitHeight
    )
    readonly property int contentH: Math.max(leftCol.implicitHeight + 48, maxTabH + 92)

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
        property string sliderText: ""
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
                            visible: card.sliderIcon !== ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.sliderIcon
                            color: card.mutedIcon ? settings.theme.danger : settings.theme.pal.accent
                            font.pixelSize: 13
                            renderType: Text.NativeRendering
                        }

                        Item {
                            width: parent.width - (card.sliderIcon !== "" ? 54 : 38)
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
                            text: card.mutedIcon ? "Mute" : (card.sliderText !== "" ? card.sliderText : (card.sliderVal + "%"))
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

    // === Umbriel Compositor State ===
    property string wmPreset: "Custom"
    property string wmLayout: "scrolling"
    property int wmGap: 8
    property int wmBorder: 0
    property int wmRadius: 12
    property bool wmShadow: true
    property bool wmAnim: true
    property bool wmBlur: true
    property int wmBlurPasses: 2
    property int wmBlurRadius: 4
    property real wmOpacity: 1.0

    readonly property string umbrielScript: (Quickshell.env("HOME") || "") + "/.config/quickshell/scripts/umbriel.sh"

    function runUmbriel(args) {
        Quickshell.execDetached([umbrielScript].concat(args))
    }

    onActiveTabChanged: rightFlick.contentY = 0
    onRowIdxChanged: {
        if (activeTab === 0 || activeTab === 3) return
        var top = 0
        if (activeTab === 4) {
            // Row 0 is the 118px light/dark preview card; rows 1+ are 46px cards with 7px spacing
            top = rowIdx === 0 ? 0 : 125 + (rowIdx - 1) * 53
        } else {
            var stride = activeTab === 5 ? 52 : 53
            top = rowIdx * stride
        }
        var cardH = (activeTab === 4 && rowIdx === 0) ? 118 : 46
        var bot = top + cardH + 12
        var maxY = Math.max(0, rightFlick.contentHeight - rightFlick.height)
        if (top < rightFlick.contentY) rightFlick.contentY = Math.max(0, top)
        else if (bot > rightFlick.contentY + rightFlick.height) rightFlick.contentY = Math.min(maxY, bot - rightFlick.height)
    }

    function adjustUmbrielRow(idx, delta) {
        if (activeTab !== 7) return
        if (idx === 1) {
            var v = Math.max(0, Math.min(32, wmGap + delta * 2))
            if (v !== wmGap) { wmGap = v; runUmbriel(["set", "gap", String(v)]) }
        } else if (idx === 2) {
            var v = Math.max(0, Math.min(8, wmBorder + delta))
            if (v !== wmBorder) { wmBorder = v; runUmbriel(["set", "border", String(v)]) }
        } else if (idx === 3) {
            var v = Math.max(0, Math.min(24, wmRadius + delta * 2))
            if (v !== wmRadius) { wmRadius = v; runUmbriel(["set", "radius", String(v)]) }
        } else if (idx === 4) {
            var v = Math.round(Math.max(0.5, Math.min(1.0, wmOpacity + delta * 0.05)) * 100) / 100
            if (v !== wmOpacity) { wmOpacity = v; runUmbriel(["set", "opacity", String(v)]) }
        } else if (idx === 8) {
            var v = Math.max(1, Math.min(6, wmBlurPasses + delta))
            if (v !== wmBlurPasses) { wmBlurPasses = v; runUmbriel(["set", "blur-passes", String(v)]) }
        } else if (idx === 9) {
            var v = Math.max(0, Math.min(20, wmBlurRadius + delta * 2))
            if (v !== wmBlurRadius) { wmBlurRadius = v; runUmbriel(["set", "blur-radius", String(v)]) }
        }
    }

    function activateUmbrielRow(idx) {
        if (activeTab !== 7) return
        if (idx === 5) {
            wmShadow = !wmShadow
            runUmbriel(["set", "shadow", wmShadow ? "true" : "false"])
        } else if (idx === 6) {
            wmAnim = !wmAnim
            runUmbriel(["set", "anim", wmAnim ? "true" : "false"])
        } else if (idx === 7) {
            wmBlur = !wmBlur
            runUmbriel(["set", "blur", wmBlur ? "true" : "false"])
        }
    }

    Process {
        id: umbrielReadProc
        command: [settings.umbrielScript, "dump"]
        running: settings.shown && settings.activeTab === 7
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var obj = JSON.parse(this.text)
                    if (obj.wmLayout !== undefined) settings.wmLayout = obj.wmLayout
                    if (obj.wmGap !== undefined) settings.wmGap = Number(obj.wmGap)
                    if (obj.wmBorder !== undefined) settings.wmBorder = Number(obj.wmBorder)
                    if (obj.wmRadius !== undefined) settings.wmRadius = Number(obj.wmRadius)
                    if (obj.wmShadow !== undefined) settings.wmShadow = Boolean(obj.wmShadow)
                    if (obj.wmAnim !== undefined) settings.wmAnim = Boolean(obj.wmAnim)
                    if (obj.wmBlur !== undefined) settings.wmBlur = Boolean(obj.wmBlur)
                    if (obj.wmBlurPasses !== undefined) settings.wmBlurPasses = Number(obj.wmBlurPasses)
                    if (obj.wmBlurRadius !== undefined) settings.wmBlurRadius = Number(obj.wmBlurRadius)
                    if (obj.wmOpacity !== undefined) settings.wmOpacity = Number(obj.wmOpacity)
                } catch (e) {}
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

                // Scrollable tab content
                Flickable {
                    id: rightFlick
                    width: parent.width
                    height: Math.max(0, rightCol.height - 52)
                    clip: true
                    flickableDirection: Flickable.VerticalFlick
                    interactive: true
                    contentWidth: width
                    contentHeight: [
                        aboutTabCol, connectionsTabCol, soundTabCol,
                        batteryTabCol, themeTabCol, layoutTabCol,
                        lockTabCol, umbrielTabCol
                    ][settings.activeTab].implicitHeight + 12
                    boundsBehavior: Flickable.StopAtBounds

                    Item {
                        width: rightFlick.width
                        height: rightFlick.contentHeight

                // Tab 0: About
                Item {
                    id: aboutTabCol
                    visible: settings.activeTab === 0
                    width: parent.width
                    height: Math.max(implicitHeight, rightFlick.height - 12)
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
                                source: settings.avatarPath !== "" ? settings.theme.fileUrl(settings.avatarPath) : ""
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
                        idx: 1; title: "Preset"
                        subtitle: settings.wmPreset
                        hasChevron: true
                    }
                    SettingCard {
                        idx: 2; title: "Color Palette"
                        subtitle: settings.paletteName
                        hasChevron: true
                    }
                    SettingCard {
                        idx: 3; title: "Wallpaper"
                        subtitle: settings.wallpaperName !== "" ? settings.wallpaperName : "None selected"
                        hasChevron: true
                    }
                    SettingCard {
                        idx: 4; title: "Cycle Wallpaper"
                        subtitle: settings.wallEvery > 0 ? ("Every " + settings.wallEvery + " mins") : "Off"
                        hasToggle: true; toggleOn: settings.wallEvery > 0; hasChevron: true
                    }
                    SettingCard {
                        idx: 5; title: "Avatar"
                        subtitle: settings.avatarPath !== "" ? settings.avatarPath.split("/").pop().replace(/\.[^.]+$/, "") : "Default"
                        hasChevron: true
                    }
                    SettingCard {
                        idx: 6; title: "App Themes"
                        subtitle: {
                            var count = 0
                            for (var i = 0; i < (settings.themeApps ? settings.themeApps.length : 0); i++)
                                if (settings.themeApps[i].enabled) count++
                            return count + " enabled"
                        }
                        hasChevron: true
                    }
                }

                // Tab 5: Kohaku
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

                // Tab 7: Umbriel
                Column {
                    id: umbrielTabCol
                    visible: settings.activeTab === 7
                    width: parent.width
                    spacing: 7

                    SettingCard { idx: 0; title: "Layout";     valueText: settings.wmLayout; hasChevron: true }
                    SettingCard {
                        idx: 1; title: "Inner Gap"
                        showSlider: true; sliderVal: Math.round(settings.wmGap * 100 / 32); sliderText: settings.wmGap + " px"
                        onSliderEdited: function(p) {
                            var v = Math.round(p * 32 / 100)
                            if (v !== settings.wmGap) {
                                settings.wmGap = v
                                settings.runUmbriel(["set", "gap", String(v)])
                            }
                        }
                    }
                    SettingCard {
                        idx: 2; title: "Border Width"
                        showSlider: true; sliderVal: Math.round(settings.wmBorder * 100 / 8); sliderText: settings.wmBorder + " px"
                        onSliderEdited: function(p) {
                            var v = Math.round(p * 8 / 100)
                            if (v !== settings.wmBorder) {
                                settings.wmBorder = v
                                settings.runUmbriel(["set", "border", String(v)])
                            }
                        }
                    }
                    SettingCard {
                        idx: 3; title: "Corner Radius"
                        showSlider: true; sliderVal: Math.round(settings.wmRadius * 100 / 24); sliderText: settings.wmRadius + " px"
                        onSliderEdited: function(p) {
                            var v = Math.round(p * 24 / 100)
                            if (v !== settings.wmRadius) {
                                settings.wmRadius = v
                                settings.runUmbriel(["set", "radius", String(v)])
                            }
                        }
                    }
                    SettingCard {
                        idx: 4; title: "Window Opacity"
                        showSlider: true; sliderVal: Math.round((settings.wmOpacity - 0.5) * 100 / 0.5); sliderText: Math.round(settings.wmOpacity * 100) + "%"
                        onSliderEdited: function(p) {
                            var v = Math.round((0.5 + (p / 100) * 0.5) * 100) / 100
                            if (v !== settings.wmOpacity) {
                                settings.wmOpacity = v
                                settings.runUmbriel(["set", "opacity", String(v)])
                            }
                        }
                    }
                    SettingCard { idx: 5; title: "Shadows";    subtitle: settings.wmShadow ? "On" : "Off"; hasToggle: true; toggleOn: settings.wmShadow }
                    SettingCard { idx: 6; title: "Animations"; subtitle: settings.wmAnim   ? "On" : "Off"; hasToggle: true; toggleOn: settings.wmAnim }
                    SettingCard { idx: 7; title: "Blur";       subtitle: settings.wmBlur   ? "On" : "Off"; hasToggle: true; toggleOn: settings.wmBlur }
                    SettingCard {
                        idx: 8; title: "Blur Passes"
                        showSlider: true; sliderVal: Math.round((settings.wmBlurPasses - 1) * 100 / 5); sliderText: String(settings.wmBlurPasses)
                        onSliderEdited: function(p) {
                            var v = 1 + Math.round(p * 5 / 100)
                            if (v !== settings.wmBlurPasses) {
                                settings.wmBlurPasses = v
                                settings.runUmbriel(["set", "blur-passes", String(v)])
                            }
                        }
                    }
                    SettingCard {
                        idx: 9; title: "Blur Radius"
                        showSlider: true; sliderVal: Math.round(settings.wmBlurRadius * 100 / 20); sliderText: settings.wmBlurRadius + " px"
                        onSliderEdited: function(p) {
                            var v = Math.round(p * 20 / 100)
                            if (v !== settings.wmBlurRadius) {
                                settings.wmBlurRadius = v
                                settings.runUmbriel(["set", "blur-radius", String(v)])
                            }
                        }
                    }
                }
                }
                }
            }
        }
    }
}
