import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: lock

    // === Properties ===
    required property var theme
    required property var clock
    required property string wallpaperPath
    required property string lockType
    property int islandWidth: 220
    property int islandHeight: 40

    property bool failed: false
    property bool busy: false
    property bool closing: false
    property string pamConfig: "login"
    property string user: Quickshell.env("USER")
    property string pending: ""
    property string pamInfo: ""
    property string avatarPath: ""
    property string selectedAvatarPath: ""
    readonly property string effectiveAvatarPath: selectedAvatarPath !== "" ? selectedAvatarPath : avatarPath
    property string lockscreenPath: ""
    property bool preLocking: false
    property bool postUnlocking: false
    property real curtainP: 0
    readonly property alias locked: sessionLock.locked

    // === Signals ===
    signal lockingStarted()
    signal unlocked()

    // === JS Helpers ===
    function lockNow() {
        if (sessionLock.locked || preLocking) return
        preLockStartDelay.stop()
        unlockDelay.stop()
        unsnapTimer.stop()
        failed = false
        busy = false
        pamInfo = ""
        avatarScan.running = true
        lockscreenScan.running = true
        lockingStarted()
        closing = false
        if (lock.lockType === "Island") {
            postUnlockAnim.stop()
            postUnlocking = false
            curtainP = 0
            preLocking = true
        } else {
            sessionLock.locked = true
        }
    }

    function submit(pw) {
        if (pw === "" || busy) return
        pending = pw
        pamInfo = ""
        busy = true
        failed = false
        if (!pam.start()) {
            busy = false
            failed = true
        }
    }

    // === Child Services & Surfaces ===
    Process {
        id: avatarScan
        running: true
        command: ["sh", "-c", "find -L \"$HOME/.config/quickshell/wallpaper/avatar\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' \\) 2>/dev/null | sort | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: lock.avatarPath = text.trim()
        }
    }

    Process {
        id: lockscreenScan
        running: true
        command: ["sh", "-c", "find -L \"$HOME/.config/quickshell/wallpaper/lockscreen\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' \\) 2>/dev/null | sort | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: lock.lockscreenPath = text.trim()
        }
    }

    Timer {
        id: preLockStartDelay
        interval: 24
        repeat: false
        onTriggered: if (lock.preLocking && !preLockAnim.running) preLockAnim.restart()
    }

    Timer {
        id: unlockDelay
        interval: 16
        onTriggered: postUnlockAnim.restart()
    }

    Timer {
        id: unsnapTimer
        interval: 120
        repeat: false
        onTriggered: if (!sessionLock.locked) lock.unlocked()
    }

    IpcHandler {
        target: "lock"
        function lock(): void { lock.lockNow() }
    }

    PamContext {
        id: pam
        config: lock.pamConfig
        onPamMessage: {
            if (responseRequired) {
                respond(lock.pending)
                lock.pending = ""
            } else if (message && message.trim() !== "") lock.pamInfo = message.trim()
        }
        onCompleted: function(result) {
            lock.pending = ""
            if (result === PamResult.Success) {
                lock.failed = false
                lock.pamInfo = ""
                lock.busy = false
                if (lock.lockType === "Island") {
                    lock.curtainP = 1
                    lock.postUnlocking = true
                    lock.closing = true
                } else {
                    lock.closing = true
                }
            } else {
                lock.busy = false
                lock.failed = true
            }
        }
    }

    NumberAnimation {
        id: preLockAnim
        target: lock
        property: "curtainP"
        from: 0
        to: 1
        duration: 700
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.16, 1, 0.3, 1, 1, 1]
        onFinished: sessionLock.locked = true
    }

    NumberAnimation {
        id: postUnlockAnim
        target: lock
        property: "curtainP"
        from: 1
        to: 0
        duration: 650
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.16, 1, 0.3, 1, 1, 1]
        onFinished: {
            lock.postUnlocking = false
            lock.unlocked()
        }
    }

    // GPU-translated dimmed wallpaper curtain over live windows during Island lock/unlock
    Loader {
        active: lock.preLocking || (lock.lockType === "Island" && sessionLock.locked) || lock.postUnlocking
        sourceComponent: Variants {
            model: Quickshell.screens

    PanelWindow {
        required property var modelData
        screen: modelData
        WlrLayershell.keyboardFocus: lock.preLocking ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        visible: lock.preLocking || lock.postUnlocking
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-lock-curtain"

        Item {
            width: parent.width
            height: parent.height
            y: -height * (1 - lock.curtainP)

            Rectangle {
                anchors.fill: parent
                color: lock.theme.pal.bg
                visible: curtainBg.status !== Image.Ready
            }

            Image {
                id: curtainBg
                anchors.fill: parent
                source: lock.theme.fileUrl(lock.wallpaperPath)
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: false
                sourceSize.width: modelData.width > 0 ? modelData.width : 1920
                sourceSize.height: modelData.height > 0 ? modelData.height : 1080
                function maybeStartPreLock() {
                    if (lock.preLocking && !preLockAnim.running && (status === Image.Null || status === Image.Ready || status === Image.Error))
                        preLockStartDelay.restart()
                }
                Component.onCompleted: maybeStartPreLock()
                onStatusChanged: maybeStartPreLock()
            }

            MultiEffect {
                anchors.fill: parent
                source: curtainBg
                blurEnabled: false
                brightness: -0.04
                saturation: 0.1
            }
        }

        // Keep the island pill visible above the curtain during lock/unlock transitions
        Rectangle {
            readonly property int rad: lock.theme.isBar ? 0 : Math.min(lock.theme.rd.r, Math.min(width, height) / 2)
            width: lock.theme.isBar ? parent.width : Math.max(lock.islandWidth, Math.ceil(curtainLabel.implicitWidth) + 32)
            height: lock.islandHeight
            anchors.horizontalCenter: parent.horizontalCenter
            y: lock.theme.place === "Bottom"
                ? (parent.height - height - lock.theme.gap)
                : lock.theme.gap
            color: Qt.alpha(lock.theme.pal.bg, lock.theme.op)
            topLeftRadius:     (lock.theme.isFlat && (lock.theme.place === "Top"    || lock.theme.place === "Left"))  ? 0 : rad
            topRightRadius:    (lock.theme.isFlat && (lock.theme.place === "Top"    || lock.theme.place === "Right")) ? 0 : rad
            bottomLeftRadius:  (lock.theme.isFlat && (lock.theme.place === "Bottom" || lock.theme.place === "Left"))  ? 0 : rad
            bottomRightRadius: (lock.theme.isFlat && (lock.theme.place === "Bottom" || lock.theme.place === "Right")) ? 0 : rad

            Text {
                id: curtainLabel
                anchors.centerIn: parent
                text: lock.postUnlocking ? "Unlocked" : "Locked"
                color: lock.theme.pal.fg
                font.pixelSize: 15
                font.weight: Font.ExtraBold
                font.letterSpacing: 0.6
            }
        }
    }

        }
    }

    WlSessionLock {
        id: sessionLock
        locked: false
        onLockedChanged: if (!locked && !lock.postUnlocking) unsnapTimer.restart()

        WlSessionLockSurface {
            id: surface
            color: "black"

            property string activeLockType: ["Classic", "Zen", "Prism", "Island"].indexOf(lock.lockType) >= 0 ? lock.lockType : "Classic"
            property real p: activeLockType === "Island" ? 1 : 0 // Fade + blur progress
            property real q: activeLockType === "Island" ? 1 : 0 // Content fade + slide progress

            ParallelAnimation {
                id: openAnim
                NumberAnimation { target: surface; property: "p"; from: surface.activeLockType === "Island" ? 1 : 0; to: 1; duration: surface.activeLockType === "Island" ? 1 : 900; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                SequentialAnimation {
                    PauseAnimation { duration: surface.activeLockType === "Island" ? 0 : 120 }
                    NumberAnimation { target: surface; property: "q"; from: surface.activeLockType === "Island" ? 1 : 0; to: 1; duration: surface.activeLockType === "Island" ? 1 : 800; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                }
            }

            ParallelAnimation {
                id: closeAnim
                NumberAnimation { target: surface; property: "q"; to: surface.activeLockType === "Island" ? 1 : 0; duration: surface.activeLockType === "Island" ? 80 : 320; easing.type: Easing.InOutCubic }
                NumberAnimation { target: surface; property: "p"; to: surface.activeLockType === "Island" ? 1 : 0; duration: surface.activeLockType === "Island" ? 40 : 520; easing.type: Easing.InOutCubic }
                onFinished: {
                    if (surface.activeLockType === "Island") unlockDelay.restart()
                    sessionLock.locked = false
                }
            }

            // Small delay so WlSessionLockSurface maps before hiding pre-lock curtain
            Timer {
                id: surfaceMapTimer
                interval: 80
                running: true
                repeat: false
                onTriggered: {
                    lock.preLocking = false
                    openAnim.start()
                }
            }

            Connections {
                target: lock
                function onClosingChanged() {
                    if (lock.closing) {
                        surfaceMapTimer.stop()
                        openAnim.stop()
                        closeAnim.start()
                    }
                }
            }

            // Fixed home wallpaper base (prevents black screen since ext-session-lock hides desktop layers)
            Image {
                id: bg
                anchors.fill: parent
                property string activeBg: surface.activeLockType === "Island"
                    ? lock.wallpaperPath
                    : (lock.lockscreenPath !== "" ? lock.lockscreenPath : lock.wallpaperPath)
                source: lock.theme.fileUrl(activeBg)
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: false
                sourceSize.width: surface.screen ? surface.screen.width : 1920
                sourceSize.height: surface.screen ? surface.screen.height : 1080
            }

            // Sliding blur curtain: wipes down over wallpaper on lock and up on unlock in Island mode
            Item {
                id: blurCurtain
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: surface.activeLockType === "Island" ? Math.round(parent.height * surface.p) : parent.height
                clip: true

                MultiEffect {
                    width: surface.width
                    height: surface.height
                    source: bg
                    blurEnabled: surface.activeLockType !== "Island"
                    blur: surface.activeLockType === "Island" ? 0.45 : 0.55
                    blurMax: 48
                    brightness: surface.activeLockType === "Island" ? -0.04 : -0.08
                    saturation: 0.1
                    opacity: surface.activeLockType === "Island" ? 1 : surface.p
                    layer.enabled: true
                }
            }

            // Soft top + bottom shade for legibility
            Rectangle {
                visible: surface.activeLockType !== "Island"
                opacity: surface.p
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0;  color: Qt.rgba(0, 0, 0, 0.30) }
                    GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.05) }
                    GradientStop { position: 1.0;  color: Qt.rgba(0, 0, 0, 0.45) }
                }
            }

            // === Zen & Prism Layouts ===
            Item {
                id: modernLayouts
                anchors.fill: parent
                property string t: surface.activeLockType
                property real rise: 16 * (1 - surface.q)
                visible: t === "Zen" || t === "Prism"
                opacity: surface.q

                // Zen: whisper-quiet corner time
                Item {
                    visible: modernLayouts.t === "Zen"
                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0;  color: Qt.rgba(0, 0, 0, 0.34) }
                            GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.06) }
                            GradientStop { position: 1.0;  color: Qt.rgba(0, 0, 0, 0.30) }
                        }
                    }

                    Column {
                        x: parent.width * 0.07
                        y: parent.height * 0.13 + modernLayouts.rise
                        spacing: 10

                        Rectangle { width: 44; height: 2; radius: 1; color: lock.theme.pal.accent }
                        Text {
                            text: Qt.formatDateTime(lock.clock.date, "h:mm")
                            color: Qt.rgba(1, 1, 1, 0.96)
                            font.pixelSize: 94
                            font.weight: Font.ExtraLight
                            font.letterSpacing: -3
                        }
                        Text {
                            text: Qt.formatDateTime(lock.clock.date, "dddd, MMMM d").toUpperCase()
                            color: Qt.rgba(1, 1, 1, 0.62)
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.letterSpacing: 3.4
                        }
                    }
                }

                // Prism: asymmetric split — accent clock left, glass card right
                Item {
                    visible: modernLayouts.t === "Prism"
                    anchors.fill: parent

                    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28) }

                    Row {
                        x: parent.width * 0.08
                        y: (parent.height - height) / 2 + modernLayouts.rise
                        spacing: 22

                        Rectangle {
                            width: 4
                            height: 150
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: lock.theme.pal.accent }
                                GradientStop { position: 1.0; color: lock.theme.pal.accent2 }
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Text {
                                text: Qt.formatDateTime(lock.clock.date, "dddd, MMMM d")
                                color: Qt.rgba(1, 1, 1, 0.72)
                                font.pixelSize: 16
                                font.weight: Font.Medium
                            }
                            Row {
                                spacing: 2
                                Text {
                                    text: Qt.formatDateTime(lock.clock.date, "HH")
                                    color: "white"
                                    font.pixelSize: 116
                                    font.weight: Font.Black
                                    font.letterSpacing: -3
                                }
                                Text {
                                    text: ":" + Qt.formatDateTime(lock.clock.date, "mm")
                                    color: lock.theme.pal.accent
                                    font.pixelSize: 116
                                    font.weight: Font.Black
                                    font.letterSpacing: -3
                                }
                            }
                            Row {
                                spacing: 8
                                Rectangle { width: 7; height: 7; radius: 3.5; color: lock.theme.pal.accent; anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    text: "Locked  ·  " + lock.user
                                    color: Qt.rgba(1, 1, 1, 0.58)
                                    font.pixelSize: 13
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }

                    Rectangle {
                        x: parent.width * 0.69 - width / 2
                        y: (parent.height - height) / 2 + modernLayouts.rise
                        width: 330
                        height: 256
                        radius: 28
                        color: Qt.rgba(0, 0, 0, 0.44)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.20)

                        Rectangle {
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.topMargin: 1
                            width: parent.width - 48
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.24)
                        }
                    }
                }
            }

            // === Classic Layout Clock ===
            Column {
                id: clockBlock
                visible: surface.activeLockType === "Classic"
                x: (parent.width - width) / 2
                y: parent.height * 0.12 - 28 * (1 - surface.q)
                opacity: surface.q
                spacing: 0

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(lock.clock.date, "ddd MMM d")
                    color: Qt.rgba(1, 1, 1, 0.92)
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(lock.clock.date, "h:mm")
                    color: Qt.rgba(1, 1, 1, 0.94)
                    font.pixelSize: 128
                    font.weight: Font.Bold
                }
            }

            // === Island Layout (top island pill: shows "Locked" -> password dots when typing) ===
            Item {
                id: islandLockWrap
                visible: surface.activeLockType === "Island"
                anchors.fill: parent
                opacity: surface.q
                property bool islandFailFlash: false

                Timer {
                    id: islandFailTimer
                    interval: 1000
                    repeat: false
                    onTriggered: islandLockWrap.islandFailFlash = false
                }

                Rectangle {
                    id: islandLockPill
                    readonly property int rad: lock.theme.isBar ? 0 : Math.min(lock.theme.rd.r, Math.min(width, height) / 2)
                    readonly property int dotCount: Math.min(islandPasswordInput.text.length, 15)
                    readonly property int dotsW: dotCount > 0 ? (dotCount * 7 + (dotCount - 1) * 4 + 40) : lock.islandWidth
                    readonly property int labelW: Math.ceil(lockLabel.implicitWidth) + 32
                    width: lock.theme.isBar ? parent.width : Math.max(lock.islandWidth, dotCount > 0 ? dotsW : labelW)
                    height: lock.islandHeight
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: lock.theme.place === "Bottom"
                        ? (parent.height - height - lock.theme.gap)
                        : lock.theme.gap
                    clip: true
                    color: Qt.alpha(lock.theme.pal.bg, lock.theme.op)
                    border.width: islandLockWrap.islandFailFlash ? 1 : 0
                    border.color: islandLockWrap.islandFailFlash ? lock.theme.danger : "transparent"
                    topLeftRadius:     (lock.theme.isFlat && (lock.theme.place === "Top"    || lock.theme.place === "Left"))  ? 0 : rad
                    topRightRadius:    (lock.theme.isFlat && (lock.theme.place === "Top"    || lock.theme.place === "Right")) ? 0 : rad
                    bottomLeftRadius:  (lock.theme.isFlat && (lock.theme.place === "Bottom" || lock.theme.place === "Left"))  ? 0 : rad
                    bottomRightRadius: (lock.theme.isFlat && (lock.theme.place === "Bottom" || lock.theme.place === "Right")) ? 0 : rad

                    Behavior on width { NumberAnimation { duration: lock.theme.dur(180); easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: lock.theme.tHover(); easing.type: Easing.OutCubic } }

                    transform: Translate { id: islandShakeTranslate; x: 0 }
                    SequentialAnimation {
                        id: islandShakeAnim
                        NumberAnimation { target: islandShakeTranslate; property: "x"; to: -10; duration: 50; easing.type: Easing.OutQuad }
                        NumberAnimation { target: islandShakeTranslate; property: "x"; to: 10;  duration: 70; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: islandShakeTranslate; property: "x"; to: -6;  duration: 60; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: islandShakeTranslate; property: "x"; to: 0;   duration: 50; easing.type: Easing.InQuad }
                    }

                    // Hidden input captures keystrokes without cursor/scroll/clipping artifacts
                    TextInput {
                        id: islandPasswordInput
                        width: 1
                        height: 1
                        opacity: 0
                        Keys.onEscapePressed: text = ""
                        echoMode: TextInput.Password
                        focus: surface.activeLockType === "Island"
                        enabled: !lock.busy && surface.activeLockType === "Island"
                        onAccepted: { lock.submit(text); text = "" }
                        onTextChanged: if (text !== "") lock.failed = false
                        Component.onCompleted: if (surface.activeLockType === "Island") forceActiveFocus()
                    }

                    // Geometric password dots
                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        visible: islandPasswordInput.text.length > 0
                        Repeater {
                            model: islandLockPill.dotCount
                            delegate: Rectangle {
                                width: 7
                                height: 7
                                radius: 3.5
                                color: lock.theme.pal.fg
                            }
                        }
                    }

                    Text {
                        id: lockLabel
                        anchors.centerIn: parent
                        opacity: islandPasswordInput.text === "" ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: lock.theme.tFade(); easing.type: Easing.OutCubic } }
                        text: lock.closing ? "Unlocked" : (lock.busy ? "Checking…" : (islandLockWrap.islandFailFlash ? "Wrong password" : "Locked"))
                        color: islandLockWrap.islandFailFlash ? lock.theme.danger : lock.theme.pal.fg
                        font.pixelSize: 15
                        font.weight: Font.ExtraBold
                        font.letterSpacing: 0.6
                    }
                }

                // Faillock / PAM status notice underneath the island
                Rectangle {
                    visible: lock.pamInfo !== ""
                    anchors.top: islandLockPill.bottom
                    anchors.topMargin: 8
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width - 40, pamInfoText.implicitWidth + 24)
                    height: pamInfoText.implicitHeight + 12
                    radius: lock.theme.cr(height)
                    color: Qt.alpha(lock.theme.pal.bg, lock.theme.op)

                    Text {
                        id: pamInfoText
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, islandLockWrap.width - 64)
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: lock.pamInfo
                        color: lock.theme.danger
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }
            }

            // === Login Block ===
            Column {
                id: loginBlock
                visible: surface.activeLockType !== "Island"
                opacity: surface.q
                x: surface.activeLockType === "Prism" ? parent.width * 0.69 - width / 2 : (parent.width - width) / 2
                y: surface.activeLockType === "Prism" ? (parent.height - height) / 2 : parent.height - height - (parent.height * 0.11 - 28 * (1 - surface.q))
                spacing: 10

                // Avatar: first image in ~/.config/quickshell/wallpaper/avatar, then ~/.face, else initial
                Rectangle {
                    visible: surface.activeLockType === "Classic" || surface.activeLockType === "Prism"
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: surface.activeLockType === "Classic" ? 76 : 66
                    height: width
                    radius: width / 2
                    color: Qt.rgba(1, 1, 1, 0.18)
                    border.width: surface.activeLockType === "Classic" ? 1 : 2
                    border.color: surface.activeLockType === "Classic" ? Qt.rgba(1, 1, 1, 0.35) : Qt.alpha(lock.theme.pal.accent, 0.75)

                    Text {
                        anchors.centerIn: parent
                        visible: faceImg.status !== Image.Ready
                        text: lock.user.length ? lock.user[0].toUpperCase() : "?"
                        color: "white"
                        font.pixelSize: 32
                        font.weight: Font.DemiBold
                    }
                    Image {
                        id: faceImg
                        anchors.fill: parent
                        source: lock.effectiveAvatarPath !== ""
                            ? lock.theme.fileUrl(lock.effectiveAvatarPath)
                            : lock.theme.fileUrl(Quickshell.env("HOME") + "/.face")
                        sourceSize.width: 192
                        sourceSize.height: 192
                        fillMode: Image.PreserveAspectCrop
                        visible: false
                        asynchronous: true
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: faceImg
                        visible: faceImg.status === Image.Ready
                        maskEnabled: true
                        maskSource: faceMask
                    }
                    Rectangle { id: faceMask; anchors.fill: parent; radius: 38; visible: false; layer.enabled: true }
                }

                Text {
                    visible: surface.activeLockType === "Classic" || surface.activeLockType === "Prism"
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: lock.user
                    color: "white"
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }

                // Password pill
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 240
                    height: surface.activeLockType === "Classic" ? 34 : 46

                    transform: Translate { id: shakeT }

                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: shakeT; property: "x"; to: -10; duration: 50; easing.type: Easing.OutQuad }
                        NumberAnimation { target: shakeT; property: "x"; to: 10;  duration: 70; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: shakeT; property: "x"; to: -6;  duration: 60; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: shakeT; property: "x"; to: 0;   duration: 50; easing.type: Easing.InQuad }
                    }

                    Rectangle {
                        width: 240
                        height: parent.height
                        radius: height / 2
                        color: surface.activeLockType === "Classic" ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.10)
                        border.width: 1
                        border.color: lock.failed ? "#ff5c7a" : Qt.rgba(1, 1, 1, pwInput.activeFocus ? 0.55 : 0.25)

                        Behavior on border.color { ColorAnimation { duration: lock.theme.tHover(); easing.type: Easing.OutCubic } }

                        TextInput {
                            id: pwInput
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            verticalAlignment: TextInput.AlignVCenter
                            horizontalAlignment: TextInput.AlignHCenter
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            color: "white"
                            font.pixelSize: 13
                            clip: true
                            focus: surface.activeLockType !== "Island"
                            enabled: !lock.busy && surface.activeLockType !== "Island"
                            onAccepted: { lock.submit(text); text = "" }
                            onTextChanged: if (text !== "") lock.failed = false
                            Component.onCompleted: if (surface.activeLockType !== "Island") forceActiveFocus()
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: pwInput.text === ""
                            text: lock.busy ? "Checking..." : "Enter Password"
                            color: Qt.rgba(1, 1, 1, 0.55)
                            font.pixelSize: 13
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 260
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    visible: surface.activeLockType === "Classic" || lock.failed
                    text: lock.failed ? "Incorrect password. Try again." : "Your password is required to log in"
                    color: lock.failed ? "#ff8aa0" : Qt.rgba(1, 1, 1, 0.75)
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }

            Connections {
                target: lock
                function onFailedChanged() {
                    if (lock.failed) {
                        if (surface.activeLockType === "Island") {
                            islandLockWrap.islandFailFlash = true
                            islandFailTimer.restart()
                            islandShakeAnim.restart()
                            islandPasswordInput.forceActiveFocus()
                        } else {
                            shakeAnim.restart()
                            pwInput.forceActiveFocus()
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                z: -1
                onClicked: {
                    if (surface.activeLockType === "Island") islandPasswordInput.forceActiveFocus()
                    else pwInput.forceActiveFocus()
                }
            }
        }
    }
}
