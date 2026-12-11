// ════════════════════════════════════════════════════════════════════
//  ISLAND  ·  Quickshell shell  ·  Modularized Orchestrator
//  Layout:
//    1. Core Services (clock, notifications, IPC, persistent state, theme)
//    2. Background Layers (wallpaper, lock screen, idle dim, space reservation)
//    3. Main PanelWindow (state, helpers, background processes, input, island)
// ════════════════════════════════════════════════════════════════════
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "components"
import "services"

Scope {
    id: root

    // === Core Services ===
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    property var wallpaperPalette: null

    FileView {
        id: wallPalView
        path: Quickshell.env("HOME") + "/.config/quickshell/themes/wallpaper/palette.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var parsed = JSON.parse(text())
                if (parsed && parsed.bg) root.wallpaperPalette = parsed
            } catch (e) {}
        }
    }

    ShellTheme {
        id: theme
        paletteName: store.adapter.palette
        lightMode: store.adapter.lightMode
        wallpaperPalette: root.wallpaperPalette
        roundingName: store.adapter.rounding
        innerRoundingName: store.adapter.innerRounding
        typeName: store.adapter.type
        place: store.adapter.placement
        opacityStr: store.adapter.opacity
        animSpeedName: store.adapter.animSpeed
        snap: win.snap
    }

    SystemMonitorService {
        id: monitorService
        active: win.isMonitor || (win.isSystem && win.settingsTab === 2)
    }

    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        onNotification: function(n) {
            n.tracked = true
            if (!win.expanded) {
                win.toastApp = n.appName || "Notification"
                win.toastSummary = n.summary || ""
                win.toastBody = (n.body || "").replace(/\n/g, " ")
                win.toastCritical = (n.urgency === NotificationUrgency.Critical)
                win.toastVisible = true
                if (win.toastCritical) toastTimer.stop()
                else toastTimer.restart()
            }
        }
    }

    Timer {
        id: toastTimer
        interval: 4000
        repeat: false
        onTriggered: win.toastVisible = false
    }

    IpcHandler {
        target: "island"
        function brightnessUp(): void { win.stepBrightness(5) }
        function brightnessDown(): void { win.stepBrightness(-5) }
        function volumeUp(): void { win.stepVolume(5) }
        function volumeDown(): void { win.stepVolume(-5) }
        function toggle(): void {
            var subPages = ["system", "launcher", "media", "notifications", "capture", "monitor", "clipboard", "terminal", "shelf", "notes"]
            if (win.expanded && subPages.indexOf(win.page) >= 0) {
                win.page = "main"
                win.selected = 0
                win.searchQuery = ""
                return
            }
            win.shelfAuto = false
            win.expanded = !win.expanded
        }
        function quick(): void { win.togglePage("system", true) }
        function launcher(): void { win.togglePage("launcher", false) }
        function clipboard(): void { win.togglePage("clipboard", false) }
        function terminal(): void { win.togglePage("terminal", false) }
        function media(): void { win.togglePage("media", false) }
        function notifications(): void { win.togglePage("notifications", true) }
        function capture(): void { win.togglePage("capture", false) }
        function monitor(): void { win.togglePage("monitor", false) }
        function shelf(): void { win.togglePage("shelf", false) }
        function notes(): void { win.togglePage("notes", false) }
        function shelfAdd(path: string): void { win.shelfAdd([path]); win.shelfOpenAfter() }
        function shotFull(): void { Quickshell.execDetached(["sh", "-c", "$HOME/.config/quickshell/scripts/screenshot.sh full"]) }
        function shotArea(): void { Quickshell.execDetached(["sh", "-c", "$HOME/.config/quickshell/scripts/screenshot.sh"]) }
        function shotWindow(): void { win.startShot("window") }
        function shotFile(path: string): void { win.shotRequest = path }
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.config/quickshell/state.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) writeAdapter()
        }
        adapter: JsonAdapter {
            property string palette: "OLED Mint"
            property bool lightMode: false
            property string wallpaper: ""
            property string avatar: ""
            onWallpaperChanged: if (palette === "Wallpaper") root.applyTheme()
            property string wallDir: ""     // empty = ~/.config/quickshell/wallpaper
            property int wallEvery: 0       // minutes between random wallpapers, 0 = off
            property int lastWallEvery: 10
            property string rounding: "Round"
            property string innerRounding: "Round"
            property string placement: "Top"
            property string type: "Pill"
            property string opacity: "1.0"
            property string animSpeed: "Normal"
            property string lockType: "Classic"
            property int idleLockIdx: 0
            property int idleSuspendIdx: 0
            property int idleLogoutIdx: 0
            property int idleDimIdx: 0
            property int lvPillW: 3
            property int lvPillH: 3
            property int lvNotchW: 3
            property int lvNotchH: 3
            property int lvBarH: 3
            property string hotspotSsid: "Island-Hotspot"
            property string hotspotPass: ""
            property string notesText: ""
        }
    }

    // === Random Wallpaper Timer ===
    Timer {
        id: wallTimer
        interval: Math.max(1, store.adapter.wallEvery) * 60000
        running: store.adapter.wallEvery > 0
        repeat: true
        onTriggered: wallPick.running = true
    }

    Process {
        id: wallPick
        command: [
            "sh", "-c",
            "find -L \"$1\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) ! -path \"$2\" | shuf -n1",
            "sh",
            store.adapter.wallDir !== "" ? store.adapter.wallDir.replace(/^~/, Quickshell.env("HOME")) : Quickshell.env("HOME") + "/.config/quickshell/wallpaper",
            store.adapter.wallpaper
        ]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "") store.adapter.wallpaper = text.trim()
        }
    }

    function cycleWallTimer() {
        var steps = [0, 5, 10, 15, 30, 60]
        store.adapter.wallEvery = steps[(steps.indexOf(store.adapter.wallEvery) + 1) % steps.length]
        if (store.adapter.wallEvery > 0) wallTimer.restart()
    }

    function applyTheme() {
        Quickshell.execDetached([
            "bash",
            Quickshell.env("HOME") + "/.config/quickshell/scripts/apply-theme.sh",
            store.adapter.palette,
            store.adapter.lightMode ? "light" : "dark",
            store.adapter.wallpaper
        ])
    }

    function toggleDarkLight() {
        store.adapter.lightMode = !store.adapter.lightMode
        root.applyTheme()
    }

    // === Background & System Layers ===
    WallpaperLayer {
        wallpaperPath: store.adapter.wallpaper
        animDuration: theme.dur(1100)
    }

    LockScreen {
        id: lock
        selectedAvatarPath: store.adapter.avatar
        theme: theme
        clock: clock
        wallpaperPath: store.adapter.wallpaper
        lockType: store.adapter.lockType
        onLockingStarted: {
            win.snap = true
            win.expanded = false
        }
        onUnlocked: win.snap = false
    }

    IdleDimLayer {
        dimmed: win.dimmed
        locked: lock.locked
    }

    // Screen space reservation
    PanelWindow {
        screen: win.screen
        visible: true
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "island-space"
        anchors {
            top: win.place !== "Bottom"
            bottom: win.place !== "Top"
            left: win.place !== "Right"
            right: win.place !== "Left"
        }
        implicitWidth: win.tThk
        implicitHeight: win.tThk
        exclusiveZone: win.tThk + 10
    }

    // === Main Island Window ===
    PanelWindow {
        id: win

        // === Navigation & Page State ===
        property bool expanded: false
        property bool snap: false
        property string page: "main"
        property int selected: 0
        property bool fromMenu: false
        property bool fromSystem: false
        property var selMemory: ({})
        property string searchQuery: ""
        property var wallItems: []
        property var avatarItems: []
        property int rowH: 42

        readonly property bool isWall: expanded && page === "wallpaper"
        readonly property bool isAvatar: expanded && page === "avatar"
        readonly property bool isTheme: expanded && page === "theme"
        readonly property bool isCarousel: isWall || isTheme || isAvatar
        readonly property bool isLauncher: expanded && (page === "launcher" || page === "clipboard" || page === "terminal")
        readonly property bool isSystem: expanded && page === "system"
        readonly property bool isMedia: expanded && page === "media"
        readonly property bool isNotif: expanded && page === "notifications"
        readonly property bool isCapture: expanded && page === "capture"
        readonly property bool isWifi: expanded && page === "wifi"
        readonly property bool isHotspotPage: expanded && page === "hotspot"
        readonly property bool isBt: expanded && page === "bluetooth"
        readonly property bool isNetList: isWifi || isBt
        readonly property bool isMonitor: expanded && page === "monitor"
        readonly property bool isShelf: expanded && page === "shelf"
        readonly property bool isNotes: expanded && page === "notes"
        readonly property bool isShot: expanded && page === "shot"
        readonly property bool hasSearch: isCarousel || isLauncher || isNotif
        readonly property bool isPreview: expanded && isLayoutPage(page)
        readonly property bool isApp: expanded && appPages.indexOf(page) >= 0

        // === Page Dimensions ===
        property int notesW: 500
        property int notesH: Math.max(180, Math.min(Math.round(scrH * 0.65), Math.round(notesPage.editImplicitHeight) + 104))
        property int shotW: Math.min(Math.max(500, shotPanel.imgImplicitWidth + 32), Math.round(scrW * 0.72))
        property int shotH: Math.min(Math.max(340, shotPanel.imgImplicitHeight + 84), Math.round(scrH * 0.72))
        property int pvCols: Math.max(1, Math.min(5, items.length))
        property int pvRows: Math.max(1, Math.ceil(items.length / pvCols))
        property int pvW: Math.max(300, pvCols * 150 + (pvCols - 1) * 8 + 24)
        property int pvH: pvRows * 128 + 66
        property int launchW: 500
        property int netW: 500
        property int mediaW: 500
        property int mediaH: 152
        property int notifW: 500
        property int notifH: notifPage.count === 0 ? 170 : Math.min(Math.round(scrH * 0.65), 116 + notifPage.count * 94)
        property int capW: 500
        property int capH: 312
        property int sysW: Math.min(700, Math.max(620, Math.round(scrW * 0.42)))
        property int sysH: settingsPage.contentH
        property int monW: 500
        property int monH: 300
        property int shelfW: 500
        property int shelfH: 242

        property var notifList: {
            var all = notifServer.trackedNotifications.values.slice()
            var q = searchQuery.toLowerCase()
            if (q === "") return all
            return all.filter(n => ((n.summary || "") + " " + (n.body || "") + " " + (n.appName || "")).toLowerCase().indexOf(q) !== -1)
        }

        // === File Shelf State ===
        property var shelf: []
        property bool shelfDragging: false
        property bool shelfAuto: false
        property string shelfMsg: ""

        // === Capture & Privacy State ===
        property int capTab: 0
        property int capStillIdx: 0
        property bool hasHypr: false
        property int capRecIdx: 0
        property bool capRecArea: false
        property bool capMicOn: false
        property bool recording: false
        property bool camInUse: false
        property bool micInUse: false
        readonly property bool micActive: micInUse && !(Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio && Pipewire.defaultAudioSource.audio.muted)
        property bool locInUse: false
        property bool screenInUse: false
        property int recSec: 0
        property string pendingCapture: ""
        property string shotRequest: ""

        // === Toast & OSD State ===
        property bool toastVisible: false
        property bool osdVisible: false
        property bool osdReady: false
        property string osdKind: "vol"
        property string osdLabel: ""
        property string osdText: ""
        property real osdFrac: 0
        property bool osdBad: false
        property bool showOsd: !expanded && osdVisible
        property bool lockOsd: osdKind === "caps" || osdKind === "num"
        property bool showToast: !expanded && toastVisible && !osdVisible
        property bool showMedia: !expanded && !showOsd && !showToast && mediaPlaying && theme.horiz && !theme.isBar
        property string briPath: ""
        property int briMaxV: 0
        property int briLast: -1
        property string toastApp: ""
        property string toastSummary: ""
        property string toastBody: ""
        property bool toastCritical: false

        // === System Panel State ===
        property int sysIdx: 0
        property int settingsTab: 0
        property bool wifiOn: false
        property bool btOn: false
        property bool hotspotOn: false
        property string wifiSsid: ""
        property string btDevice: ""
        property bool muted: false
        readonly property real volMax: 1.5
        property int volPct: 50
        property bool micMuted: false
        property int micPct: 100
        property int briPct: 50
        property double lastSlide: 0
        property int batPct: 100
        property bool batCharging: false
        property string powerProfile: "balanced"
        property var powerProfiles: ["power-saver", "balanced", "performance"]
        property bool caffeineOn: false
        property var cafDurations: [
            { label: "15m", sec: 900 },
            { label: "30m", sec: 1800 },
            { label: "1h",  sec: 3600 },
            { label: "2h",  sec: 7200 },
            { label: "∞",   sec: 0 }
        ]
        property int cafDurIdx: 1
        property var lockDelays: [
            { label: "Off", sec: 0 }, { label: "5m", sec: 300 }, { label: "10m", sec: 600 },
            { label: "20m", sec: 1200 }, { label: "30m", sec: 1800 }, { label: "45m", sec: 2700 }, { label: "60m", sec: 3600 }
        ]
        property var dimDelays: [
            { label: "Off", sec: 0 }, { label: "30s", sec: 30 }, { label: "1m", sec: 60 },
            { label: "2m", sec: 120 }, { label: "5m", sec: 300 }, { label: "10m", sec: 600 }
        ]
        property var suspendDelays: [
            { label: "Off", sec: 0 }, { label: "15m", sec: 900 }, { label: "30m", sec: 1800 },
            { label: "1h", sec: 3600 }, { label: "2h", sec: 7200 }, { label: "3h", sec: 10800 }
        ]
        property var logoutDelays: [
            { label: "Off", sec: 0 }, { label: "30m", sec: 1800 }, { label: "1h", sec: 3600 },
            { label: "2h", sec: 7200 }, { label: "3h", sec: 10800 }, { label: "4h", sec: 14400 }
        ]
        property bool dimmed: false
        property bool eyeCareOn: false
        property var eyeWarmths: [
            { label: "20%",  temp: 5600 },
            { label: "40%",  temp: 4700 },
            { label: "60%",  temp: 3800 },
            { label: "80%",  temp: 2900 },
            { label: "100%", temp: 2000 }
        ]
        property int eyeWarmIdx: 2
        property bool eyeRestart: false

        // === Media State ===
        property var mediaPlayer: {
            var l = Mpris.players.values
            for (var i = 0; i < l.length; i++) {
                if (l[i].isPlaying) return l[i]
            }
            return l.length > 0 ? l[0] : null
        }
        property bool mediaPlaying: mediaPlayer ? mediaPlayer.isPlaying : false
        property string mediaTitle: mediaPlayer ? (mediaPlayer.trackTitle || "") : ""
        property string mediaArtist: mediaPlayer ? (mediaPlayer.trackArtist || "") : ""
        property string mediaArt: mediaPlayer ? (mediaPlayer.trackArtUrl || "") : ""
        property real mediaLen: mediaPlayer ? Math.max(0, mediaPlayer.length || 0) : 0
        property real mediaPos: 0

        // === Network, Clipboard & Misc State ===
        property var wifiList: []
        property var btList: []
        property bool wifiPassMode: false
        property string wifiTarget: ""
        property bool wifiTryingNoPass: false
        property string netStatus: ""
        property string wallDir: store.adapter.wallDir !== ""
            ? store.adapter.wallDir.replace(/^~/, Quickshell.env("HOME"))
            : Quickshell.env("HOME") + "/.config/quickshell/wallpaper"
        property var clipItems: []
        property var termItems: []
        property int batWarned: 101
        property var lockState: null
        property var toggleQueue: []
        property double actionAt: 0
        property double statusAt: 0
        property int wheelAcc: 0

        // === Derived Layout ===
        property int scrW: win.screen ? win.screen.width : 1920
        property int scrH: win.screen ? win.screen.height : 1080
        property string place: theme.place
        property int lvLen: theme.ty.name === "Pill" ? store.adapter.lvPillW : store.adapter.lvNotchW
        property int lvThk: theme.ty.name === "Pill" ? store.adapter.lvPillH
            : (theme.ty.name === "Notch" ? store.adapter.lvNotchH : store.adapter.lvBarH)
        property int tLen: Math.round(theme.lvPx(theme.ty.len, lvLen) * (theme.horiz ? scrW : scrH) / 100)
        property int tThk: theme.lvPx(theme.ty.thk, lvThk)

        property var filteredApps: computeApps()
        property string avatarDir: Quickshell.env("HOME") + "/.config/quickshell/wallpaper/avatar"
        property var filteredWalls: wallItems.filter(it => searchQuery === "" || it.label.toLowerCase().indexOf(searchQuery.toLowerCase()) !== -1)
        property var filteredAvatars: avatarItems.filter(it => searchQuery === "" || it.label.toLowerCase().indexOf(searchQuery.toLowerCase()) !== -1)
        property var filteredThemes: theme.palettes.filter(p => searchQuery === "" || p.name.toLowerCase().indexOf(searchQuery.toLowerCase()) !== -1)

        property int cW: theme.horiz ? (theme.isBar ? win.width : tLen) : tThk
        property int cH: theme.horiz ? tThk : (theme.isBar ? win.height : tLen)
        property int eW: (theme.isBar && theme.horiz) ? win.width : Math.max(
            isShot ? shotW : isSystem ? sysW : isNotes ? notesW : isPreview ? pvW : isCarousel ? 820
            : (isLauncher ? launchW : (page === "main" ? groupBar.implicitWidth + 24 : 500)),
            cW
        )
        property int eH: (theme.isBar && !theme.horiz) ? win.height : Math.max(
            isShot ? shotH : isNotes ? notesH : isShelf ? shelfH : isPreview ? pvH : isCarousel ? 264
            : (isLauncher ? 117 + launchRows * rowH : (isSystem ? sysH : (isMonitor ? monH : (isMedia ? mediaH
            : (isNotif ? notifH : (isCapture ? capH : (isHotspotPage ? hsEdit.implicitHeight + 28
            : isNetList ? (wifiPassMode ? 120 : 62 + netRows * rowH)
            : (page === "main" ? groupBar.implicitHeight + 20 : listH + 20 + (isApp ? 52 : ((page === "nightLight" || page === "caffeine" || page === "wallTimer" || page === "powerProfile" || idleActForPage(page) !== "") ? 44 : 0)))))))))),
            cH
        )
        property int curW: expanded ? eW : (showOsd ? Math.max(lockOsd ? 190 : 270, cW) : (showToast ? Math.max(500, cW) : (showMedia ? Math.max(380, cW) : cW)))
        property int curH: expanded ? eH : (showOsd ? cH + (theme.horiz ? 10 : 0) : (showToast ? Math.max(64, cH) : (showMedia ? Math.max(64, cH) : cH + ((theme.horiz && !theme.isBar && (camInUse || micActive || locInUse || screenInUse || recording)) ? 12 : 0))))
        property int tuck: theme.isFlat ? 2 : 0
        property int curGap: ((showMedia || showToast) && !theme.isFlat) ? 4 : theme.gap

        property var mainItems: [
            { label: "Settings", page: "system",   icon: "sys" },
            { label: "Notes",    page: "notes",    icon: "win" },
            { label: "Search",   page: "launcher", icon: "search" },
            { label: "Capture",  page: "capture",  icon: "capture" }
        ]
        property var tabPages: ["launcher", "clipboard", "terminal", "notifications"]
        property var appPages: ["theme", "wallpaper", "layout", "anim"]
        property var items: buildItems()
        property int listH: items.length * rowH
        property int launchRows: Math.min(Math.max(items.length, 1), Math.max(1, Math.floor((scrH * 0.65 - 117) / rowH)))
        property int netRows: Math.min(Math.max(items.length, 1), 6)

        // === Window Configuration ===
        WlrLayershell.namespace: "island"
        WlrLayershell.keyboardFocus: (expanded && !shelfDragging) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors {
            top:    place === "Top"    || (theme.isBar && !theme.horiz)
            bottom: place === "Bottom" || (theme.isBar && !theme.horiz)
            left:   place === "Left"   || (theme.isBar && theme.horiz)
            right:  place === "Right"  || (theme.isBar && theme.horiz)
        }
        margins { top: 0; bottom: 0; left: 0; right: 0 }
        implicitWidth: scrW
        implicitHeight: scrH
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {
            item: win.expanded ? outside : hitbox
            Region { item: shelfZone }
        }

        Component.onCompleted: status.running = true

        onShotRequestChanged: if (shotRequest !== "") { shotPanel.openShot(shotRequest); shotRequest = "" }
        onIsMonitorChanged: if (isMonitor) monitorService.active = true
        onIsBtChanged: if (!isBt) btDiscover.running = false
        onExpandedChanged: {
            if (expanded) {
                toastVisible = false
                toastTimer.stop()
                osdVisible = false
                osdTimer.stop()
                fromMenu = false
                selMemory = ({})
                fromSystem = false
                if (!shelfAuto) page = "main"
                selected = 0
                sysIdx = 0
                wifiPassMode = false
                netStatus = ""
                searchQuery = ""
            } else {
                shelfAuto = false
            }
            Qt.callLater(refocus)
        }
        onPageChanged: {
            if (page !== "wifi") wifiPassMode = false
            if (page === "clipboard") { clipItems = []; clipList.running = true }
            if (page === "terminal") { termItems = []; termList.running = true }
            Qt.callLater(refocus)
        }
        onWifiPassModeChanged: Qt.callLater(refocus)

        // === JS Helpers ===
        function posX(w) {
            if (theme.horiz) return (win.width - w) / 2
            return place === "Left" ? curGap - tuck : win.width - w - curGap + tuck
        }
        function posY(h) {
            if (!theme.horiz) return (win.height - h) / 2
            return place === "Top" ? curGap - tuck : win.height - h - curGap + tuck
        }

        function togglePage(pg, refreshStatus) {
            if (expanded && page === pg) { expanded = false; return }
            shelfAuto = false
            expanded = true
            page = pg
            selected = 0
            if (pg === "system") sysIdx = 0
            searchQuery = ""
            if (refreshStatus) status.running = true
        }

        function refocus() {
            if (!expanded) return
            if (wifiPassMode) netPage.focusPasswordInput(false)
            else if (hasSearch) searchHeader.focusInput()
            else if (isShot) shotPanel.forceActiveFocus()
            else keyHandler.forceActiveFocus()
        }

        // File shelf helpers
        function fileFromUrl(u) {
            var t = String(u)
            if (t.indexOf("file://") === 0) t = t.substring(7)
            try { return decodeURIComponent(t) } catch (e) { return t }
        }
        function shelfAdd(urls) {
            var cur = shelf.slice(), added = 0
            for (var i = 0; i < urls.length; i++) {
                var p = fileFromUrl(urls[i]).trim()
                if (p !== "" && cur.indexOf(p) === -1) { cur.push(p); added++ }
            }
            shelf = cur
            shelfMsg = added > 0 ? (added === 1 ? "Added to shelf" : added + " files added to shelf") : "Already on the shelf"
            shelfMsgTimer.restart()
        }
        function shelfAddText(t) {
            var out = []
            var lines = String(t).split(/\r?\n/)
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim()
                if (l.indexOf("file://") === 0 || l.indexOf("/") === 0) out.push(l)
            }
            if (out.length > 0) shelfAdd(out)
            return out.length
        }
        function shelfOpenAfter() { shelfAuto = false; expanded = true; page = "shelf"; selected = 0 }
        function shelfPick() { expanded = false; shelfPicker.running = true }
        function shelfPaste() { shelfPaster.running = true }
        function shelfRemove(i) {
            var cur = shelf.slice()
            cur.splice(i, 1)
            shelf = cur
            if (cur.length === 0 && shelfAuto) { shelfAuto = false; expanded = false }
        }
        function shelfClear() { shelf = []; if (shelfAuto) { shelfAuto = false; expanded = false } }
        function baseName(p) { var i = p.lastIndexOf("/"); return i >= 0 ? p.substring(i + 1) : p }
        function extOf(p) {
            var n = baseName(p), i = n.lastIndexOf(".")
            return (i > 0 && i < n.length - 1) ? n.substring(i + 1).toLowerCase() : ""
        }
        function isImg(p) { return ["png", "jpg", "jpeg", "gif", "webp", "bmp", "svg"].indexOf(extOf(p)) !== -1 }

        // Volume / brightness / idle helpers
        function toVolPct(actual) { return Math.max(0, Math.min(100, Math.round((actual / volMax) * 100))) }
        function fromVolPct(pct) { return Math.max(0, Math.min(100, pct)) / 100 * volMax }
        function sliding() { return Date.now() - lastSlide < 1500 }

        function delaysFor(act) {
            if (act === "lock") return lockDelays
            if (act === "dim") return dimDelays
            if (act === "suspend") return suspendDelays
            return logoutDelays
        }
        function idleIdxFor(act) {
            var v = 0
            if (act === "lock") v = store.adapter.idleLockIdx
            else if (act === "dim") v = store.adapter.idleDimIdx
            else if (act === "suspend") v = store.adapter.idleSuspendIdx
            else if (act === "logout") v = store.adapter.idleLogoutIdx
            return (v >= 0 && v < delaysFor(act).length) ? v : 0
        }
        property var lastIdleIdx: ({ dim: 1, lock: 1, suspend: 1, logout: 1 })
        function idleActForPage(p) {
            if (p === "idleDim") return "dim"
            if (p === "idleLock") return "lock"
            if (p === "idleSuspend") return "suspend"
            if (p === "idleLogout") return "logout"
            return ""
        }
        function setIdleIdx(act, idx) {
            if (act === "lock") store.adapter.idleLockIdx = idx
            else if (act === "dim") store.adapter.idleDimIdx = idx
            else if (act === "suspend") store.adapter.idleSuspendIdx = idx
            else if (act === "logout") store.adapter.idleLogoutIdx = idx
            if (idx > 0) lastIdleIdx[act] = idx
        }
        function toggleIdle(act) {
            var cur = idleIdxFor(act)
            if (cur > 0) {
                lastIdleIdx[act] = cur
                setIdleIdx(act, 0)
            } else {
                setIdleIdx(act, lastIdleIdx[act] > 0 ? lastIdleIdx[act] : 1)
            }
        }
        function cycleIdle(act) {
            setIdleIdx(act, (idleIdxFor(act) + 1) % delaysFor(act).length)
        }
        function execPowerAct(act) {
            if (act === "lock") { lock.lockNow(); return }
            if (act === "suspend") { lock.lockNow(); suspendDelay.restart() }
            else if (act === "logout") Quickshell.execDetached(["sh", "-c", "if command -v hyprctl >/dev/null 2>&1; then hyprctl dispatch exit; else loginctl terminate-user \"$USER\"; fi"])
            else if (act === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
            else if (act === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"])
        }

        // Layout config getters/setters
        function setLen(v) {
            if (theme.ty.name === "Pill") store.adapter.lvPillW = v
            else store.adapter.lvNotchW = v
        }
        function setThk(v) {
            if (theme.ty.name === "Pill") store.adapter.lvPillH = v
            else if (theme.ty.name === "Notch") store.adapter.lvNotchH = v
            else store.adapter.lvBarH = v
        }
        function getVal(k) {
            if (k === "rounding")  return store.adapter.rounding
            if (k === "inner")     return store.adapter.innerRounding
            if (k === "placement") return store.adapter.placement
            if (k === "type")      return store.adapter.type
            if (k === "opacity")   return store.adapter.opacity
            if (k === "anim")      return store.adapter.animSpeed
            if (k === "lockType")  return store.adapter.lockType
            if (k === "length")    return String(lvLen)
            if (k === "thick")     return String(lvThk)
            return ""
        }
        function setVal(k, v) {
            if (k === "rounding")  store.adapter.rounding = v
            if (k === "inner")     store.adapter.innerRounding = v
            if (k === "placement") store.adapter.placement = v
            if (k === "type")      store.adapter.type = v
            if (k === "opacity")   store.adapter.opacity = v
            if (k === "anim")      store.adapter.animSpeed = v
            if (k === "lockType")  store.adapter.lockType = v
            if (k === "length")    setLen(parseInt(v))
            if (k === "thick")     setThk(parseInt(v))
        }
        function optionsFor(k) {
            if (k === "theme")     return theme.names(theme.palettes)
            if (k === "rounding")  return theme.names(theme.roundings)
            if (k === "inner")     return theme.names(theme.roundings)
            if (k === "type")      return theme.names(theme.types)
            if (k === "placement") return theme.placements
            if (k === "opacity")   return theme.opacities
            if (k === "anim")      return theme.names(theme.animSpeeds)
            if (k === "lockType")   return theme.lockTypes
            if (k === "length" || k === "thick") return theme.levelOpts
            if (k === "nightLight") return eyeWarmths.map(w => w.label)
            if (k === "caffeine")   return cafDurations.map(c => c.label)
            if (k === "wallTimer")    return ["Every 5 mins", "Every 10 mins", "Every 15 mins", "Every 30 mins", "Every 60 mins"]
            if (k === "powerProfile") return powerProfiles
            var idleAct = idleActForPage(k)
            if (idleAct !== "")     return delaysFor(idleAct).slice(1).map(d => d.label)
            return []
        }

        // Navigation & list building
        function computeApps() {
            if (page !== "launcher") return []
            var all = DesktopEntries.applications.values
            var q = searchQuery.toLowerCase()
            var out = []
            for (var i = 0; i < all.length; i++) {
                var e = all[i]
                if (e.noDisplay) continue
                var n = e.name.toLowerCase()
                var score = 1
                if (q !== "") {
                    var pos = n.indexOf(q)
                    if (pos === 0) score = 0
                    else if (pos > 0) score = 1
                    else if ((e.genericName || "").toLowerCase().indexOf(q) >= 0) score = 2
                    else continue
                }
                out.push({ label: e.name, entry: e, score: score })
            }
            out.sort(function(a, b) { return (a.score - b.score) || a.label.localeCompare(b.label) })
            return out
        }

        function isLayoutPage(p) {
            return p === "inner" || p === "rounding" || p === "placement" || p === "type"
                || p === "opacity" || p === "length" || p === "thick" || p === "lockType"
        }
        function parentPage(p) {
            if (p === "lockType") return "layout"
            if (isLayoutPage(p)) return "layout"
            if (appPages.indexOf(p) >= 0) return "main"
            return "main"
        }
        function gotoApp(pg) {
            if (page === pg) return
            searchQuery = ""
            selected = 0
            page = pg
            if (pg === "wallpaper") scan.running = true
            if (pg === "avatar") avatarScan.running = true
            if (pg === "theme") {
                for (var i = 0; i < theme.palettes.length; i++) {
                    if (theme.palettes[i].name === store.adapter.palette) { selected = i; break }
                }
            }
            if (pg === "anim") selected = Math.max(0, optionsFor("anim").indexOf(getVal("anim")))
            if (isLayoutPage(pg)) selected = Math.max(0, optionsFor(pg).indexOf(getVal(pg)))
            if (pg === "nightLight") selected = eyeWarmIdx
            if (pg === "caffeine") selected = cafDurIdx
            if (pg === "wallTimer") selected = Math.max(0, [5, 10, 15, 30, 60].indexOf(store.adapter.wallEvery))
            if (pg === "powerProfile") selected = Math.max(0, powerProfiles.indexOf(powerProfile))
            var idleAct = idleActForPage(pg)
            if (idleAct !== "") selected = Math.max(0, idleIdxFor(idleAct) - 1)
        }
        function stepApp(d) {
            var i = appPages.indexOf(page)
            if (i < 0) return
            gotoApp(appPages[(i + d + appPages.length) % appPages.length])
        }
        function tabSwitch(d) {
            if (isSystem) { settingsTab = (settingsTab + d + 6) % 6; sysIdx = 0 }
            else if (isCapture) capTab = capTab === 0 ? 1 : 0
            else if (isShelf) stepTo("notes")
            else if (isLauncher || isNotif) stepTab(d)
        }
        function stepTo(pg) {
            if (page === pg) return
            searchQuery = ""
            selected = 0
            page = pg
            if (pg === "notifications") status.running = true
        }
        function stepTab(d) {
            var i = tabPages.indexOf(page)
            if (i < 0) return
            stepTo(tabPages[(i + d + tabPages.length) % tabPages.length])
        }
        function goBack() {
            if (wifiPassMode) { wifiPassMode = false; netStatus = ""; return }
            if (page === "wifi" || page === "bluetooth" || page === "power" || page === "hotspot"
                || ((page === "monitor" || page === "theme" || page === "wallpaper" || page === "avatar" || page === "anim" || page === "nightLight" || page === "caffeine" || page === "wallTimer" || page === "powerProfile" || idleActForPage(page) !== "" || isLayoutPage(page)) && fromSystem)) {
                fromSystem = false
                page = "system"
                selected = 0
                netStatus = ""
                status.running = true
                return
            }
            if (page !== "main") {
                if (!fromMenu && !isLayoutPage(page)) { expanded = false; return }
                var target = parentPage(page)
                page = target
                selected = selMemory[target] || 0
            } else {
                expanded = false
            }
        }
        function clearNotifs() {
            var all = notifList.slice()
            for (var i = 0; i < all.length; i++) all[i].dismiss()
            selected = 0
        }
        function wheelMove(delta) {
            wheelAcc += delta
            while (wheelAcc >= 120) { move(-1); wheelAcc -= 120 }
            while (wheelAcc <= -120) { move(1); wheelAcc += 120 }
        }
        function move(step) {
            selected = Math.max(0, Math.min(items.length - 1, selected + step))
        }

        function buildItems() {
            if (page === "main") return mainItems
            if (page === "launcher") return filteredApps
            if (page === "clipboard") return clipItems.filter(c => c.label.toLowerCase().indexOf(searchQuery.toLowerCase()) !== -1)
            if (page === "terminal") return termItems.filter(t => t.label.toLowerCase().indexOf(searchQuery.toLowerCase()) !== -1)
            if (page === "system" || page === "media" || page === "capture" || page === "monitor" || page === "shelf" || page === "notes" || page === "shot") return []
            if (page === "notifications") return notifList
            if (page === "wifi") return wifiList
            if (page === "bluetooth") return btList
            if (page === "power") {
                return [
                    { label: "Dim Screen",  act: "dim",      icon: "bri",     badge: dimDelays[idleIdxFor("dim")].label,         badgeOn: idleIdxFor("dim") > 0 },
                    { label: "Lock Screen", act: "lock",     icon: "lock",    badge: lockDelays[idleIdxFor("lock")].label,       badgeOn: idleIdxFor("lock") > 0 },
                    { label: "Suspend",     act: "suspend",  icon: "suspend", badge: suspendDelays[idleIdxFor("suspend")].label, badgeOn: idleIdxFor("suspend") > 0 },
                    { label: "Log Out",     act: "logout",   icon: "logout",  badge: logoutDelays[idleIdxFor("logout")].label,   badgeOn: idleIdxFor("logout") > 0 },
                    { label: "Reboot",      act: "reboot",   icon: "reboot" },
                    { label: "Power Off",   act: "poweroff", icon: "pwr" }
                ]
            }
            if (page === "layout") {
                var lo = []
                lo.push({ label: "Type: " + getVal("type"), page: "type" })
                lo.push({ label: "Placement: " + getVal("placement"), page: "placement" })
                lo.push({ label: "Outer rounding: " + getVal("rounding"), page: "rounding" })
                lo.push({ label: "Inner rounding: " + getVal("inner"), page: "inner" })
                if (theme.isBar) {
                    lo.push({ label: (theme.horiz ? "Height: " : "Width: ") + getVal("thick"), page: "thick" })
                } else {
                    lo.push({ label: "Width: "  + getVal(theme.horiz ? "length" : "thick"),  page: theme.horiz ? "length" : "thick" })
                    lo.push({ label: "Height: " + getVal(theme.horiz ? "thick"  : "length"), page: theme.horiz ? "thick"  : "length" })
                }
                lo.push({ label: "Transparency: " + (Math.round((1 - parseFloat(getVal("opacity"))) * 1000) / 10) + "%", page: "opacity" })
                lo.push({ label: "Lock screen", page: "lockType" })
                return lo
            }
            if (page === "wallpaper") return filteredWalls
            if (page === "avatar") return filteredAvatars
            if (page === "theme") return filteredThemes.map(p => ({ label: p.name }))
            var out = []
            var list = optionsFor(page)
            for (var i = 0; i < list.length; i++) out.push({ label: list[i] })
            return out
        }

        function isActive(it) {
            if (page === "theme") return it.label === store.adapter.palette
            if (page === "nightLight") return it.label === eyeWarmths[eyeWarmIdx].label
            if (page === "caffeine") return it.label === cafDurations[cafDurIdx].label
            if (page === "wallTimer") return parseInt(it.label.replace(/\D+/g, "")) === store.adapter.wallEvery
            if (page === "powerProfile") return it.label === powerProfile
            var idleAct = idleActForPage(page)
            if (idleAct !== "") return it.label === delaysFor(idleAct)[idleIdxFor(idleAct)].label
            if (isLayoutPage(page) || page === "anim" || page === "lockType") return it.label === getVal(page)
            return false
        }

        function activate(i) {
            var it = items[i]
            if (!it) return
            if (page === "clipboard") {
                expanded = false
                Quickshell.execDetached(["sh", "-c", "printf '%s\\t' \"$1\" | cliphist decode | wl-copy", "sh", it.id])
                return
            }
            if (page === "terminal") {
                expanded = false
                Quickshell.execDetached(["wl-copy", it.label])
                return
            }
            if (page === "launcher") {
                var e = it.entry
                expanded = false
                if (e.runInTerminal) Quickshell.execDetached(["foot", "-e"].concat(e.command))
                else e.execute()
                return
            }
            if (page === "notifications") {
                var list = notifList
                var idx = list.length - 1 - i
                if (list[idx]) list[idx].dismiss()
                if (selected >= list.length - 1 && selected > 0) selected -= 1
                return
            }
            if (page === "power") {
                if (it.act === "lock") { lock.lockNow(); return }
                if (it.act === "dim") { cycleIdle("dim"); return }
                expanded = false
                execPowerAct(it.act)
                return
            }
            if (page === "capture") {
                expanded = false
                if (it.act === "stop") { stopRecording(); return }
                pendingCapture = it.act
                capTimer.restart()
                return
            }
            if (page === "wifi") {
                if (netAct.running) return
                if (it.inUse) {
                    netStatus = "Disconnecting..."
                    wifiTryingNoPass = false
                    netAct.command = ["nmcli", "con", "down", "id", it.label]
                    netAct.running = true
                } else {
                    netStatus = "Connecting..."
                    wifiTarget = it.label
                    wifiTryingNoPass = it.secured
                    netAct.command = ["sh", "-c", "nmcli con up id \"$1\" 2>/dev/null || ([ -z \"$2\" ] && nmcli dev wifi connect \"$1\")", "sh", it.label, it.secured ? "1" : ""]
                    netAct.running = true
                }
                return
            }
            if (page === "bluetooth") {
                if (netAct.running) return
                if (it.connected) {
                    netStatus = "Disconnecting..."
                    netAct.command = ["bluetoothctl", "disconnect", it.mac]
                    netAct.running = true
                } else {
                    netStatus = "Connecting..."
                    netAct.command = ["sh", "-c", "bluetoothctl pair \"$1\" >/dev/null 2>&1; bluetoothctl trust \"$1\" >/dev/null 2>&1; bluetoothctl connect \"$1\"", "sh", it.mac]
                    netAct.running = true
                }
                return
            }
            if (page === "main" || page === "layout") {
                var mem = selMemory
                mem[page] = selected
                selMemory = mem
                fromMenu = true
                page = it.page
                selected = 0
                searchQuery = ""
                if (it.page === "wallpaper") scan.running = true
                if (it.page === "theme") {
                    for (var j = 0; j < theme.palettes.length; j++) {
                        if (theme.palettes[j].name === store.adapter.palette) { selected = j; break }
                    }
                }
                if ((isLayoutPage(it.page) && it.page !== "layout") || it.page === "anim" || it.page === "lockType") {
                    selected = Math.max(0, optionsFor(it.page).indexOf(getVal(it.page)))
                }
                if (it.page === "system") { win.settingsTab = 0; win.sysIdx = 0; win.fromSystem = false; status.running = true }
                if (it.page === "notifications") status.running = true
            } else if (page === "theme") {
                store.adapter.palette = it.label
                root.applyTheme()
            } else if (page === "nightLight") {
                eyeWarmIdx = i
                if (eyeCareOn) applyEyeCare()
            } else if (page === "caffeine") {
                cafDurIdx = i
                if (caffeineOn) startCaffeine()
            } else if (page === "wallTimer") {
                var mins = [5, 10, 15, 30, 60][i] || 10
                store.adapter.wallEvery = mins
                store.adapter.lastWallEvery = mins
                wallTimer.restart()
            } else if (page === "powerProfile") {
                powerProfile = powerProfiles[i] || "balanced"
                runToggle(["powerprofilesctl", "set", powerProfile])
            } else if (idleActForPage(page) !== "") {
                setIdleIdx(idleActForPage(page), i + 1)
            } else if (page === "wallpaper") {
                store.adapter.wallpaper = it.path
                if (store.adapter.wallEvery > 0) wallTimer.restart()
            } else if (page === "avatar") {
                store.adapter.avatar = it.path
            } else {
                setVal(page, it.label)
            }
        }

        // Capture / Media / System actions
        function stepStill(d) {
            var opts = hasHypr ? [0, 1, 2] : [0, 2]
            capStillIdx = opts[(opts.indexOf(capStillIdx) + d + opts.length) % opts.length]
        }
        function startShot(kind) {
            snap = true
            expanded = false
            pendingCapture = kind
            capTimer.restart()
        }
        function triggerCapture() {
            expanded = false
            if (capTab === 0) {
                pendingCapture = capStillIdx === 0 ? "full" : (capStillIdx === 1 ? "window" : "area")
                capTimer.restart()
            } else {
                if (recording) { stopRecording(); return }
                pendingCapture = capRecArea ? "recarea" : "recfull"
                capTimer.restart()
            }
        }
        function stopRecording() {
            Quickshell.execDetached(["sh", "-c", "pkill -INT -x wf-recorder; sleep 1.5; pkill -TERM -x wf-recorder 2>/dev/null || true"])
        }
        function startRecording(area) {
            if (recProc.running) return
            var script = 'mkdir -p "$HOME/Videos"; f="$HOME/Videos/rec_$(date +%Y-%m-%d_%H-%M-%S).mp4"; '
                + 'if [ "$2" = area ]; then g=$(slurp) || exit 0; set -- "$1" -g "$g"; else set -- "$1"; fi; '
                + '[ -n "$1" ] || shift; echo REC; wf-recorder "$@" -f "$f" && notify-send -a Capture "Recording saved" "$f"'
            recProc.command = ["sh", "-c", script, "sh", capMicOn ? "-a" : "", area ? "area" : "full"]
            recProc.running = true
        }
        function mediaCmd(args) {
            var p = mediaPlayer
            if (!p) return
            if (args[0] === "play-pause" && p.canTogglePlaying) p.togglePlaying()
            else if (args[0] === "next" && p.canGoNext) p.next()
            else if (args[0] === "previous" && p.canGoPrevious) p.previous()
            else if (args[0] === "position" && p.canSeek) {
                p.position = Number(args[1])
                mediaPos = Number(args[1])
            }
        }
        function startCaffeine() {
            caffeineOn = true
            if (!cafProc.running) cafProc.running = true
            if (cafDurations[cafDurIdx].sec > 0) cafTimer.restart()
        }
        function applyEyeCare() {
            if (eyeProc.running) {
                eyeRestart = eyeCareOn
                eyeProc.running = false
            } else if (eyeCareOn) {
                startEyeCare()
            }
        }
        function startEyeCare() {
            var k = eyeWarmths[eyeWarmIdx].temp
            eyeProc.command = ["sh", "-c", "pkill -x wlsunset; exec wlsunset -t \"$1\" -T \"$2\" -d 1", "sh", String(k), String(k + 1)]
            eyeProc.running = true
        }
        function setVolume(pct) {
            lastSlide = Date.now()
            volPct = Math.max(0, Math.min(100, Math.round(pct)))
            var d = Pipewire.defaultAudioSink
            if (d && d.audio) d.audio.volume = fromVolPct(volPct)
        }
        function setMicVolume(pct) {
            lastSlide = Date.now()
            micPct = Math.max(0, Math.min(100, Math.round(pct)))
            var d = Pipewire.defaultAudioSource
            if (d && d.audio) d.audio.volume = fromVolPct(micPct)
        }
        function stepVolume(d) {
            var sink = Pipewire.defaultAudioSink
            if (!sink || !sink.audio) return
            if (d > 0 && sink.audio.muted) sink.audio.muted = false
            setVolume(toVolPct(sink.audio.volume) + d)
            pushOsd("vol", "Volume", volPct + "%", volPct / 100, false)
        }
        function stepBrightness(d) {
            setBrightness(briPct + d)
            pushOsd("bri", "Brightness", briPct + "%", briPct / 100, false)
        }
        function setBrightness(pct) {
            lastSlide = Date.now()
            briPct = Math.max(1, Math.min(100, Math.round(pct)))
            Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga"])
            if (!briProc.running) {
                briProc.command = ["sh", "-c", "if command -v brightnessctl >/dev/null 2>&1; then brightnessctl -q set \"$1%\"; else for d in /sys/class/backlight/*; do [ -r \"$d/max_brightness\" ] || continue; max=$(cat \"$d/max_brightness\"); val=$(( max * $1 / 100 )); busctl call org.freedesktop.login1 /org/freedesktop/login1/session/auto org.freedesktop.login1.Session SetBrightness ssu backlight \"$(basename \"$d\")\" \"$val\" 2>/dev/null || echo \"$val\" > \"$d/brightness\"; break; done; fi", "sh", String(briPct)]
                briProc.running = true
            }
        }
        function cycleOpt(k, d) {
            var opts = optionsFor(k)
            if (!opts || opts.length === 0) return
            var i = opts.indexOf(getVal(k))
            setVal(k, opts[(Math.max(0, i) + d + opts.length) % opts.length])
        }
        function stepSys(d) {
            var counts = [3, 5, 1, 5, 8, 5]
            var n = counts[settingsTab] || 1
            sysIdx = (sysIdx + d + n) % n
        }
        function sysAdjust(idx, d) {
            if (settingsTab === 1) {
                if (idx === 0) setVolume(volPct + d * 5)
                else if (idx === 1) setMicVolume(micPct + d * 5)
                else if (idx === 2) setBrightness(briPct + d * 5)
                else if (idx === 3) { eyeWarmIdx = (eyeWarmIdx + d + eyeWarmths.length) % eyeWarmths.length; if (eyeCareOn) applyEyeCare() }
                else if (idx === 4) { cafDurIdx = (cafDurIdx + d + cafDurations.length) % cafDurations.length; if (caffeineOn) startCaffeine() }
            } else if (settingsTab === 2) {
                if (idx === 0) {
                    var ni = (powerProfiles.indexOf(powerProfile) + d + powerProfiles.length) % powerProfiles.length
                    powerProfile = powerProfiles[ni]
                    runToggle(["powerprofilesctl", "set", powerProfile])
                }
            } else if (settingsTab === 3) {
                if (idx === 0) root.toggleDarkLight()
                else if (idx === 1) {
                    var names = theme.names(theme.palettes)
                    var pi = names.indexOf(store.adapter.palette)
                    store.adapter.palette = names[(Math.max(0, pi) + d + names.length) % names.length]
                    root.applyTheme()
                } else if (idx === 3) root.cycleWallTimer()
            } else if (settingsTab === 4) {
                var layoutKeys = ["type", "placement", "length", "thick", "rounding", "inner", "opacity", "anim"]
                if (idx >= 0 && idx < layoutKeys.length) cycleOpt(layoutKeys[idx], d)
            } else if (settingsTab === 5) {
                if (idx === 0) cycleOpt("lockType", d)
                else if (idx === 1) cycleIdle("dim")
                else if (idx === 2) cycleIdle("lock")
                else if (idx === 3) cycleIdle("suspend")
                else if (idx === 4) cycleIdle("logout")
            }
        }
        function sysToggle(idx) {
            if (settingsTab === 0) {
                if (idx === 0) {
                    runToggle(["nmcli", "radio", "wifi", wifiOn ? "off" : "on"])
                    wifiOn = !wifiOn
                } else if (idx === 1) {
                    runToggle(["bluetoothctl", "power", btOn ? "off" : "on"])
                    btOn = !btOn
                } else if (idx === 2) {
                    toggleHotspot()
                }
            } else if (settingsTab === 1) {
                if (idx === 0) {
                    runToggle(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                    muted = !muted
                } else if (idx === 1) {
                    runToggle(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"])
                    micMuted = !micMuted
                } else if (idx === 3) {
                    eyeCareOn = !eyeCareOn
                    applyEyeCare()
                } else if (idx === 4) {
                    if (caffeineOn) { cafProc.running = false; caffeineOn = false }
                    else startCaffeine()
                }
            } else if (settingsTab === 2) {
                if (idx === 0) sysAdjust(0, 1)
            } else if (settingsTab === 3) {
                if (idx === 0) root.toggleDarkLight()
                else if (idx === 1) sysAdjust(1, 1)
                else if (idx === 2) { fromSystem = true; gotoApp("wallpaper") }
                else if (idx === 3) {
                    if (store.adapter.wallEvery > 0) {
                        store.adapter.lastWallEvery = store.adapter.wallEvery
                        store.adapter.wallEvery = 0
                    } else {
                        store.adapter.wallEvery = store.adapter.lastWallEvery > 0 ? store.adapter.lastWallEvery : 10
                        wallTimer.restart()
                    }
                }
            } else if (settingsTab === 4) {
                sysAdjust(idx, 1)
            } else if (settingsTab === 5) {
                if (idx === 0) sysAdjust(0, 1)
                else if (idx >= 1 && idx <= 4) toggleIdle(["dim", "lock", "suspend", "logout"][idx - 1])
            }
        }
        function sysConnect(idx) {
            if (settingsTab === 0) {
                if (idx === 0) {
                    page = "wifi"; selected = 0; wifiPassMode = false; netStatus = ""; wifiScan.running = true
                } else if (idx === 1) {
                    page = "bluetooth"; selected = 0; wifiPassMode = false; netStatus = ""; btScan.running = true; btDiscover.running = true
                } else if (idx === 2) {
                    page = "hotspot"; selected = 0
                }
            } else if (settingsTab === 1) {
                if (idx === 3) { fromSystem = true; gotoApp("nightLight") }
                else if (idx === 4) { fromSystem = true; gotoApp("caffeine") }
            } else if (settingsTab === 2 && idx === 0) {
                fromSystem = true; gotoApp("powerProfile")
            } else if (settingsTab === 3) {
                if (idx === 1) { fromSystem = true; gotoApp("theme") }
                else if (idx === 2) { fromSystem = true; gotoApp("wallpaper") }
                else if (idx === 3) { fromSystem = true; gotoApp("wallTimer") }
                else if (idx === 4) { fromSystem = true; gotoApp("avatar") }
            } else if (settingsTab === 4) {
                var layoutPages = ["type", "placement", "length", "thick", "rounding", "inner", "opacity", "anim"]
                if (idx >= 0 && idx < layoutPages.length) { fromSystem = true; gotoApp(layoutPages[idx]) }
            } else if (settingsTab === 5) {
                var lockPages = ["lockType", "idleDim", "idleLock", "idleSuspend", "idleLogout"]
                if (idx >= 0 && idx < lockPages.length) { fromSystem = true; gotoApp(lockPages[idx]) }
            }
        }
        function toggleHotspot() {
            if (hotspotOn) {
                runToggle(["nmcli", "con", "down", "Hotspot"])
                hotspotOn = false
                return
            }
            var pass = store.adapter.hotspotPass
            if (pass.length < 8 || pass === "changeme123") { passGen.running = true; return }
            runToggle(["sh", "-c", "ifc=$(nmcli -t -f DEVICE,TYPE dev | sed -n 's/:wifi$//p' | head -n1); nmcli dev wifi hotspot ifname \"$ifc\" ssid \"$1\" password \"$2\"", "sh", store.adapter.hotspotSsid, pass])
            hotspotOn = true
        }
        function pushOsd(kind, label, text, frac, bad) {
            if (!osdReady || expanded) return
            osdKind = kind; osdLabel = label; osdText = text; osdFrac = frac; osdBad = bad
            osdVisible = true
            osdTimer.restart()
        }
        function volOsd() {
            var d = Pipewire.defaultAudioSink
            if (!d || !d.audio) return
            var v = toVolPct(d.audio.volume)
            var m = d.audio.muted
            pushOsd(m ? "volmute" : "vol", "Volume", m ? "Muted" : v + "%", m ? 0 : v / 100, m)
        }
        function micOsd() {
            var d = Pipewire.defaultAudioSource
            if (!d || !d.audio) return
            var m = d.audio.muted
            pushOsd(m ? "micoff" : "mic", "Microphone", m ? "Muted" : "On", 1, m)
        }
        function checkBattery(pct, state) {
            batPct = pct
            batCharging = state === "Charging" || state === "Full"
            if (state !== "Discharging") { batWarned = 101; return }
            var level = [5, 10, 15, 25].find(l => pct <= l)
            if (level === undefined) { batWarned = 101; return }
            if (level >= batWarned) return
            batWarned = level
            Quickshell.execDetached([
                "notify-send", "-a", "Battery", "-u", level <= 10 ? "critical" : "normal",
                "Battery low: " + pct + "%", level <= 5 ? "Plug in now." : "Connect your charger."
            ])
        }
        function updateLocks(line) {
            var now = line.split(" ")
            var old = lockState
            lockState = now
            if (!old) return
            if (now[0] !== old[0]) { pushOsd("caps", "Caps Lock", now[0] === "1" ? "On" : "Off", 0, false); Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/dialog-error.oga"]) }
            if (now[1] !== old[1]) { pushOsd("num", "Num Lock", now[1] === "1" ? "On" : "Off", 0, false); Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/dialog-error.oga"]) }
        }
        function runToggle(cmd) {
            actionAt = Date.now()
            toggleQueue.push(cmd)
            pumpToggle()
        }
        function pumpToggle() {
            if (toggler.running || toggleQueue.length === 0) return
            toggler.command = toggleQueue.shift()
            toggler.running = true
        }

        // === Idle Monitors & Hardware Watchers ===
        Timer { id: shelfMsgTimer; interval: 2200; onTriggered: win.shelfMsg = "" }
        Timer { id: suspendDelay; interval: 1000; onTriggered: Quickshell.execDetached(["systemctl", "suspend"]) }
        Timer { id: osdTimer; interval: 1600; repeat: false; onTriggered: win.osdVisible = false }
        Timer { running: true; interval: 2500; repeat: false; onTriggered: win.osdReady = true }

        IdleMonitor {
            enabled: !win.caffeineOn && !lock.locked && timeout > 0
            timeout: win.dimDelays[win.idleIdxFor("dim")].sec
            respectInhibitors: true
            onIsIdleChanged: win.dimmed = isIdle
            onEnabledChanged: if (!enabled) win.dimmed = false
        }
        IdleMonitor {
            enabled: !win.caffeineOn && !lock.locked && timeout > 0
            timeout: win.lockDelays[win.idleIdxFor("lock")].sec
            respectInhibitors: true
            onIsIdleChanged: if (isIdle) win.execPowerAct("lock")
        }
        IdleMonitor {
            enabled: !win.caffeineOn && timeout > 0
            timeout: win.suspendDelays[win.idleIdxFor("suspend")].sec
            respectInhibitors: true
            onIsIdleChanged: if (isIdle) win.execPowerAct("suspend")
        }
        IdleMonitor {
            enabled: !win.caffeineOn && timeout > 0
            timeout: win.logoutDelays[win.idleIdxFor("logout")].sec
            respectInhibitors: true
            onIsIdleChanged: if (isIdle) win.execPowerAct("logout")
        }

        PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
        Connections {
            target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
            function onVolumeChanged() {
                if (!win.sliding()) win.volPct = win.toVolPct(Pipewire.defaultAudioSink.audio.volume)
                win.volOsd()
            }
            function onMutedChanged() {
                win.muted = Pipewire.defaultAudioSink.audio.muted
                win.volOsd()
            }
        }
        Connections {
            target: Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.audio : null
            function onVolumeChanged() {
                if (!win.sliding()) win.micPct = win.toVolPct(Pipewire.defaultAudioSource.audio.volume)
            }
            function onMutedChanged() {
                win.micMuted = Pipewire.defaultAudioSource.audio.muted
                win.micOsd()
            }
        }

        // === Background Processes ===
        Process {
            running: true
            command: ["sh", "-c", "hyprctl activewindow >/dev/null 2>&1"]
            onExited: function(code) { win.hasHypr = code === 0 }
        }

        Process {
            id: shelfPicker
            command: ["bash", "-c", "if command -v zenity >/dev/null; then zenity --file-selection --multiple --title='Add to shelf' 2>/dev/null | tr '|' '\\n'; elif command -v kdialog >/dev/null; then kdialog --getopenfilename \"$HOME\" --multiple --separate-output 2>/dev/null; elif command -v yad >/dev/null; then yad --file --multiple --separator='\\n' 2>/dev/null; else notify-send 'File shelf' 'Install zenity or kdialog to use Add' 2>/dev/null; fi"]
            stdout: StdioCollector { onStreamFinished: { win.shelfAddText(text); win.shelfOpenAfter() } }
        }
        Process {
            id: shelfPaster
            command: ["bash", "-c", "wl-paste -t text/uri-list 2>/dev/null || wl-paste -t x-special/gnome-copied-files 2>/dev/null || wl-paste -t text/plain 2>/dev/null"]
            stdout: StdioCollector { onStreamFinished: win.shelfAddText(text) }
        }

        Process {
            id: passGen
            command: ["sh", "-c", "LC_ALL=C tr -dc 'a-z0-9' </dev/urandom | head -c 12"]
            stdout: StdioCollector {
                onStreamFinished: {
                    var pass = text.trim()
                    if (pass.length < 8) return
                    store.adapter.hotspotPass = pass
                    Quickshell.execDetached(["notify-send", "-a", "Hotspot", "New hotspot password", pass])
                    win.toggleHotspot()
                }
            }
        }

        Process {
            running: true
            command: ["sh", "-c", "ls -d /sys/class/backlight/* 2>/dev/null | head -n1"]
            stdout: StdioCollector { onStreamFinished: win.briPath = text.trim() }
        }
        FileView {
            id: briMaxFile
            path: win.briPath !== "" ? win.briPath + "/max_brightness" : ""
            onLoaded: win.briMaxV = parseInt(briMaxFile.text()) || 0
        }
        FileView {
            id: briCur
            blockLoading: true
            path: win.briPath !== "" ? win.briPath + "/brightness" : ""
            onLoaded: {
                var cur = parseInt(briCur.text())
                if (isNaN(cur)) return
                if (win.briLast >= 0 && cur !== win.briLast && win.briMaxV > 0 && !win.sliding()) {
                    var p = Math.round(cur * 100 / win.briMaxV)
                    win.pushOsd("bri", "Brightness", p + "%", Math.max(0, Math.min(1, p / 100)), false)
                }
                win.briLast = cur
                if (!win.sliding() && win.briMaxV > 0) win.briPct = Math.max(1, Math.round(cur * 100 / win.briMaxV))
            }
        }
        Process {
            running: win.briPath !== ""
            command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
            stdout: SplitParser { onRead: briCur.reload() }
        }

        Process {
            running: true
            command: ["wl-paste", "--watch", "cliphist", "store"]
        }
        Process {
            id: clipList
            command: ["/usr/bin/cliphist", "list"]
            stdout: StdioCollector {
                onStreamFinished: {
                    win.clipItems = text.split("\n").filter(l => l.indexOf("\t") > 0).slice(0, 200).map(l => {
                        var tab = l.indexOf("\t")
                        return { id: l.slice(0, tab), label: l.slice(tab + 1) }
                    })
                }
            }
        }
        Process {
            id: termList
            command: ["python3", "-c", "import os, re\np = os.path.expanduser('~/.zsh_history')\nif not os.path.exists(p): raise SystemExit(0)\nseen, out = set(), []\nwith open(p, 'r', errors='replace') as f:\n    lines = f.read().splitlines()\nfor ln in reversed(lines):\n    cmd = re.sub(r'^:\\s*\\d+:\\d+;', '', ln).strip()\n    if cmd and cmd not in seen:\n        seen.add(cmd)\n        out.append(cmd)\n        if len(out) >= 300: break\nprint('\\n'.join(out))"]
            stdout: StdioCollector {
                onStreamFinished: {
                    win.termItems = text.split("\n").filter(l => l.trim() !== "").map(l => ({ label: l }))
                }
            }
        }

        Process {
            id: batProc
            command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do [ -r \"$b/capacity\" ] && echo \"$(cat \"$b/capacity\") $(cat \"$b/status\")\" && break; done"]
            stdout: StdioCollector {
                onStreamFinished: {
                    var m = text.trim().match(/^(\d+) (.+)$/)
                    if (m) win.checkBattery(parseInt(m[1]), m[2])
                }
            }
        }
        Timer {
            interval: 30000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: batProc.running = true
        }

        Process {
            running: true
            command: ["sh", "-c", "on() { for f in /sys/class/leds/*::$1/brightness; do v=0; [ -r \"$f\" ] && read -r v < \"$f\"; [ \"$v\" != 0 ] && { r=1; return; }; done; r=0; }; last=; while :; do on capslock; c=$r; on numlock; n=$r; [ \"$c $n\" != \"$last\" ] && { last=\"$c $n\"; echo \"$last\"; }; sleep 0.2; done"]
            stdout: SplitParser { onRead: function(line) { win.updateLocks(line) } }
        }

        Process {
            id: privacyCheck
            command: ["sh", "-c", "c=0; fuser /dev/video* >/dev/null 2>&1 && c=1; m=0; pactl list short source-outputs 2>/dev/null | grep -q . && m=1; l=0; busctl get-property org.freedesktop.GeoClue2 /org/freedesktop/GeoClue2/Manager org.freedesktop.GeoClue2.Manager InUse 2>/dev/null | grep -q true && l=1; s=0; { pgrep -x wf-recorder >/dev/null 2>&1 || pgrep -x wl-screenrec >/dev/null 2>&1 || pgrep -x gpu-screen-recorder >/dev/null 2>&1 || pw-dump 2>/dev/null | python3 -c 'import sys,json; d=json.load(sys.stdin); print(any(o.get(\"type\")==\"PipeWire:Interface:Node\" and o.get(\"info\",{}).get(\"state\")==\"running\" and o.get(\"info\",{}).get(\"props\",{}).get(\"media.class\")==\"Stream/Input/Video\" and (\"screencast\" in o.get(\"info\",{}).get(\"props\",{}).get(\"node.name\",\"\").lower() or \"xdg-desktop-portal\" in o.get(\"info\",{}).get(\"props\",{}).get(\"node.name\",\"\").lower() or o.get(\"info\",{}).get(\"props\",{}).get(\"media.role\")==\"Screen\") for o in d))' 2>/dev/null | grep -q True; } && s=1; echo \"$c $m $l $s\""]
            stdout: StdioCollector {
                onStreamFinished: {
                    var p = text.trim().split(/\s+/)
                    if (p.length >= 4) {
                        win.camInUse = p[0] === "1"
                        win.micInUse = p[1] === "1"
                        win.locInUse = p[2] === "1"
                        win.screenInUse = p[3] === "1"
                    }
                }
            }
        }
        Timer {
            interval: 2000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: if (!privacyCheck.running) privacyCheck.running = true
        }

        Process {
            id: status
            onRunningChanged: if (running) win.statusAt = Date.now()
            command: ["sh", "-c", "LC_ALL=C nmcli radio wifi; bluetoothctl show | grep -q 'Powered: yes' && echo on || echo off; wpctl get-volume @DEFAULT_AUDIO_SINK@; for d in /sys/class/backlight/*; do [ -r \"$d/brightness\" ] && [ -r \"$d/max_brightness\" ] && echo \"BL:$(cat \"$d/brightness\"):$(cat \"$d/max_brightness\")\" && break; done; for b in /sys/class/power_supply/BAT*; do [ -r \"$b/capacity\" ] && echo \"BAT:$(cat \"$b/capacity\"):$(cat \"$b/status\")\" && break; done; powerprofilesctl get 2>/dev/null || echo balanced; echo \"WIFI_SSID:$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | sed -n 's/^yes://p' | head -n1)\"; echo \"BT_DEV:$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-)\"; nmcli -t -f NAME con show --active 2>/dev/null | grep -qx Hotspot && echo HOTSPOT:1 || echo HOTSPOT:0"]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (toggler.running || win.statusAt < win.actionAt) return
                    var l = text.split("\n")
                    win.wifiOn = l[0] === "enabled"
                    win.btOn = l[1] === "on"
                    win.muted = text.indexOf("MUTED") >= 0
                    var vm = text.match(/Volume:\s*([0-9.]+)/)
                    if (vm && !win.sliding()) win.volPct = win.toVolPct(parseFloat(vm[1]))
                    var bm = text.match(/BL:(\d+):(\d+)/)
                    if (bm && !win.sliding()) win.briPct = Math.max(1, Math.min(100, Math.round(parseInt(bm[1]) * 100 / Math.max(1, parseInt(bm[2])))))
                    var batm = text.match(/BAT:(\d+):([^\n]+)/)
                    if (batm) {
                        win.batPct = Math.max(0, Math.min(100, parseInt(batm[1])))
                        var st = batm[2].trim()
                        win.batCharging = (st === "Charging" || st === "Full")
                    }
                    var pm = text.match(/(power-saver|balanced|performance)/)
                    if (pm) win.powerProfile = pm[1]
                    var wm = text.match(/WIFI_SSID:([^\n]*)/)
                    win.wifiSsid = (win.wifiOn && wm) ? wm[1].trim() : ""
                    var btm = text.match(/BT_DEV:([^\n]*)/)
                    win.btDevice = (win.btOn && btm) ? btm[1].trim() : ""
                    var hsm = text.match(/HOTSPOT:(\d)/)
                    win.hotspotOn = hsm ? hsm[1] === "1" : false
                }
            }
        }
        Timer {
            interval: (win.isSystem || win.isNotif) ? 2000 : 3000
            running: win.isSystem || win.isNotif || (theme.isBar && theme.horiz && !win.expanded)
            repeat: true
            onTriggered: if (!status.running && !briProc.running) status.running = true
        }

        Process {
            id: toggler
            onExited: Qt.callLater(function() {
                win.actionAt = Date.now()
                win.pumpToggle()
                if (!toggler.running) status.running = true
            })
        }
        Process {
            id: briProc
            onExited: if (command[4] !== String(win.briPct)) win.setBrightness(win.briPct)
        }

        Timer {
            interval: 500
            running: win.isMedia || win.showMedia
            repeat: true
            triggeredOnStart: true
            onTriggered: {
                if (win.mediaPlayer) {
                    win.mediaPlayer.positionChanged()
                    win.mediaPos = win.mediaPlayer.position
                }
            }
        }

        Process {
            id: recProc
            stdout: SplitParser {
                onRead: function(line) {
                    if (line === "REC") { win.recSec = 0; win.recording = true }
                }
            }
            onExited: { win.recording = false; win.recSec = 0 }
        }
        Timer {
            interval: 1000
            running: win.recording
            repeat: true
            onTriggered: win.recSec += 1
        }

        Process {
            id: shotProc
            stdout: StdioCollector {
                onStreamFinished: {
                    win.snap = false
                    var p = text.trim()
                    if (p !== "") {
                        Quickshell.execDetached(["sh", "-c", "wl-copy < \"$1\"", "sh", p])
                        shotPanel.openShot(p)
                    }
                }
            }
            stderr: StdioCollector {
                onStreamFinished: {
                    var e = text.trim()
                    if (e !== "") Quickshell.execDetached(["notify-send", "-a", "Capture", "Screenshot error", e])
                }
            }
        }
        Timer {
            id: capTimer
            interval: 200
            repeat: false
            onTriggered: {
                var act = win.pendingCapture
                win.pendingCapture = ""
                if (act === "full") {
                    shotProc.running = false
                    shotProc.command = ["sh", "-c", "f=\"/tmp/island_shot_$(date +%s%N).png\"; grim \"$f\" && echo \"$f\""]
                    shotProc.running = true
                } else if (act === "window") {
                    if (!win.hasHypr) {
                        win.snap = false
                        Quickshell.execDetached(["notify-send", "-a", "Capture", "Window capture needs Hyprland (hyprctl)"])
                        return
                    }
                    shotProc.running = false
                    shotProc.command = ["sh", "-c", "f=\"/tmp/island_shot_$(date +%s%N).png\"; g=$(hyprctl activewindow -j | python3 -c \"import sys,json; d=json.load(sys.stdin); print(f\\\"{d['at'][0]},{d['at'][1]} {d['size'][0]}x{d['size'][1]}\\\")\") && grim -g \"$g\" \"$f\" && echo \"$f\""]
                    shotProc.running = true
                } else if (act === "area") {
                    win.snap = false
                    Quickshell.execDetached(["sh", "-c", "$HOME/.config/quickshell/scripts/screenshot.sh"])
                } else if (act === "recfull" || act === "recarea") {
                    win.snap = false
                    win.startRecording(act === "recarea")
                }
            }
        }

        Process {
            id: cafProc
            command: ["systemd-inhibit", "--what=idle", "--who=quickshell", "--why=Caffeine mode", "sleep", "infinity"]
        }
        Timer {
            id: cafTimer
            property int durSec: win.cafDurations[win.cafDurIdx].sec
            interval: Math.max(1000, durSec * 1000)
            running: win.caffeineOn && durSec > 0
            repeat: false
            onTriggered: { cafProc.running = false; win.caffeineOn = false }
        }

        Process {
            id: eyeProc
            onExited: if (win.eyeRestart) { win.eyeRestart = false; Qt.callLater(win.startEyeCare) }
        }

        Process {
            id: wifiScan
            command: ["sh", "-c", "LC_ALL=C nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan auto"]
            stdout: StdioCollector {
                onStreamFinished: {
                    var lines = text.trim().split("\n")
                    var seen = {}
                    var out = []
                    for (var i = 0; i < lines.length; i++) {
                        var ln = lines[i]
                        if (!ln) continue
                        var c1 = ln.indexOf(":")
                        var c2 = ln.indexOf(":", c1 + 1)
                        var c3 = ln.indexOf(":", c2 + 1)
                        if (c1 < 0 || c2 < 0 || c3 < 0) continue
                        var inUse = ln.slice(0, c1) === "*"
                        var sig = parseInt(ln.slice(c1 + 1, c2)) || 0
                        var sec = ln.slice(c2 + 1, c3)
                        var ssid = ln.slice(c3 + 1).replace(/\\(.)/g, "$1")
                        if (!ssid) continue
                        if (seen[ssid]) {
                            if (inUse) seen[ssid].inUse = true
                            if (sig > seen[ssid].signal) seen[ssid].signal = sig
                            continue
                        }
                        var obj = { label: ssid, inUse: inUse, signal: sig, secured: sec !== "" && sec !== "--" }
                        seen[ssid] = obj
                        out.push(obj)
                    }
                    out.sort(function(a, b) { return (b.inUse - a.inUse) || (b.signal - a.signal) })
                    win.wifiList = out
                }
            }
        }

        Process {
            id: btDiscover
            command: ["bluetoothctl", "--timeout", "8", "scan", "on"]
            onExited: if (win.isBt && !btScan.running) btScan.running = true
        }
        Timer {
            interval: 1200
            running: win.isBt && btDiscover.running
            repeat: true
            onTriggered: if (!btScan.running) btScan.running = true
        }
        Process {
            id: btScan
            command: ["sh", "-c", "conn=$(bluetoothctl devices Connected | awk '{print $2}'); bluetoothctl devices | while read -r _ mac name; do [ -z \"$mac\" ] && continue; c=0; echo \"$conn\" | grep -qx \"$mac\" && c=1; echo \"$c|$mac|$name\"; done"]
            stdout: StdioCollector {
                onStreamFinished: {
                    var lines = text.trim().split("\n")
                    var out = []
                    for (var i = 0; i < lines.length; i++) {
                        var ln = lines[i]
                        if (!ln) continue
                        var p1 = ln.indexOf("|")
                        var p2 = ln.indexOf("|", p1 + 1)
                        if (p1 < 0 || p2 < 0) continue
                        var conn = ln.slice(0, p1) === "1"
                        var mac = ln.slice(p1 + 1, p2)
                        var name = ln.slice(p2 + 1) || mac
                        out.push({ label: name, mac: mac, connected: conn })
                    }
                    out.sort(function(a, b) { return (b.connected - a.connected) || a.label.localeCompare(b.label) })
                    win.btList = out
                }
            }
        }

        Process {
            id: netAct
            onExited: function(code) {
                if (win.page === "wifi") {
                    if (code !== 0 && win.wifiTryingNoPass) {
                        win.wifiTryingNoPass = false
                        win.netStatus = ""
                        win.wifiPassMode = true
                        netPage.focusPasswordInput(true)
                        return
                    }
                    win.wifiTryingNoPass = false
                    win.netStatus = code === 0 ? "" : "Failed to connect"
                    wifiScan.running = true
                } else if (win.page === "bluetooth") {
                    win.netStatus = code === 0 ? "" : "Failed to connect"
                    btScan.running = true
                }
            }
        }

        Process {
            id: scan
            command: ["sh", "-c", "mkdir -p \"$1\"; find -L \"$1\" -maxdepth 1 -type f | sort", "sh", win.wallDir]
            stdout: StdioCollector {
                onStreamFinished: {
                    var lines = text.trim().split("\n")
                    var out = []
                    var cur = 0
                    for (var i = 0; i < lines.length; i++) {
                        var p = lines[i]
                        if (!/\.(jpe?g|png|webp)$/i.test(p)) continue
                        if (p === store.adapter.wallpaper) cur = out.length
                        out.push({ label: p.split("/").pop().replace(/\.[^.]+$/, ""), path: p })
                    }
                    win.wallItems = out
                    if (win.page === "wallpaper") win.selected = cur
                }
            }
        }

        Process {
            id: avatarScan
            command: ["sh", "-c", "mkdir -p \"$1\"; find -L \"$1\" -maxdepth 1 -type f | sort", "sh", win.avatarDir]
            stdout: StdioCollector {
                onStreamFinished: {
                    var lines = text.trim().split("\n")
                    var out = []
                    var cur = 0
                    var activeAvatar = store.adapter.avatar !== "" ? store.adapter.avatar : lock.avatarPath
                    for (var i = 0; i < lines.length; i++) {
                        var p = lines[i]
                        if (!/\.(jpe?g|png|webp|bmp)$/i.test(p)) continue
                        if (p === activeAvatar) cur = out.length
                        out.push({ label: p.split("/").pop().replace(/\.[^.]+$/, ""), path: p })
                    }
                    win.avatarItems = out
                    if (win.page === "avatar") win.selected = cur
                }
            }
        }

        // === Input Regions & Keyboard ===
        Item {
            id: hitbox
            width: win.curW
            height: win.curH
            x: win.posX(width)
            y: win.posY(height)
        }

        Item {
            id: shelfZone
            property int pad: 8
            width: win.curW + pad * 2
            height: win.curH + pad * 2
            x: win.posX(win.curW) - pad
            y: win.posY(win.curH) - pad

            DropArea {
                id: shelfDrop
                anchors.fill: parent
                keys: ["text/uri-list"]
                onEntered: if (!win.expanded) { win.shelfAuto = true; win.page = "shelf"; win.expanded = true }
                onExited: if (win.shelfAuto && win.page === "shelf" && win.shelf.length === 0) { win.shelfAuto = false; win.expanded = false }
                onDropped: function(drop) {
                    if (drop.hasUrls) { win.shelfAdd(drop.urls); drop.acceptProposedAction() }
                    else if (win.shelfAuto && win.shelf.length === 0) { win.shelfAuto = false; win.expanded = false }
                }
            }
        }

        Item {
            id: outside
            anchors.fill: parent
            MouseArea {
                anchors.fill: parent
                enabled: win.expanded
                onClicked: win.expanded = false
            }
        }

        Item {
            id: keyHandler
            anchors.fill: parent
            focus: win.expanded && !win.hasSearch && !win.wifiPassMode && !win.isNotes && !win.isShot && !win.isHotspotPage

            Keys.onUpPressed: {
                if (win.isPreview) win.move(win.selected >= win.pvCols ? -win.pvCols : 0)
                else if (win.isSystem) win.stepSys(-1)
                else if (win.isCapture) {
                    if (win.capTab === 0) win.stepStill(-1)
                    else win.capRecIdx = win.capRecIdx === 0 ? 1 : 0
                } else if (win.page !== "main" && win.items.length > 0) win.selected = (win.selected + win.items.length - 1) % win.items.length
            }
            Keys.onDownPressed: {
                if (win.isPreview) win.move(win.selected + win.pvCols < win.items.length ? win.pvCols : 0)
                else if (win.isSystem) win.stepSys(1)
                else if (win.isCapture) {
                    if (win.capTab === 0) win.stepStill(1)
                    else win.capRecIdx = win.capRecIdx === 0 ? 1 : 0
                } else if (win.page !== "main" && win.items.length > 0) win.selected = (win.selected + 1) % win.items.length
            }
            Keys.onReturnPressed: {
                if (win.isSystem) win.sysConnect(win.sysIdx)
                else if (win.isCapture) win.triggerCapture()
                else if (win.isMedia) win.mediaCmd(["play-pause"])
                else win.activate(win.selected)
            }
            Keys.onEnterPressed: {
                if (win.isSystem) win.sysConnect(win.sysIdx)
                else if (win.isCapture) win.triggerCapture()
                else if (win.isMedia) win.mediaCmd(["play-pause"])
                else win.activate(win.selected)
            }
            Keys.onSpacePressed: function(event) {
                if (win.isNotif && (event.modifiers & Qt.ShiftModifier)) win.clearNotifs()
                else if (win.isSystem && win.settingsTab !== 2 && win.settingsTab !== 4 && (win.settingsTab !== 3 || win.sysIdx === 0 || win.sysIdx === 3) && (win.settingsTab !== 5 || win.sysIdx !== 0)) win.sysToggle(win.sysIdx)
                else if (win.isCapture && win.capTab === 1) {
                    if (win.capRecIdx === 0) win.capRecArea = !win.capRecArea
                    else win.capMicOn = !win.capMicOn
                }
                else if (win.isMedia) win.mediaCmd(["play-pause"])
                else if (win.isNotif) win.activate(win.selected)
                else if (win.page === "power") {
                    var pit = win.items[win.selected]
                    if (pit && pit.badge !== undefined) win.cycleIdle(pit.act)
                }
            }
            Keys.onLeftPressed: {
                if (win.isMedia) win.mediaCmd(["previous"])
                else if (win.isSystem && win.settingsTab !== 2 && win.settingsTab !== 3 && win.settingsTab !== 4 && win.settingsTab !== 5) win.sysAdjust(win.sysIdx, -1)
                else if (win.isCarousel || win.isPreview) win.move(-1)
                else if (win.page === "main" && win.items.length > 0) win.selected = (win.selected + win.items.length - 1) % win.items.length
            }
            Keys.onRightPressed: {
                if (win.isMedia) win.mediaCmd(["next"])
                else if (win.isSystem && win.settingsTab !== 2 && win.settingsTab !== 3 && win.settingsTab !== 4 && win.settingsTab !== 5) win.sysAdjust(win.sysIdx, 1)
                else if (win.isCarousel || win.isPreview) win.move(1)
                else if (win.page === "main" && win.items.length > 0) win.selected = (win.selected + 1) % win.items.length
            }
            Keys.onTabPressed: win.tabSwitch(1)
            Keys.onBacktabPressed: win.tabSwitch(-1)
            Keys.onEscapePressed: win.goBack()
        }

        // === Visuals ===
        // Soft layered shadow (floating Pill only)
        Repeater {
            model: [1, 3, 5]
            delegate: Rectangle {
                required property int modelData
                visible: !theme.isFlat && theme.op > 0.85
                x: pill.x - modelData
                y: pill.y - modelData + 2
                width: pill.width + modelData * 2
                height: pill.height + modelData * 2
                radius: pill.rad + modelData
                color: Qt.rgba(0, 0, 0, 0.07)
            }
        }

        // Main Island Container
        Rectangle {
            id: pill
            property real rad: theme.rd.r

            width: win.curW
            height: win.curH
            x: win.posX(width)
            y: win.posY(height)
            clip: true
            antialiasing: true
            border.width: theme.isBar ? 0 : 1
            border.color: theme.fgA(0.12)
            topLeftRadius:     (theme.isFlat && (win.place === "Top"    || win.place === "Left"))  ? 0 : rad
            topRightRadius:    (theme.isFlat && (win.place === "Top"    || win.place === "Right")) ? 0 : rad
            bottomLeftRadius:  (theme.isFlat && (win.place === "Bottom" || win.place === "Left"))  ? 0 : rad
            bottomRightRadius: (theme.isFlat && (win.place === "Bottom" || win.place === "Right")) ? 0 : rad

            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(Qt.tint(theme.pal.bg, theme.fgA(0.07)), theme.op) }
                GradientStop { position: 1.0; color: Qt.alpha(theme.pal.bg, theme.op) }
            }

            Behavior on width  { enabled: !win.snap; NumberAnimation { duration: theme.dur(win.expanded ? 420 : 320); easing.type: Easing.BezierSpline; easing.bezierCurve: theme.curveStandard } }
            Behavior on height { enabled: !win.snap; NumberAnimation { duration: theme.dur(win.expanded ? 420 : 320); easing.type: Easing.BezierSpline; easing.bezierCurve: theme.curveStandard } }
            Behavior on y      { enabled: !win.snap && theme.horiz; NumberAnimation { duration: theme.dur(win.expanded ? 420 : 320); easing.type: Easing.BezierSpline; easing.bezierCurve: theme.curveStandard } }

            // Hairline on inner edge of full-width bar
            Rectangle {
                visible: theme.isBar
                color: theme.fgA(0.10)
                width: theme.horiz ? parent.width : 1
                height: theme.horiz ? 1 : parent.height
                x: theme.horiz ? 0 : (win.place === "Left" ? parent.width - 1 : 0)
                y: theme.horiz ? (win.place === "Top" ? parent.height - 1 : 0) : 0
            }

            // Collapsed island click / right-click handler
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: function(m) {
                    if (m.button === Qt.RightButton && win.isMedia) { win.mediaCmd(["play-pause"]); return }
                    if (m.button === Qt.RightButton) {
                        if (!wallPick.running) wallPick.running = true
                        if (store.adapter.wallEvery > 0) wallTimer.restart()
                        return
                    }
                    if (!win.expanded && !win.showToast && !win.showOsd) {
                        var toMedia = win.showMedia
                        win.expanded = true
                        win.page = toMedia ? "media" : "notifications"
                        win.selected = 0
                        win.searchQuery = ""
                        status.running = true
                    }
                }
            }

            // === Collapsed Views ===
            CollapsedIsland {
                theme: theme
                clock: clock
                collapsedHeight: win.cH
                expanded: win.expanded
                showToast: win.showToast
                showOsd: win.showOsd
                showMedia: win.showMedia
                camInUse: win.camInUse
                micInUse: win.micActive
                locInUse: win.locInUse
                screenInUse: win.screenInUse
                recording: win.recording
                recSec: win.recSec
                mediaPlaying: win.mediaPlaying
                mediaTitle: win.mediaTitle
                batPct: win.batPct
                batCharging: win.batCharging
                onOpenPage: function(pg) {
                    win.expanded = true
                    win.page = pg
                    win.selected = 0
                    if (pg === "system") win.sysIdx = 0
                    win.searchQuery = ""
                    if (pg === "notifications" || pg === "system") status.running = true
                }
                onStopRecording: win.stopRecording()
                onToggleMedia: win.mediaCmd(["play-pause"])
            }

            OsdBanner {
                theme: theme
                collapsedHeight: win.cH
                shown: win.showOsd
                isLockOsd: win.lockOsd
                kind: win.osdKind
                label: win.osdLabel
                text: win.osdText
                frac: win.osdFrac
                bad: win.osdBad
            }

            MediaIsland {
                theme: theme
                shown: win.showMedia
                snap: win.snap
                targetWidth: win.curW
                targetHeight: win.curH
                playing: win.mediaPlaying
                title: win.mediaTitle
                artist: win.mediaArtist
                artUrl: win.mediaArt
                lengthSec: win.mediaLen
                positionSec: win.mediaPos
                onMediaCommand: function(args) { win.mediaCmd(args) }
            }

            ToastBanner {
                theme: theme
                shown: win.showToast
                collapsedWidth: win.cW
                collapsedHeight: win.cH
                appName: win.toastApp
                summary: win.toastSummary
                body: win.toastBody
                critical: win.toastCritical
                onDismissed: win.toastVisible = false
            }

            // === Expanded Pages ===
            MainMenuBar {
                id: groupBar
                theme: theme
                shown: win.expanded && win.page === "main"
                mainItems: win.mainItems
                selected: win.page === "main" ? win.selected : (win.selMemory["main"] !== undefined ? win.selMemory["main"] : 0)
                onHovered: function(i) { win.selected = i }
                onActivated: function(i) { win.selected = i; win.activate(i) }
                onWheeled: function(d) { win.move(d) }
            }

            HotspotEditorPage {
                id: hsEdit
                theme: theme
                shown: win.isHotspotPage
                hotspotSsid: store.adapter.hotspotSsid
                hotspotPass: store.adapter.hotspotPass
                onSaveRequested: function(ssid, pass) {
                    store.adapter.hotspotSsid = ssid
                    store.adapter.hotspotPass = pass
                    win.goBack()
                }
                onCancelRequested: win.goBack()
            }

            GenericListPage {
                theme: theme
                snap: win.snap
                shown: win.expanded && !win.isPreview && !win.isCarousel && !win.isLauncher
                    && win.page !== "main" && !win.isSystem && !win.isMedia && !win.isNotif
                    && !win.isCapture && !win.isNetList && !win.isMonitor && !win.isShelf
                    && !win.isNotes && !win.isShot
                isApp: win.isApp
                expandedWidth: win.eW
                listHeight: win.listH
                rowHeight: win.rowH
                page: win.page
                items: win.items
                selected: win.selected
                isActiveFn: win.isActive
                onHovered: function(i) { win.selected = i }
                onActivated: function(i) { win.activate(i) }
                onCycleIdleRequested: function(act) { win.cycleIdle(act) }
            }

            LayoutPreviewPage {
                theme: theme
                snap: win.snap
                shown: win.isPreview
                page: win.page
                items: win.items
                selected: win.selected
                pvW: win.pvW
                pvH: win.pvH
                pvCols: win.pvCols
                scrW: win.scrW
                scrH: win.scrH
                wallpaperPath: store.adapter.wallpaper
                lvPillW: store.adapter.lvPillW
                lvPillH: store.adapter.lvPillH
                lvNotchW: store.adapter.lvNotchW
                lvNotchH: store.adapter.lvNotchH
                lvBarH: store.adapter.lvBarH
                isLayoutPageFn: win.isLayoutPage
                isActiveFn: win.isActive
                onHovered: function(i) { win.selected = i }
                onActivated: function(i) { win.activate(i) }
            }

            MediaPlayerPage {
                theme: theme
                snap: win.snap
                shown: win.isMedia
                mediaW: win.mediaW
                mediaH: win.mediaH
                playing: win.mediaPlaying
                title: win.mediaTitle
                artist: win.mediaArtist
                artUrl: win.mediaArt
                lengthSec: win.mediaLen
                positionSec: win.mediaPos
                onMediaCommand: function(args) { win.mediaCmd(args) }
            }

            NotificationsPage {
                id: notifPage
                theme: theme
                snap: win.snap
                shown: win.isNotif
                notifW: win.notifW
                expandedHeight: win.eH
                searchQuery: win.searchQuery
                trackedNotifications: notifServer.trackedNotifications
                filteredNotifications: win.notifList
                selected: win.selected
                onHovered: function(i) { win.selected = i }
                onAdjustSelectionAfterDismiss: function(ns) { win.selected = ns }
                onWheeled: function(d) { win.wheelMove(d) }
            }

            ShotMarkupPage {
                id: shotPanel
                theme: theme
                snap: win.snap
                shown: win.isShot
                shotW: win.shotW
                shotH: win.shotH
                onOpened: {
                    win.fromMenu = false
                    win.expanded = true
                    win.page = "shot"
                }
                onClosed: win.expanded = false
            }

            SegmentedTabs {
                id: notesShelfTabs
                anchors.top: parent.top
                anchors.topMargin: 19
                anchors.right: parent.right
                anchors.rightMargin: 16
                z: 2
                property bool shown: win.isNotes || win.isShelf
                opacity: shown ? 1 : 0
                visible: opacity > 0
                theme: theme
                current: win.page
                tabs: [
                    { t: "Notes", p: "notes" },
                    { t: "Shelf", p: "shelf" }
                ]
                onSelected: function(v) { win.stepTo(v) }
                Behavior on opacity {
                    enabled: !win.snap
                    SequentialAnimation {
                        PauseAnimation { duration: theme.dur(notesShelfTabs.shown ? 110 : 0) }
                        NumberAnimation {
                            duration: theme.tPanel(notesShelfTabs.shown)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: notesShelfTabs.shown ? theme.curveEnter : theme.curveExit
                        }
                    }
                }
            }

            NotesPage {
                id: notesPage
                theme: theme
                snap: win.snap
                shown: win.isNotes
                notesW: win.notesW
                notesH: win.notesH
                page: win.page
                savedNotesText: store.adapter.notesText
                onSaveNotes: function(txt) { store.adapter.notesText = txt }
                onStepToPage: function(pg) { win.stepTo(pg) }
                onBackRequested: win.goBack()
            }

            ShelfPage {
                theme: theme
                snap: win.snap
                shown: win.isShelf
                shelfW: win.shelfW
                shelfH: win.shelfH
                page: win.page
                shelf: win.shelf
                shelfMsg: win.shelfMsg
                containsDrag: shelfDrop.containsDrag
                baseNameFn: win.baseName
                extOfFn: win.extOf
                isImgFn: win.isImg
                onStepToPage: function(pg) { win.stepTo(pg) }
                onPasteRequested: win.shelfPaste()
                onPickRequested: win.shelfPick()
                onClearRequested: win.shelfClear()
                onRemoveRequested: function(i) { win.shelfRemove(i) }
            }

            MonitorPage {
                theme: theme
                monitor: monitorService
                snap: win.snap
                shown: win.isMonitor
                monW: win.monW
                monH: win.monH
            }

            CapturePage {
                theme: theme
                snap: win.snap
                shown: win.isCapture
                capW: win.capW
                capH: win.capH
                capTab: win.capTab
                capStillIdx: win.capStillIdx
                capRecIdx: win.capRecIdx
                capRecArea: win.capRecArea
                capMicOn: win.capMicOn
                hasHypr: win.hasHypr
                recording: win.recording
                recSec: win.recSec
                onTabChanged: function(tab) { win.capTab = tab }
                onStillSelected: function(idx) { win.capStillIdx = idx }
                onRecAreaToggled: { win.capRecIdx = 0; win.capRecArea = !win.capRecArea }
                onRecMicToggled: { win.capRecIdx = 1; win.capMicOn = !win.capMicOn }
                onTriggerRequested: win.triggerCapture()
            }

            SettingsPage {
                id: settingsPage
                theme: theme
                snap: win.snap
                shown: win.isSystem
                panelW: win.sysW
                panelH: win.sysH
                activeTab: win.settingsTab
                rowIdx: win.sysIdx
                userName: lock.user
                avatarPath: store.adapter.avatar !== "" ? store.adapter.avatar : lock.avatarPath
                wifiOn: win.wifiOn
                wifiSsid: win.wifiSsid
                btOn: win.btOn
                btDevice: win.btDevice
                hotspotOn: win.hotspotOn
                hotspotSsid: store.adapter.hotspotSsid
                muted: win.muted
                volPct: win.volPct
                micMuted: win.micMuted
                micPct: win.micPct
                briPct: win.briPct
                eyeCareOn: win.eyeCareOn
                eyeWarmthLabel: win.eyeWarmths[win.eyeWarmIdx].label
                caffeineOn: win.caffeineOn
                cafDurationLabel: win.cafDurations[win.cafDurIdx].label
                lightMode: store.adapter.lightMode
                paletteName: store.adapter.palette
                wallpaperName: store.adapter.wallpaper !== "" ? store.adapter.wallpaper.split("/").pop() : ""
                wallEvery: store.adapter.wallEvery
                typeName: store.adapter.type
                placeName: store.adapter.placement
                lengthVal: win.getVal("length")
                thickVal: win.getVal("thick")
                roundingName: store.adapter.rounding
                innerRoundingName: store.adapter.innerRounding
                opacityStr: store.adapter.opacity
                animSpeedName: store.adapter.animSpeed
                lockTypeName: store.adapter.lockType
                dimLabel: win.dimDelays[win.idleIdxFor("dim")].label
                lockLabel: win.lockDelays[win.idleIdxFor("lock")].label
                suspendLabel: win.suspendDelays[win.idleIdxFor("suspend")].label
                logoutLabel: win.logoutDelays[win.idleIdxFor("logout")].label
                monitor: monitorService
                batPct: win.batPct
                batCharging: win.batCharging
                powerProfile: win.powerProfile
                onTabSelected: function(t) { win.settingsTab = t; win.sysIdx = 0 }
                onRowHovered: function(idx) { win.sysIdx = idx }
                onRowActivated: function(idx) { win.sysToggle(idx) }
                onRowSecondary: function(idx) { win.sysConnect(idx) }
                onRowAdjusted: function(idx, d) { win.sysAdjust(idx, d) }
                onVolumeChanged: function(pct) { win.setVolume(pct) }
                onMicChanged: function(pct) { win.setMicVolume(pct) }
                onBrightnessChanged: function(pct) { win.setBrightness(pct) }
                onBackRequested: win.goBack()
            }

            NetworkListPage {
                id: netPage
                theme: theme
                snap: win.snap
                shown: win.isNetList
                netW: win.netW
                expandedHeight: win.eH
                rowHeight: win.rowH
                page: win.page
                items: win.items
                selected: win.selected
                wifiPassMode: win.wifiPassMode
                wifiTarget: win.wifiTarget
                netStatus: win.netStatus
                scanning: wifiScan.running || btScan.running
                onHovered: function(i) { win.selected = i }
                onActivated: function(i) { win.activate(i) }
                onSubmitPassword: function(pw) {
                    if (netAct.running) return
                    win.netStatus = "Connecting..."
                    win.wifiTryingNoPass = false
                    netAct.command = ["nmcli", "dev", "wifi", "connect", win.wifiTarget, "password", pw]
                    netAct.running = true
                    win.wifiPassMode = false
                }
                onBackRequested: win.goBack()
            }

            LauncherPage {
                theme: theme
                snap: win.snap
                shown: win.isLauncher
                page: win.page
                launchW: win.launchW
                launchRows: win.launchRows
                rowHeight: win.rowH
                pillHeight: pill.height
                pillTopLeftRadius: pill.topLeftRadius
                pillTopRightRadius: pill.topRightRadius
                pillBottomLeftRadius: pill.bottomLeftRadius
                pillBottomRightRadius: pill.bottomRightRadius
                items: win.items
                selected: win.selected
                onHovered: function(i) { win.selected = i }
                onActivated: function(i) { win.activate(i) }
                onWheeled: function(d) { win.wheelMove(d) }
            }

            SearchHeader {
                id: searchHeader
                theme: theme
                snap: win.snap
                page: win.page
                searchQuery: win.searchQuery
                expandedWidth: win.eW
                launchWidth: win.launchW
                pillWidth: pill.width
                pillTopLeftRadius: pill.topLeftRadius
                pillTopRightRadius: pill.topRightRadius
                isLauncher: win.isLauncher
                isNotif: win.isNotif
                isApp: win.isApp
                isWall: win.isWall || win.isAvatar
                isCarousel: win.isCarousel
                hasSearch: win.hasSearch
                itemCount: win.items.length
                notifCount: notifPage.count
                clipCount: win.clipItems.length
                appPages: win.appPages
                onSearchQueryEdited: function(q) {
                    if (win.searchQuery !== q) {
                        win.searchQuery = q
                        win.selected = 0
                    }
                }
                onStepToPage: function(pg) { win.stepTo(pg) }
                onGotoAppPage: function(pg) { win.gotoApp(pg) }
                onClearAction: {
                    if (win.isNotif) {
                        win.clearNotifs()
                    } else {
                        Quickshell.execDetached(["cliphist", "wipe"])
                        win.clipItems = []
                        win.selected = 0
                    }
                }
                onMoveSelection: function(s) { win.move(s) }
                onTabSwitch: function(d) { win.tabSwitch(d) }
                onCycleWallTimer: root.cycleWallTimer()
                onToggleDarkLight: root.toggleDarkLight()
                onActivateSelected: win.activate(win.selected)
                onBackRequested: win.goBack()
            }

            WallpaperCarouselPage {
                theme: theme
                snap: win.snap
                shown: win.isWall || win.isAvatar
                page: win.page
                filteredWalls: win.isAvatar ? win.filteredAvatars : win.filteredWalls
                items: win.items
                selected: win.selected
                searchQuery: win.searchQuery
                wallDir: win.isAvatar ? win.avatarDir : win.wallDir
                wallEvery: store.adapter.wallEvery
                onHovered: function(i) { win.selected = i }
                onActivated: function(i) { win.activate(i) }
                onMoveSelection: function(s) { win.move(s) }
                onCycleWallTimer: root.cycleWallTimer()
            }

            ThemeCarouselPage {
                theme: theme
                snap: win.snap
                shown: win.isTheme
                page: win.page
                filteredThemes: win.filteredThemes
                selected: win.selected
                searchQuery: win.searchQuery
                activePalette: store.adapter.palette
                onHovered: function(i) { win.selected = i }
                onActivated: function(i) { win.activate(i) }
                onMoveSelection: function(s) { win.move(s) }
            }
        }
    }
}
