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

    property bool failed: false
    property bool busy: false
    property bool closing: false
    property string pamConfig: "login"
    property string user: Quickshell.env("USER")
    property string pending: ""
    property string avatarPath: ""
    property string selectedAvatarPath: ""
    readonly property string effectiveAvatarPath: selectedAvatarPath !== "" ? selectedAvatarPath : avatarPath
    property string lockscreenPath: ""
    readonly property alias locked: sessionLock.locked

    // === Signals ===
    signal lockingStarted()
    signal unlocked()

    // === JS Helpers ===
    function lockNow() {
        avatarScan.running = true
        lockscreenScan.running = true
        lockingStarted()
        closing = false
        sessionLock.locked = true
    }

    function submit(pw) {
        if (pw === "" || busy) return
        pending = pw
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
            if (responseRequired) respond(lock.pending)
        }
        onCompleted: function(result) {
            lock.busy = false
            if (result === PamResult.Success) {
                lock.failed = false
                lock.closing = true
            } else {
                lock.failed = true
            }
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: false
        onLockedChanged: if (!locked) unsnapTimer.restart()

        WlSessionLockSurface {
            id: surface
            color: "black"

            property string activeLockType: ["Classic", "Zen", "Prism"].indexOf(lock.lockType) >= 0 ? lock.lockType : "Classic"
            property real p: 0 // Fade + blur progress
            property real q: 0 // Content fade + slide progress

            ParallelAnimation {
                id: openAnim
                NumberAnimation { target: surface; property: "p"; from: 0; to: 1; duration: 900; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                SequentialAnimation {
                    PauseAnimation { duration: 120 }
                    NumberAnimation { target: surface; property: "q"; from: 0; to: 1; duration: 800; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                }
            }

            ParallelAnimation {
                id: closeAnim
                NumberAnimation { target: surface; property: "q"; to: 0; duration: 320; easing.type: Easing.InOutCubic }
                NumberAnimation { target: surface; property: "p"; to: 0; duration: 520; easing.type: Easing.InOutCubic }
                onFinished: {
                    sessionLock.locked = false
                    unsnapTimer.restart()
                }
            }

            // Small delay so the wallpaper decodes/uploads before the first animated frame
            Timer { interval: 80; running: true; repeat: false; onTriggered: openAnim.start() }

            Connections {
                target: lock
                function onClosingChanged() {
                    if (lock.closing) {
                        openAnim.stop()
                        closeAnim.start()
                    }
                }
            }

            // Wallpaper background (first image in wallpaper/lockscreen, else current wallpaper)
            Image {
                id: bg
                anchors.fill: parent
                property string activeBg: lock.lockscreenPath !== "" ? lock.lockscreenPath : lock.wallpaperPath
                source: activeBg !== ""
                    ? "file://" + activeBg.split("/").map(encodeURIComponent).join("/")
                    : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: true
                sourceSize.width: surface.screen ? surface.screen.width : 1920
            }

            MultiEffect {
                anchors.fill: parent
                source: bg
                blurEnabled: true
                blur: 0.55
                blurMax: 48
                brightness: -0.08
                saturation: 0.1
                opacity: surface.p
                layer.enabled: true
            }

            // Soft top + bottom shade for legibility
            Rectangle {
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

            // === Login Block ===
            Column {
                id: loginBlock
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
                            ? "file://" + lock.effectiveAvatarPath.split("/").map(encodeURIComponent).join("/")
                            : "file://" + Quickshell.env("HOME") + "/.face"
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
                            focus: true
                            enabled: !lock.busy
                            onAccepted: { lock.submit(text); text = "" }
                            onTextChanged: if (text !== "") lock.failed = false
                            Component.onCompleted: forceActiveFocus()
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
                        shakeAnim.restart()
                        pwInput.forceActiveFocus()
                    }
                }
            }

            MouseArea { anchors.fill: parent; z: -1; onClicked: pwInput.forceActiveFocus() }
        }
    }
}
