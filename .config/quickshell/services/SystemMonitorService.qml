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
    property int monN: 40
    property int monTick: 0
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
        }
    }

    // === JS Helpers ===
    function fmtSpeed(b) {
        if (b < 1024) return Math.round(b) + " B/s"
        if (b < 1048576) return Math.round(b / 1024) + " KB/s"
        return (b / 1048576).toFixed(1) + " MB/s"
    }

    function parseMon(text) {
        var lines = text.split("\n")
        var now = Date.now()
        var primed = prevTime > 0
        var inNet = false
        var rx = 0, tx = 0, mt = 0, ma = 0
        var cpu = cpuPct

        for (var i = 0; i < lines.length; i++) {
            var ln = lines[i]
            if (ln.indexOf("---NET---") === 0) { inNet = true; continue }
            if (!inNet) {
                if (ln.indexOf("cpu ") === 0) {
                    var f = ln.trim().split(/\s+/).slice(1).map(Number)
                    var idle = f[3] + (f[4] || 0)
                    var total = 0
                    for (var j = 0; j < Math.min(8, f.length); j++) total += f[j]
                    if (prevTotal > 0) {
                        var dt = total - prevTotal
                        var di = idle - prevIdle
                        cpu = dt > 0 ? Math.round(100 * (dt - di) / dt) : 0
                    }
                    prevTotal = total
                    prevIdle = idle
                } else if (ln.indexOf("MemTotal") === 0) {
                    mt = parseInt(ln.replace(/\D/g, ""))
                } else if (ln.indexOf("MemAvailable") === 0) {
                    ma = parseInt(ln.replace(/\D/g, ""))
                }
            } else {
                var c = ln.indexOf(":")
                if (c < 0) continue
                var name = ln.slice(0, c).trim()
                if (name === "lo" || name.indexOf("veth") === 0 || name.indexOf("docker") === 0 || name.indexOf("br-") === 0 || name.indexOf("virbr") === 0) continue
                var g = ln.slice(c + 1).trim().split(/\s+/)
                rx += parseFloat(g[0]) || 0
                tx += parseFloat(g[8]) || 0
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

        if (mt > 0) {
            ramTotal = mt / 1048576
            ramUsed = (mt - ma) / 1048576
            ramPct = Math.round(100 * (mt - ma) / mt)
        }
        cpuPct = cpu
        dlSpeed = dl
        ulSpeed = ul

        if (primed) {
            cpuHist = cpuHist.concat([cpu]).slice(-monN)
            ramHist = ramHist.concat([ramPct]).slice(-monN)
            dlHist = dlHist.concat([dl]).slice(-monN)
            ulHist = ulHist.concat([ul]).slice(-monN)
            netMax = Math.max(524288, Math.max.apply(null, dlHist.concat(ulHist)))
            monTick += 1
        }
    }

    function drawSpark(ctx, w, h, arr, col, maxV, keep) {
        if (!keep) ctx.reset()
        var n = arr.length
        if (n < 2 || w <= 0) return
        var step = w / (monN - 1)
        var x0 = (monN - n) * step
        var i, x, y

        ctx.beginPath()
        ctx.moveTo(x0, h)
        for (i = 0; i < n; i++) {
            x = x0 + i * step
            y = h - 2 - (Math.min(arr[i], maxV) / maxV) * (h - 4)
            ctx.lineTo(x, y)
        }
        ctx.lineTo(x0 + (n - 1) * step, h)
        ctx.closePath()
        ctx.fillStyle = Qt.alpha(col, 0.16)
        ctx.fill()

        ctx.beginPath()
        for (i = 0; i < n; i++) {
            x = x0 + i * step
            y = h - 2 - (Math.min(arr[i], maxV) / maxV) * (h - 4)
            if (i === 0) ctx.moveTo(x, y)
            else ctx.lineTo(x, y)
        }
        ctx.strokeStyle = col
        ctx.lineWidth = 1.6
        ctx.lineJoin = "round"
        ctx.stroke()
    }

    // === Child Processes & Timers ===
    Process {
        id: monProc
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; echo ---NET---; cat /proc/net/dev"]
        stdout: StdioCollector { onStreamFinished: monitor.parseMon(text) }
    }

    Process {
        id: sysInfoProc
        command: ["sh", "-c",
            "uname -r; "
            + "awk '{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); print (d>0?d\"d \":\"\") h\"h \" m\"m\"}' /proc/uptime; "
            + "df -h / | awk 'NR==2{print $3\" / \"$2\" (\"$5\")\"}'; "
            + "b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1); "
            + "if [ -n \"$b\" ]; then "
            + "  ef=$(cat \"$b/energy_full\" \"$b/charge_full\" 2>/dev/null | head -n1); "
            + "  ed=$(cat \"$b/energy_full_design\" \"$b/charge_full_design\" 2>/dev/null | head -n1); "
            + "  if [ -n \"$ef\" ] && [ -n \"$ed\" ] && [ \"$ed\" -gt 0 ] 2>/dev/null; then awk -v a=\"$ef\" -v b=\"$ed\" 'BEGIN{printf \"%d%%\\n\", a*100/b}'; else echo \"\"; fi; "
            + "  pw=$(cat \"$b/power_now\" 2>/dev/null || echo \"\"); "
            + "  if [ -n \"$pw\" ] && [ \"$pw\" -gt 0 ] 2>/dev/null; then awk -v p=\"$pw\" 'BEGIN{printf \"%.1f W\\n\", p/1000000}'; else echo \"\"; fi; "
            + "else echo \"\"; echo \"\"; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split("\n")
                monitor.kernel = lines[0] || ""
                monitor.uptimeText = lines[1] || ""
                monitor.diskText = lines[2] || ""
                monitor.batHealth = lines[3] || ""
                monitor.batPower = lines[4] || ""
            }
        }
    }

    Timer {
        interval: 1000
        running: monitor.active
        repeat: true
        onTriggered: if (!monProc.running) monProc.running = true
    }
}
