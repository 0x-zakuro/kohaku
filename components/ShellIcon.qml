import QtQuick

Canvas {
    id: iconCanvas

    // === Properties ===
    required property string kind
    required property color iconColor
    property real iconScale: 0
    property int size: 16

    width: size
    height: size

    onIconColorChanged: if (visible) requestPaint()
    onKindChanged: if (visible) requestPaint()
    onIconScaleChanged: if (visible) requestPaint()
    onSizeChanged: if (visible) requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: drawIcon(getContext("2d"), kind, iconColor, iconScale)

    // === JS Helpers ===
    function drawIcon(ctx, k, col, scl) {
        ctx.reset()
        var s = scl > 0 ? scl : ((width > 0) ? width / 16 : 1)
        if (s !== 1) ctx.scale(s, s)
        ctx.strokeStyle = col
        ctx.fillStyle = col
        ctx.lineWidth = 1.5
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        var P = Math.PI
        var i, a
        ctx.beginPath()
        if (k === "wifi") {
            ctx.arc(8, 12.5, 1.2, 0, P * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(8, 12.5, 4.5, -2.35, -0.79); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 12.5, 8, -2.35, -0.79); ctx.stroke()
        } else if (k === "bt") {
            ctx.moveTo(5, 5); ctx.lineTo(11, 11); ctx.lineTo(8, 14); ctx.lineTo(8, 2); ctx.lineTo(11, 5); ctx.lineTo(5, 11)
            ctx.stroke()
        } else if (k === "bat") {
            ctx.strokeRect(1.5, 4.5, 11, 7); ctx.fillRect(13.2, 6.5, 1.4, 3); ctx.fillRect(3.2, 6.2, 6, 3.6)
        } else if (k === "caf") {
            ctx.strokeRect(2.5, 6.5, 8, 7)
            ctx.arc(10.5, 10, 2.2, -1.4, 1.4); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(5, 2.5); ctx.lineTo(5, 4.5); ctx.moveTo(8, 2.5); ctx.lineTo(8, 4.5); ctx.stroke()
        } else if (k === "eye") {
            ctx.moveTo(1.5, 8); ctx.quadraticCurveTo(8, 2, 14.5, 8); ctx.quadraticCurveTo(8, 14, 1.5, 8); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 8, 2.1, 0, P * 2); ctx.fill()
        } else if (k === "pwr") {
            ctx.arc(8, 8.6, 5.1, -0.95, P * 2 - 2.19); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(8, 2.2); ctx.lineTo(8, 7.6); ctx.stroke()
        } else if (k === "vol" || k === "volmute") {
            ctx.moveTo(2, 6); ctx.lineTo(5, 6); ctx.lineTo(9, 3); ctx.lineTo(9, 13); ctx.lineTo(5, 10); ctx.lineTo(2, 10); ctx.closePath(); ctx.fill()
            if (k === "volmute") {
                ctx.beginPath(); ctx.moveTo(11.5, 6); ctx.lineTo(15, 10); ctx.moveTo(15, 6); ctx.lineTo(11.5, 10); ctx.stroke()
            } else {
                ctx.beginPath(); ctx.arc(9, 8, 3.6, -0.75, 0.75); ctx.stroke()
                ctx.beginPath(); ctx.arc(9, 8, 6.2, -0.75, 0.75); ctx.stroke()
            }
        } else if (k === "bri") {
            ctx.arc(8, 8, 3, 0, P * 2); ctx.fill()
            for (i = 0; i < 8; i++) {
                a = i * P / 4
                ctx.beginPath()
                ctx.moveTo(8 + Math.cos(a) * 4.9, 8 + Math.sin(a) * 4.9)
                ctx.lineTo(8 + Math.cos(a) * 6.9, 8 + Math.sin(a) * 6.9)
                ctx.stroke()
            }
        } else if (k === "still") {
            ctx.strokeRect(1.5, 4.5, 13, 9); ctx.fillRect(5.5, 2.5, 5, 2)
            ctx.beginPath(); ctx.arc(8, 9, 2.5, 0, P * 2); ctx.stroke()
        } else if (k === "rec") {
            ctx.arc(8, 8, 5.8, 0, P * 2); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 8, 2.8, 0, P * 2); ctx.fill()
        } else if (k === "disp") {
            ctx.strokeRect(1.5, 2.5, 13, 9)
            ctx.beginPath(); ctx.moveTo(5.5, 14); ctx.lineTo(10.5, 14); ctx.moveTo(8, 11.5); ctx.lineTo(8, 14); ctx.stroke()
        } else if (k === "win") {
            ctx.strokeRect(1.5, 5.5, 9, 8); ctx.strokeRect(5.5, 2.5, 9, 8)
        } else if (k === "area") {
            ctx.moveTo(4.5, 1.5); ctx.lineTo(4.5, 11.5); ctx.lineTo(14.5, 11.5)
            ctx.moveTo(1.5, 4.5); ctx.lineTo(11.5, 4.5); ctx.lineTo(11.5, 14.5); ctx.stroke()
        } else if (k === "mic" || k === "micoff") {
            ctx.strokeRect(6, 1.5, 4, 8)
            ctx.beginPath(); ctx.arc(8, 7.5, 5, 0.1, P - 0.1); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(8, 12.5); ctx.lineTo(8, 14.5); ctx.moveTo(5.5, 14.5); ctx.lineTo(10.5, 14.5); ctx.stroke()
            if (k === "micoff") { ctx.beginPath(); ctx.moveTo(2.5, 2.5); ctx.lineTo(13.5, 13.5); ctx.stroke() }
        } else if (k === "prev") {
            ctx.fillRect(3, 3.5, 1.8, 9)
            ctx.moveTo(13, 3.5); ctx.lineTo(5.8, 8); ctx.lineTo(13, 12.5); ctx.closePath(); ctx.fill()
        } else if (k === "next") {
            ctx.fillRect(11.2, 3.5, 1.8, 9)
            ctx.moveTo(3, 3.5); ctx.lineTo(10.2, 8); ctx.lineTo(3, 12.5); ctx.closePath(); ctx.fill()
        } else if (k === "play") {
            ctx.moveTo(4.5, 2.5); ctx.lineTo(13.5, 8); ctx.lineTo(4.5, 13.5); ctx.closePath(); ctx.fill()
        } else if (k === "pause") {
            ctx.fillRect(3.5, 3, 3, 10); ctx.fillRect(9.5, 3, 3, 10)
        } else if (k === "theme") {
            ctx.arc(8, 8, 6.3, 0, P * 2); ctx.stroke()
            ctx.beginPath(); ctx.arc(5.4, 6.8, 1, 0, P * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(8.4, 4.9, 1, 0, P * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(11, 7.6, 1, 0, P * 2); ctx.fill()
        } else if (k === "wall") {
            ctx.strokeRect(1.5, 2.5, 13, 11)
            ctx.beginPath(); ctx.moveTo(1.5, 12); ctx.lineTo(6, 7.5); ctx.lineTo(9, 10.5); ctx.lineTo(11, 8.5); ctx.lineTo(14.5, 12); ctx.stroke()
            ctx.beginPath(); ctx.arc(11.5, 5.6, 1.2, 0, P * 2); ctx.fill()
        } else if (k === "layout") {
            ctx.strokeRect(1.5, 2.5, 13, 11)
            ctx.beginPath(); ctx.moveTo(1.5, 6.5); ctx.lineTo(14.5, 6.5); ctx.moveTo(6.5, 6.5); ctx.lineTo(6.5, 13.5); ctx.stroke()
        } else if (k === "sys") {
            ctx.moveTo(2, 4.5); ctx.lineTo(14, 4.5); ctx.moveTo(2, 11.5); ctx.lineTo(14, 11.5); ctx.stroke()
            ctx.beginPath(); ctx.arc(5.5, 4.5, 2, 0, P * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(10.5, 11.5, 2, 0, P * 2); ctx.fill()
        } else if (k === "media") {
            ctx.arc(5, 12, 2.2, 0, P * 2); ctx.fill()
            ctx.beginPath(); ctx.moveTo(7.2, 12); ctx.lineTo(7.2, 3.2); ctx.lineTo(13, 2); ctx.lineTo(13, 10); ctx.stroke()
            ctx.beginPath(); ctx.arc(11, 10, 2.2, 0, P * 2); ctx.fill()
        } else if (k === "notif") {
            ctx.arc(8, 6.5, 3.8, P, 0)
            ctx.lineTo(11.8, 10.5); ctx.lineTo(13, 11.5); ctx.lineTo(3, 11.5); ctx.lineTo(4.2, 10.5); ctx.lineTo(4.2, 6.5); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(6.8, 13.7); ctx.lineTo(9.2, 13.7); ctx.stroke()
        } else if (k === "capture") {
            ctx.moveTo(2, 5.5); ctx.lineTo(2, 2); ctx.lineTo(5.5, 2)
            ctx.moveTo(10.5, 2); ctx.lineTo(14, 2); ctx.lineTo(14, 5.5)
            ctx.moveTo(14, 10.5); ctx.lineTo(14, 14); ctx.lineTo(10.5, 14)
            ctx.moveTo(5.5, 14); ctx.lineTo(2, 14); ctx.lineTo(2, 10.5); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 8, 2.2, 0, P * 2); ctx.stroke()
        } else if (k === "hotspot") {
            ctx.arc(8, 8, 1.6, 0, P * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(8, 8, 4.5, -0.9, 0.9); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 8, 4.5, P - 0.9, P + 0.9); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 8, 7.2, -0.9, 0.9); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 8, 7.2, P - 0.9, P + 0.9); ctx.stroke()
        } else if (k === "monitor") {
            ctx.moveTo(1.5, 14); ctx.lineTo(14.5, 14); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(2, 10.5); ctx.lineTo(5.5, 6.5); ctx.lineTo(8.5, 9); ctx.lineTo(14, 2.8); ctx.stroke()
        } else if (k === "caps") {
            ctx.moveTo(8, 2); ctx.lineTo(13.5, 8); ctx.lineTo(10.5, 8); ctx.lineTo(10.5, 11); ctx.lineTo(5.5, 11); ctx.lineTo(5.5, 8); ctx.lineTo(2.5, 8); ctx.closePath()
            ctx.moveTo(5.5, 14); ctx.lineTo(10.5, 14); ctx.stroke()
        } else if (k === "num") {
            ctx.strokeRect(2, 2, 12, 12)
            ctx.moveTo(6.5, 6.5); ctx.lineTo(8.5, 5); ctx.lineTo(8.5, 11); ctx.moveTo(6.5, 11); ctx.lineTo(10.5, 11); ctx.stroke()
        } else if (k === "search") {
            ctx.arc(7, 7, 4.5, 0, P * 2); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(10.4, 10.4); ctx.lineTo(14, 14); ctx.stroke()
        } else if (k === "check") {
            ctx.moveTo(3, 8.5); ctx.lineTo(6.5, 12); ctx.lineTo(13, 4.5); ctx.stroke()
        } else if (k === "chev") {
            ctx.moveTo(6, 3.5); ctx.lineTo(10.5, 8); ctx.lineTo(6, 12.5); ctx.stroke()
        } else if (k === "lock") {
            ctx.roundedRect(3.5, 7.2, 9, 6.3, 1.6, 1.6); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(5.3, 7.2); ctx.lineTo(5.3, 5.2); ctx.arc(8, 5.2, 2.7, P, 0); ctx.lineTo(10.7, 7.2); ctx.stroke()
            ctx.beginPath(); ctx.arc(8, 10.3, 0.9, 0, P * 2); ctx.fill()
        } else if (k === "suspend") {
            // Crescent moon
            ctx.arc(8.4, 8, 5.2, 0.55, 5.15); ctx.stroke()
            ctx.beginPath(); ctx.arc(10.4, 6.2, 4.1, 1.35, 4.45); ctx.stroke()
        } else if (k === "logout") {
            ctx.moveTo(6.5, 2.8); ctx.lineTo(3, 2.8); ctx.lineTo(3, 13.2); ctx.lineTo(6.5, 13.2); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(6.5, 8); ctx.lineTo(13.5, 8); ctx.moveTo(10.8, 5.3); ctx.lineTo(13.5, 8); ctx.lineTo(10.8, 10.7); ctx.stroke()
        } else if (k === "reboot") {
            ctx.arc(8, 8, 4.8, 0.2, 5.45); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(11.2, 1.9); ctx.lineTo(11.2, 4.45); ctx.lineTo(8.7, 4.45); ctx.stroke()
        }
    }
}
