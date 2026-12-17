import QtQuick
import Quickshell.Io

Item {
    id: monitor

    // === Properties ===
    property bool active: false
    property var cpuHist: []
    property var ramHist: []
    property var dlHist: []
    property var ulHist: []
    property int historyLimit: 40
    property int sampleTick: 0
    property int cpuPct: 0
    property int ramPct: 0
    property real ramUsed: 0
    property real ramTotal: 0
    property real dlSpeed: 0
    property real ulSpeed: 0
    property real netMax: 524288
    property real prevTime: 0
    property real prevIdle: 0
    property real prevTotal: 0
    property real prevRx: 0
    property real prevTx: 0
    property string kernel: ""
    property string osName: ""
    property string hostName: ""
    property string wmName: ""
    property string cpuName: ""
    property string gpuName: ""
    property string shellName: ""
    property string pkgCount: ""
    property string localIp: ""
    property string displayMode: ""
    property string uptimeText: ""
    property string diskText: ""
    property string batHealth: ""
    property string batPower: ""

    onActiveChanged: {
        if (active) {
            prevTime = 0
            prevTotal = 0
            monProc.running = true
            sysInfoProc.running = true
        } else {
            monProc.running = false
            sysInfoProc.running = false
        }
    }

    // === JS Helpers ===
    function appendHistory(history, value) {
        return history.concat([value]).slice(-historyLimit)
    }

    function formatSpeed(bytesPerSec) {
        if (bytesPerSec < 1024) return Math.round(bytesPerSec) + " B/s"
        if (bytesPerSec < 1048576) return Math.round(bytesPerSec / 1024) + " KB/s"
        return (bytesPerSec / 1048576).toFixed(1) + " MB/s"
    }

    // First sample only primes baseline counters; rates and history update from the second sample onward
    function parseSample(text) {
        var lines = text.split("\n")
        var now = Date.now()
        var primed = prevTime > 0
        var inNet = false
        var rx = 0, tx = 0, memTotalKb = 0, memAvailKb = 0
        var cpu = cpuPct

        for (var i = 0; i < lines.length; i++) {
            var line = lines[i]
            if (line.indexOf("---NET---") === 0) { inNet = true; continue }
            if (!inNet) {
                if (line.indexOf("cpu ") === 0) {
                    var fields = line.trim().split(/\s+/).slice(1).map(Number)
                    var idle = fields[3] + (fields[4] || 0)
                    var total = 0
                    for (var j = 0; j < Math.min(8, fields.length); j++) total += fields[j]
                    if (prevTotal > 0) {
                        var deltaTotal = total - prevTotal
                        var deltaIdle = idle - prevIdle
                        cpu = deltaTotal > 0 ? Math.round(100 * (deltaTotal - deltaIdle) / deltaTotal) : 0
                    }
                    prevTotal = total
                    prevIdle = idle
                } else if (line.indexOf("MemTotal") === 0) {
                    memTotalKb = parseInt(line.replace(/\D/g, ""))
                } else if (line.indexOf("MemAvailable") === 0) {
                    memAvailKb = parseInt(line.replace(/\D/g, ""))
                }
            } else {
                var colonIdx = line.indexOf(":")
                if (colonIdx < 0) continue
                var iface = line.slice(0, colonIdx).trim()
                if (iface === "lo" || iface.indexOf("veth") === 0 || iface.indexOf("docker") === 0 || iface.indexOf("br-") === 0 || iface.indexOf("virbr") === 0) continue
                var netFields = line.slice(colonIdx + 1).trim().split(/\s+/)
                rx += parseFloat(netFields[0]) || 0
                tx += parseFloat(netFields[8]) || 0
            }
        }

        var dl = dlSpeed
        var ul = ulSpeed
        if (primed) {
            var secs = Math.max(0.2, (now - prevTime) / 1000)
            dl = Math.max(0, (rx - prevRx) / secs)
            ul = Math.max(0, (tx - prevTx) / secs)
        }
        prevTime = now
        prevRx = rx
        prevTx = tx

        if (memTotalKb > 0) {
            ramTotal = memTotalKb / 1048576
            ramUsed = (memTotalKb - memAvailKb) / 1048576
            ramPct = Math.round(100 * (memTotalKb - memAvailKb) / memTotalKb)
        }
        cpuPct = cpu
        dlSpeed = dl
        ulSpeed = ul

        if (primed) {
            cpuHist = appendHistory(cpuHist, cpu)
            ramHist = appendHistory(ramHist, ramPct)
            dlHist = appendHistory(dlHist, dl)
            ulHist = appendHistory(ulHist, ul)
            var peak = 524288
            for (var k = 0; k < dlHist.length; k++) if (dlHist[k] > peak) peak = dlHist[k]
            for (var k = 0; k < ulHist.length; k++) if (ulHist[k] > peak) peak = ulHist[k]
            netMax = peak
            sampleTick += 1
        }
    }

    function drawSparkline(ctx, width, height, samples, strokeColor, maxValue, overlay) {
        if (!overlay) ctx.reset()
        var count = samples.length
        if (count < 2 || width <= 0) return
        var step = width / (historyLimit - 1)
        var startX = (historyLimit - count) * step
        var pts = []
        var i

        for (i = 0; i < count; i++) {
            pts.push({
                x: startX + i * step,
                y: height - 2 - (Math.min(samples[i], maxValue) / maxValue) * (height - 4)
            })
        }

        ctx.beginPath()
        ctx.moveTo(startX, height)
        for (i = 0; i < count; i++) ctx.lineTo(pts[i].x, pts[i].y)
        ctx.lineTo(pts[count - 1].x, height)
        ctx.closePath()
        ctx.fillStyle = Qt.alpha(strokeColor, 0.16)
        ctx.fill()

        ctx.beginPath()
        ctx.moveTo(pts[0].x, pts[0].y)
        for (i = 1; i < count; i++) ctx.lineTo(pts[i].x, pts[i].y)
        ctx.strokeStyle = strokeColor
        ctx.lineWidth = 1.6
        ctx.lineJoin = "round"
        ctx.stroke()
    }

    // === Child Processes & Timers ===
    Process {
        id: monProc
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; echo ---NET---; cat /proc/net/dev"]
        stdout: StdioCollector { onStreamFinished: monitor.parseSample(text) }
    }

    // One-shot system snapshot: extracts static OS/hardware specs, stripping pci revision/vendor noise and falling back from wlr-randr to DRM modes
    Process {
        id: sysInfoProc
        command: ["sh", "-c",
            "printf 'KERNEL:%s\\n' \"$(uname -r)\"; "
            + "printf 'UPTIME:%s\\n' \"$(awk '{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); print (d>0?d\"d \":\"\") h\"h \" m\"m\"}' /proc/uptime)\"; "
            + "printf 'DISK:%s\\n' \"$(df -h / | awk 'NR==2{print $3\" / \"$2\" (\"$5\")\"}')\"; "
            + "b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1); "
            + "if [ -n \"$b\" ]; then "
            + "  ef=$(cat \"$b/energy_full\" \"$b/charge_full\" 2>/dev/null | head -n1); "
            + "  ed=$(cat \"$b/energy_full_design\" \"$b/charge_full_design\" 2>/dev/null | head -n1); "
            + "  [ -n \"$ef\" ] && [ -n \"$ed\" ] && [ \"$ed\" -gt 0 ] 2>/dev/null && printf 'BATH:%d%%\\n' \"$((ef * 100 / ed))\"; "
            + "  pw=$(cat \"$b/power_now\" 2>/dev/null || echo \"\"); "
            + "  [ -n \"$pw\" ] && [ \"$pw\" -gt 0 ] 2>/dev/null && awk -v p=\"$pw\" 'BEGIN{printf \"BATP:%.1f W\\n\", p/1000000}'; "
            + "fi; "
            + "printf 'OS:%s\\n' \"$(. /etc/os-release 2>/dev/null && echo \"${PRETTY_NAME:-Linux}\" || echo Linux)\"; "
            + "printf 'HOST:%s\\n' \"$(uname -n 2>/dev/null || echo localhost)\"; "
            + "printf 'WM:%s\\n' \"${XDG_CURRENT_DESKTOP:-${XDG_SESSION_DESKTOP:-${WAYLAND_DISPLAY:-Wayland}}}\"; "
            + "printf 'CPU:%s\\n' \"$(awk -F': ' '/model name/{gsub(/\\(R\\)|\\(TM\\)|CPU @.*/, \"\", $2); gsub(/  +/, \" \", $2); print $2; exit}' /proc/cpuinfo 2>/dev/null)\"; "
            + "printf 'GPU:%s\\n' \"$(lspci 2>/dev/null | awk -F': ' '/VGA|3D|Display/{s=$2; sub(/ \\(rev .*/, \"\", s); gsub(/Corporation /, \"\", s); gsub(/, Inc\\./, \"\", s); gsub(/Advanced Micro Devices \\[AMD\\/ATI\\]/, \"AMD\", s); if (s ~ /\\[.*\\]/) { if (s ~ /^NVIDIA /) { sub(/^NVIDIA [^\\[]*\\[/, \"NVIDIA \", s); sub(/\\]$/, \"\", s) } else { gsub(/\\[|\\]/, \"\", s) } } out=(out!=\"\"?out\", \"s:s)} END{print out}')\"; "
            + "printf 'SHELL:%s\\n' \"$(basename \"${SHELL:-sh}\")\"; "
            + "if command -v pacman >/dev/null 2>&1; then printf 'PKGS:%s (%s AUR)\\n' \"$(pacman -Qq 2>/dev/null | wc -l)\" \"$(pacman -Qqm 2>/dev/null | wc -l)\"; "
            + "elif command -v dpkg-query >/dev/null 2>&1; then printf 'PKGS:%s\\n' \"$(dpkg-query -f '.\\n' -W 2>/dev/null | wc -l)\"; "
            + "elif command -v rpm >/dev/null 2>&1; then printf 'PKGS:%s\\n' \"$(rpm -qa 2>/dev/null | wc -l)\"; fi; "
            + "printf 'IP:%s\\n' \"$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i==\"src\"){print $(i+1); exit}}' || hostname -I 2>/dev/null | awk '{print $1}')\"; "
            + "disp=\"\"; for d in /sys/class/drm/card*-*; do [ -r \"$d/status\" ] && [ \"$(cat \"$d/status\")\" = \"connected\" ] && [ -r \"$d/modes\" ] && disp=$(head -n1 \"$d/modes\" | sed 's/x/×/') && break; done; "
            + "printf 'DISP:%s\\n' \"$disp\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n")
                var kv = {}
                for (var i = 0; i < lines.length; i++) {
                    var idx = lines[i].indexOf(":")
                    if (idx > 0) kv[lines[i].slice(0, idx)] = lines[i].slice(idx + 1).trim()
                }
                monitor.kernel = kv["KERNEL"] || ""
                monitor.uptimeText = kv["UPTIME"] || ""
                monitor.diskText = kv["DISK"] || ""
                monitor.batHealth = kv["BATH"] || ""
                monitor.batPower = kv["BATP"] || ""
                monitor.osName = kv["OS"] || "Linux"
                monitor.hostName = kv["HOST"] || ""
                monitor.wmName = kv["WM"] || "Wayland"
                monitor.cpuName = kv["CPU"] || ""
                monitor.gpuName = kv["GPU"] || ""
                monitor.shellName = kv["SHELL"] || ""
                monitor.pkgCount = kv["PKGS"] || ""
                monitor.localIp = kv["IP"] || ""
                monitor.displayMode = kv["DISP"] || ""
            }
        }
    }

    Component.onDestruction: {
        monProc.running = false
        sysInfoProc.running = false
    }

    Timer {
        interval: 1000
        running: monitor.active
        repeat: true
        onTriggered: if (!monProc.running) monProc.running = true
    }
}
