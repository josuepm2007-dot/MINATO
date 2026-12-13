import QtQuick

Item {
    id: root

    // kind: "headphones" | "mouse" | "gamepad" | "keyboard" | "phone" | "computer" | "speaker" | "bluetooth"
    property string kind: "bluetooth"
    property color iconColor: "#D8CFFF"
    property int iconSize: 20

    implicitWidth: iconSize
    implicitHeight: iconSize
    width: iconSize
    height: iconSize

    onKindChanged: iconCanvas.requestPaint()
    onIconColorChanged: iconCanvas.requestPaint()

    Canvas {
        id: iconCanvas
        anchors.fill: parent
        Component.onCompleted: requestPaint()

        function roundRect(ctx, x, y, w, h, r) {
            var rad = Math.min(r, w / 2, h / 2)
            ctx.beginPath()
            ctx.moveTo(x + rad, y)
            ctx.lineTo(x + w - rad, y)
            ctx.quadraticCurveTo(x + w, y, x + w, y + rad)
            ctx.lineTo(x + w, y + h - rad)
            ctx.quadraticCurveTo(x + w, y + h, x + w - rad, y + h)
            ctx.lineTo(x + rad, y + h)
            ctx.quadraticCurveTo(x, y + h, x, y + h - rad)
            ctx.lineTo(x, y + rad)
            ctx.quadraticCurveTo(x, y, x + rad, y)
            ctx.closePath()
        }

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            var s = Math.min(width, height) / 24.0
            ctx.save()
            ctx.scale(s, s)
            ctx.strokeStyle = root.iconColor
            ctx.fillStyle = root.iconColor
            ctx.lineWidth = 2.0
            ctx.lineCap = "round"
            ctx.lineJoin = "round"

            if (root.kind === "headphones") {
                ctx.beginPath()
                ctx.arc(12, 12, 8.5, Math.PI, 0, false)
                ctx.stroke()
                roundRect(ctx, 3.5, 13, 4.2, 7.2, 2)
                ctx.stroke()
                roundRect(ctx, 16.3, 13, 4.2, 7.2, 2)
                ctx.stroke()
            } else if (root.kind === "speaker") {
                roundRect(ctx, 5, 2.5, 14, 19, 2.5)
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(12, 7, 1.3, 0, Math.PI * 2)
                ctx.fill()
                ctx.beginPath()
                ctx.arc(12, 14.5, 3.8, 0, Math.PI * 2)
                ctx.stroke()
            } else if (root.kind === "keyboard") {
                roundRect(ctx, 2.5, 6, 19, 12, 2.5)
                ctx.stroke()
                var topXs = [6, 9.5, 13, 16.5]
                for (var i = 0; i < topXs.length; i++) {
                    ctx.beginPath()
                    ctx.moveTo(topXs[i], 10)
                    ctx.lineTo(topXs[i] + 1, 10)
                    ctx.stroke()
                }
                ctx.beginPath()
                ctx.moveTo(7, 14)
                ctx.lineTo(17, 14)
                ctx.stroke()
            } else if (root.kind === "mouse") {
                roundRect(ctx, 6.5, 3, 11, 18, 5.5)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(12, 6.5)
                ctx.lineTo(12, 10.5)
                ctx.stroke()
            } else if (root.kind === "gamepad") {
                roundRect(ctx, 2.5, 6.5, 19, 11, 5)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(6.5, 12); ctx.lineTo(10, 12)
                ctx.moveTo(8.25, 10.25); ctx.lineTo(8.25, 13.75)
                ctx.stroke()
                ctx.beginPath(); ctx.arc(15.2, 10.5, 1.0, 0, Math.PI * 2); ctx.fill()
                ctx.beginPath(); ctx.arc(17.4, 13.0, 1.0, 0, Math.PI * 2); ctx.fill()
            } else if (root.kind === "phone") {
                roundRect(ctx, 6.5, 2.5, 11, 19, 2.4)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(11, 18)
                ctx.lineTo(13, 18)
                ctx.stroke()
            } else if (root.kind === "computer") {
                roundRect(ctx, 3.5, 4.5, 17, 11.5, 2)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(2, 19)
                ctx.lineTo(22, 19)
                ctx.stroke()
            } else {
                ctx.beginPath()
                ctx.moveTo(7, 7)
                ctx.lineTo(17, 17)
                ctx.lineTo(12, 21.5)
                ctx.lineTo(12, 2.5)
                ctx.lineTo(17, 7)
                ctx.lineTo(7, 17)
                ctx.stroke()
            }

            ctx.restore()
        }
    }
}
