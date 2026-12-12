import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    // --- Paleta Neón Nocturno con Transparencia ---
    readonly property color cBg: "#0B0617"
    readonly property color cCard: "#52120A26"
    readonly property color cEdge: "#6E4BFF"
    readonly property color cText: "#FFFFFF"
    readonly property color cSub: "#D6CCFF"
    readonly property color cAccent: "#00E5FF"
    readonly property color cBlue: "#0A8CFF"
    readonly property color cPurple: "#B84DFF"
    readonly property color cGreen: "#2EE66B"
    readonly property color cWarn: "#FFB84D"
    readonly property color cErr: "#FF6B8A"

    readonly property string scripts: Quickshell.env("HOME") + "/.config/quickshell/MINATO-Shell/scripts/"
    readonly property string syncFile: Quickshell.env("HOME") + "/.cache/minato-net-sync.json"

    // --- Estado ---
    property string radio: "enabled"
    property bool airplaneOn: false
    property string dev: ""
    property string devState: ""
    property string ssid: ""
    property string conn: ""
    property int signalPct: 0
    property int freq: 0
    property bool autoOn: false
    property real dbmRaw: 0
    property real downBps: 0
    property real upBps: 0
    property real lastRx: -1
    property real lastTx: -1
    property real lastT: 0
    property var networks: []
    property string lastListJson: ""
    property bool scanning: false
    property string statusMsg: ""
    property string statusKind: "info"
    property string connSsid: ""
    property string pwdSsid: ""
    property bool showPwd: false

    readonly property bool wifiOn: !airplaneOn && radio === "enabled"
    readonly property bool isConnected: wifiOn && devState.indexOf("connected") === 0 && ssid !== ""
    readonly property bool connecting: wifiOn && (devState.indexOf("connecting") === 0 || connProc.running)
    readonly property int dbmShown: (dbmRaw < 0 && dbmRaw > -120) ? Math.round(dbmRaw) : Math.round(signalPct / 2 - 100)
    readonly property color stateColor: airplaneOn ? cPurple : (!wifiOn ? "#8A82A8" : (isConnected ? cAccent : (connecting ? cWarn : cSub)))
    readonly property string stateText: airplaneOn ? "Modo avión" : (!wifiOn ? "Apagado" : (connecting ? "Conectando…" : (isConnected ? "Conectado" : "Desconectado")))

    // ==================================================
    // Componentes pequeños (iconos dibujados)
    // ==================================================
    component WifiGlyph: Canvas {
        id: g
        property color col: "#FFFFFF"
        property int level: 3
        implicitWidth: 28
        implicitHeight: 28
        onColChanged: requestPaint()
        onLevelChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var s = Math.min(width, height)
            var cx = width / 2
            var cy = height * 0.86
            var lw = Math.max(2, s * 0.09)
            ctx.lineWidth = lw
            ctx.lineCap = "round"
            ctx.strokeStyle = g.col
            ctx.fillStyle = g.col
            for (var i = 1; i <= 3; i++) {
                ctx.globalAlpha = (i <= g.level) ? 1.0 : 0.28
                ctx.beginPath()
                ctx.arc(cx, cy, s * 0.22 * i, -Math.PI * 0.75, -Math.PI * 0.25, false)
                ctx.stroke()
            }
            ctx.globalAlpha = 1.0
            ctx.beginPath()
            ctx.arc(cx, cy, lw * 0.9, 0, Math.PI * 2, false)
            ctx.fill()
        }
    }

    component SignalBars: Row {
        id: sb
        property int level: 4
        property color col: "#00E5FF"
        spacing: 2
        Repeater {
            model: 4
            Rectangle {
                width: 3
                height: 5 + index * 3
                anchors.bottom: parent.bottom
                radius: 1
                color: sb.col
                opacity: index < sb.level ? 1.0 : 0.25
            }
        }
    }

    component LockGlyph: Item {
        id: lk
        property color col: "#D6CCFF"
        implicitWidth: 14
        implicitHeight: 16
        Rectangle { x: 3; y: 0; width: 8; height: 10; radius: 4; color: "transparent"; border.color: lk.col; border.width: 1.6 }
        Rectangle { x: 0; y: 7; width: 14; height: 9; radius: 2.5; color: lk.col }
    }

    component Toggle: Rectangle {
        id: tg
        property bool checked: false
        property color onColor: "#00E5FF"
        signal toggled()
        implicitWidth: 48
        implicitHeight: 26
        radius: 13
        color: checked ? onColor : "#442E204A"
        border.color: checked ? "#FFFFFF" : root.cEdge
        border.width: 1.2
        opacity: enabled ? 1.0 : 0.4
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {
            x: tg.checked ? tg.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20; radius: 10
            color: "#FFFFFF"
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        MouseArea { anchors.fill: parent; onClicked: tg.toggled() }
    }

    // ==================================================
    // Datos (nmcli + sincronización con Inicio)
    // ==================================================
    Process {
        id: infoProc
        command: ["bash", root.scripts + "wifi-info.sh"]
        stdout: StdioCollector { onStreamFinished: root.applyInfo(text) }
    }
    Process {
        id: speedProc
        command: ["bash", root.scripts + "wifi-speed.sh", root.dev]
        stdout: StdioCollector { onStreamFinished: root.applySpeed(text) }
    }
    Process {
        id: listProc
        stdout: StdioCollector { onStreamFinished: root.applyList(text) }
        onExited: root.scanning = false
    }
    Process {
        id: connProc
        stdout: StdioCollector { onStreamFinished: root.connResult(text) }
    }
    Process {
        id: syncReadProc
        command: ["bash", "-lc", "cat '" + root.syncFile + "' 2>/dev/null || true"]
        stdout: StdioCollector { onStreamFinished: root.applySync(text) }
    }

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            if (!syncReadProc.running) syncReadProc.running = true
            if (root.visible) root.refreshInfo()
        }
    }
    Timer {
        interval: 1000; running: root.visible && root.dev !== "" && root.wifiOn; repeat: true
        onTriggered: if (!speedProc.running) speedProc.running = true
    }
    Timer {
        interval: 15000; running: root.visible && root.wifiOn; repeat: true
        onTriggered: root.refreshList(false)
    }
    Timer {
        id: postTimer
        interval: 1200
        onTriggered: {
            root.refreshInfo()
            if (root.wifiOn) root.refreshList(false)
        }
    }
    Timer {
        id: statusTimer
        interval: 6000
        onTriggered: root.statusMsg = ""
    }

    onVisibleChanged: if (visible) {
        if (!syncReadProc.running) syncReadProc.running = true
        refreshInfo()
        if (wifiOn) refreshList(true)
    }
    Component.onCompleted: {
        if (!syncReadProc.running) syncReadProc.running = true
        refreshInfo()
        refreshList(true)
    }

    // ==================================================
    // Funciones
    // ==================================================
    function writeSync(wifiState, airState) {
        var payload = JSON.stringify({
            wifi: !!wifiState,
            air: !!airState,
            updatedAt: Date.now()
        })
        Quickshell.execDetached([
            "bash", "-lc",
            "mkdir -p \"$HOME/.cache\" && printf '%s\\n' '" + payload.replace(/'/g, "'\\''") + "' > '" + root.syncFile + "'"
        ])
    }

    function applySync(raw) {
        var s = raw.trim()
        if (s === "") return
        try {
            var obj = JSON.parse(s)
            if (typeof obj.air === "boolean" && obj.air !== root.airplaneOn) {
                root.airplaneOn = obj.air
                if (obj.air) {
                    root.radio = "disabled"
                    root.ssid = ""
                    root.devState = "unavailable"
                } else {
                    root.radio = "enabled"
                    postTimer.restart()
                }
            }
            if (typeof obj.wifi === "boolean" && !root.airplaneOn) {
                var nextRadio = obj.wifi ? "enabled" : "disabled"
                if (nextRadio !== root.radio) {
                    root.radio = nextRadio
                    if (!obj.wifi) {
                        root.ssid = ""
                        root.devState = "disconnected"
                    } else {
                        postTimer.restart()
                    }
                }
            }
        } catch (e) {}
    }

    function refreshInfo() {
        if (!infoProc.running) infoProc.running = true
    }

    function refreshList(rescan) {
        if (!wifiOn || listProc.running) return
        scanning = true
        listProc.command = ["bash", scripts + "wifi-list.sh", rescan ? "rescan" : "norescan"]
        listProc.running = true
    }

    function applyInfo(raw) {
        var o = {}
        var lines = raw.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var k = lines[i].indexOf("=")
            if (k > 0) o[lines[i].substring(0, k)] = lines[i].substring(k + 1)
        }
        radio = o.radio || "disabled"
        var newDev = o.dev || ""
        if (newDev !== dev) { lastRx = -1; lastTx = -1 }
        dev = newDev
        devState = o.state || ""
        if (devState.indexOf("connected") === 0) {
            ssid = o.ssid || ""
            conn = o.conn || ""
            signalPct = parseInt(o.signal) || 0
            freq = parseInt(o.freq) || 0
            autoOn = (o.auto === "yes")
        } else {
            ssid = ""
            conn = ""
            signalPct = 0
            freq = 0
            downBps = 0
            upBps = 0
            lastRx = -1
        }
    }

    function applySpeed(raw) {
        var l = raw.trim().split("\n")
        if (l.length < 1 || l[0] === "") return
        var rt = l[0].trim().split(/\s+/)
        var rx = parseFloat(rt[0])
        var tx = parseFloat(rt[1])
        var now = Date.now()
        if (!isNaN(rx) && !isNaN(tx) && lastRx >= 0 && now > lastT) {
            var dt = (now - lastT) / 1000
            downBps = Math.max(0, (rx - lastRx) / dt)
            upBps = Math.max(0, (tx - lastTx) / dt)
        }
        lastRx = isNaN(rx) ? -1 : rx
        lastTx = isNaN(tx) ? -1 : tx
        lastT = now
        if (l.length > 1) {
            var d = parseInt(l[1])
            if (!isNaN(d)) dbmRaw = d
        }
    }

    function applyList(raw) {
        var saved = {}
        var byName = {}
        var lines = raw.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var l = lines[i]
            if (l.indexOf("SAVED:") === 0) { saved[l.substring(6)] = true; continue }
            if (l.indexOf("NET:") !== 0) continue
            var rest = l.substring(4)
            var parts = []
            for (var k = 0; k < 4; k++) {
                var c = rest.indexOf(":")
                if (c < 0) break
                parts.push(rest.substring(0, c))
                rest = rest.substring(c + 1)
            }
            if (parts.length < 4) continue
            var name = rest.replace(/\\:/g, ":").replace(/\\\\/g, "\\")
            if (name === "") continue
            var sig = parseInt(parts[1]) || 0
            var fr = parseInt(parts[2]) || 0
            var sec = parts[3]
            var inuse = parts[0] === "*"
            var cur = byName[name]
            if (!cur) {
                byName[name] = { ssid: name, signal: sig, freq: fr, secured: (sec !== "" && sec !== "--"), inuse: inuse }
            } else {
                if (inuse) { cur.inuse = true; cur.signal = sig; cur.freq = fr }
                else if (!cur.inuse && sig > cur.signal) { cur.signal = sig; cur.freq = fr }
            }
        }
        var arr = []
        for (var key in byName) {
            var o = byName[key]
            o.saved = !!saved[key]
            arr.push(o)
        }
        arr.sort(function(a, b) {
            if (a.inuse !== b.inuse) return a.inuse ? -1 : 1
            return b.signal - a.signal
        })
        var js = JSON.stringify(arr)
        if (js !== lastListJson) {
            lastListJson = js
            var y = netList.contentY
            networks = arr
            Qt.callLater(function() { netList.contentY = y })
        }
        scanning = false
    }

    function connectTo(name, pass) {
        if (connProc.running) return
        connSsid = name
        statusKind = "info"
        statusMsg = "Conectando a " + name + "…"
        statusTimer.stop()
        connProc.command = ["bash", scripts + "wifi-connect.sh", name, pass || ""]
        connProc.running = true
    }

    function connResult(t) {
        var r = t.trim()
        if (r === "OK") {
            statusKind = "ok"
            statusMsg = "Conectado a " + connSsid
            pwdSsid = ""
        } else if (r === "ERR:password") {
            statusKind = "error"
            statusMsg = "Contraseña incorrecta"
            pwdSsid = connSsid
        } else {
            statusKind = "error"
            statusMsg = "No se pudo conectar a " + connSsid
        }
        statusTimer.restart()
        refreshInfo()
        refreshList(false)
    }

    function selectNetwork(net) {
        if (!wifiOn || net.inuse || connProc.running) return
        if (net.secured && !net.saved) {
            statusMsg = ""
            pwdSsid = net.ssid
            return
        }
        connectTo(net.ssid, "")
    }

    function submitPwd() {
        var p = pwdField.text
        if (p === "" || connProc.running) return
        connectTo(pwdSsid, p)
    }

    function disconnectNow() {
        if (dev === "" || connProc.running) return
        Quickshell.execDetached(["nmcli", "device", "disconnect", dev])
        statusKind = "info"
        statusMsg = "Desconectando…"
        statusTimer.restart()
        postTimer.restart()
    }

    function setWifiEnabled(enabled) {
        if (enabled && root.airplaneOn) {
            root.airplaneOn = false
        }
        root.radio = enabled ? "enabled" : "disabled"
        if (!enabled) {
            root.ssid = ""
            root.devState = "disconnected"
            root.pwdSsid = ""
        }
        Quickshell.execDetached(["nmcli", "radio", "wifi", enabled ? "on" : "off"])
        writeSync(enabled, root.airplaneOn)
        postTimer.restart()
    }

    function setAirplane(on) {
        root.airplaneOn = on
        root.radio = on ? "disabled" : "enabled"
        if (on) {
            root.ssid = ""
            root.devState = "unavailable"
            root.pwdSsid = ""
        }
        Quickshell.execDetached(["nmcli", "radio", "all", on ? "off" : "on"])
        writeSync(!on && root.radio === "enabled", on)
        postTimer.restart()
    }

    function setAuto(on) {
        if (conn === "") return
        autoOn = on
        Quickshell.execDetached(["nmcli", "connection", "modify", conn, "connection.autoconnect", on ? "yes" : "no"])
    }

    function lvl3(p) { return p >= 67 ? 3 : (p >= 34 ? 2 : (p > 0 ? 1 : 0)) }
    function lvl4(p) { return p >= 75 ? 4 : (p >= 50 ? 3 : (p >= 25 ? 2 : (p > 0 ? 1 : 0))) }
    function band(f) { return f >= 5900 ? "6 GHz" : (f >= 4900 ? "5 GHz" : "2.4 GHz") }
    function speedText(b) {
        if (b < 1048576) return (b / 1024).toFixed(0) + " KB/s"
        return (b / 1048576).toFixed(1) + " MB/s"
    }

    // ==================================================
    // FONDO (solo wifi.png)
    // ==================================================
    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#1A0B0617"
        border.color: root.cAccent
        border.width: 1.5

        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl("wifi.png")
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: Image.AlignTop
            asynchronous: false
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#1A110A21" }
                GradientStop { position: 0.55; color: "#120B0617" }
                GradientStop { position: 1.0; color: "#380B0617" }
            }
        }
    }

    // ==================================================
    // CONTENIDO
    // ==================================================
    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        // ---------- PANEL IZQUIERDO: estado + interruptor Wi-Fi ----------
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: root.width * 0.30
            Layout.maximumWidth: root.width * 0.34
            radius: 16
            color: root.cCard
            border.color: root.cAccent
            border.width: 1.5
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 5

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    radius: 11
                    color: "#331D1238"
                    border.color: root.wifiOn ? root.cAccent : root.cEdge
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 8

                        Text {
                            text: "Interruptor Wi-Fi"
                            color: root.cText
                            font.pixelSize: 12
                            font.bold: true
                            Layout.fillWidth: true
                        }

                        Toggle {
                            checked: root.wifiOn
                            onColor: root.cAccent
                            onToggled: root.setWifiEnabled(!root.wifiOn)
                        }
                    }
                }

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillHeight: true
                    Layout.minimumHeight: 34
                    Layout.preferredHeight: 74
                    Layout.maximumHeight: 82
                    Layout.preferredWidth: height

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "#3300E5FF"
                        border.color: root.stateColor
                        border.width: 2.5
                    }
                    WifiGlyph {
                        anchors.centerIn: parent
                        width: parent.width * 0.58
                        height: width
                        col: root.stateColor
                        level: root.isConnected ? 3 : 0
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Wi-Fi"
                    color: root.cText
                    font.pixelSize: 19
                    font.bold: true
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6
                    Rectangle {
                        width: 9; height: 9; radius: 4.5
                        color: root.airplaneOn ? root.cPurple : (!root.wifiOn ? "#8A82A8" : (root.isConnected ? root.cGreen : (root.connecting ? root.cWarn : root.cErr)))
                    }
                    Text {
                        text: root.stateText
                        color: root.airplaneOn ? root.cPurple : (!root.wifiOn ? root.cSub : (root.isConnected ? root.cGreen : (root.connecting ? root.cWarn : root.cSub)))
                        font.pixelSize: 13
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    spacing: 8
                    visible: root.isConnected

                    WifiGlyph {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        col: root.cAccent
                        level: root.lvl3(root.signalPct)
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.ssid
                        color: root.cText
                        font.pixelSize: 14
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        Layout.preferredWidth: bandTxt.implicitWidth + 12
                        Layout.preferredHeight: 20
                        radius: 6
                        color: "#3300E5FF"
                        border.color: root.cAccent
                        Text {
                            id: bandTxt
                            anchors.centerIn: parent
                            text: root.band(root.freq)
                            color: root.cAccent
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }
                }

                Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 10
                    opacity: root.isConnected ? 1.0 : 0.45
                    border.color: root.cPurple
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: discMa.containsMouse ? "#664A3AAA" : "#443A2A8A" }
                        GradientStop { position: 1.0; color: discMa.containsMouse ? "#553A2D8A" : "#332A1D6A" }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: root.isConnected ? "✕  Desconectar" : "Sin conexión"
                        color: root.cText
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: discMa
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: root.isConnected && !connProc.running
                        onClicked: root.disconnectNow()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 66
                    radius: 12
                    color: "#33120A26"
                    border.color: root.cEdge
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            SignalBars {
                                level: root.isConnected ? root.lvl4(root.signalPct) : 0
                                col: root.cAccent
                            }
                            Text { text: "Señal"; color: root.cSub; font.pixelSize: 12 }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: root.isConnected ? root.dbmShown + " dBm" : "—"
                                color: root.cText
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 5
                                Text { text: "↓"; color: root.cAccent; font.pixelSize: 18; font.bold: true }
                                ColumnLayout {
                                    spacing: 0
                                    Text { text: "Descarga"; color: root.cSub; font.pixelSize: 10 }
                                    Text { text: root.isConnected ? root.speedText(root.downBps) : "—"; color: root.cText; font.pixelSize: 12; font.bold: true }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 5
                                Text { text: "↑"; color: root.cPurple; font.pixelSize: 18; font.bold: true }
                                ColumnLayout {
                                    spacing: 0
                                    Text { text: "Subida"; color: root.cSub; font.pixelSize: 10 }
                                    Text { text: root.isConnected ? root.speedText(root.upBps) : "—"; color: root.cText; font.pixelSize: 12; font.bold: true }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---------- COLUMNA DERECHA ----------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            spacing: 10

            // ===== Redes disponibles =====
            Rectangle {
                id: listCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                Layout.preferredHeight: 0
                radius: 16
                color: root.cCard
                border.color: root.cPurple
                border.width: 1.5
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        WifiGlyph {
                            Layout.preferredWidth: 22
                            Layout.preferredHeight: 22
                            col: root.cAccent
                            level: 3
                        }
                        Text { text: "Redes Disponibles"; color: root.cText; font.pixelSize: 15; font.bold: true }

                        Text {
                            Layout.fillWidth: true
                            text: root.statusMsg
                            color: root.statusKind === "error" ? root.cErr : (root.statusKind === "ok" ? root.cGreen : root.cSub)
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignRight
                        }

                        Rectangle {
                            Layout.preferredWidth: 108
                            Layout.preferredHeight: 28
                            radius: 9
                            color: refMa.containsMouse ? "#663A2A6A" : "#442E204A"
                            border.color: root.cAccent
                            border.width: 1
                            opacity: root.wifiOn ? 1.0 : 0.45

                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    id: refIcon
                                    text: "⟳"
                                    color: root.cAccent
                                    font.pixelSize: 15
                                    RotationAnimator on rotation {
                                        from: 0; to: 360; duration: 900
                                        loops: Animation.Infinite
                                        running: root.scanning
                                        onRunningChanged: if (!running) refIcon.rotation = 0
                                    }
                                }
                                Text {
                                    text: root.scanning ? "Buscando…" : "Actualizar"
                                    color: root.cText
                                    font.pixelSize: 12
                                }
                            }
                            MouseArea {
                                id: refMa
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: root.wifiOn && !root.scanning
                                onClicked: root.refreshList(true)
                            }
                        }
                    }

                    ListView {
                        id: netList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 0
                        clip: true
                        spacing: 2
                        model: root.wifiOn ? root.networks : []
                        boundsBehavior: Flickable.StopAtBounds
                        flickDeceleration: 4000
                        maximumFlickVelocity: 6000

                        WheelHandler {
                            onWheel: (event) => {
                                var maxY = Math.max(0, netList.contentHeight - netList.height)
                                if (event.angleDelta.y > 0) {
                                    netList.contentY = Math.max(0, netList.contentY - 80)
                                } else {
                                    netList.contentY = Math.min(maxY, netList.contentY + 80)
                                }
                                event.accepted = true
                            }
                        }

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            contentItem: Rectangle {
                                implicitWidth: 6
                                radius: 3
                                color: root.cAccent
                                opacity: 0.9
                            }
                            background: Rectangle {
                                implicitWidth: 6
                                radius: 3
                                color: "#3322173B"
                            }
                        }

                        delegate: Rectangle {
                            id: row
                            readonly property bool cur: modelData.inuse
                            width: netList.width - 14
                            height: 48
                            radius: 12
                            color: cur ? "#4400E5FF" : (rowMa.containsMouse ? "#4422163F" : "transparent")
                            border.color: cur ? root.cAccent : "transparent"
                            border.width: cur ? 1.5 : 0

                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                height: 1
                                color: "#22FFFFFF"
                                visible: !row.cur
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 14
                                spacing: 12

                                WifiGlyph {
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    col: row.cur ? root.cAccent : "#DCD3FF"
                                    level: root.lvl3(modelData.signal)
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.ssid
                                    color: root.cText
                                    font.pixelSize: 15
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: (modelData.saved ? "Guardada · " : "") + root.band(modelData.freq)
                                    color: root.cSub
                                    font.pixelSize: 10
                                }

                                LockGlyph {
                                    visible: modelData.secured && !row.cur
                                    col: root.cSub
                                }
                                SignalBars {
                                    visible: !row.cur
                                    level: root.lvl4(modelData.signal)
                                    col: root.cAccent
                                }
                                Rectangle {
                                    visible: row.cur
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    radius: 11
                                    color: root.cAccent
                                    Text { anchors.centerIn: parent; text: "✓"; color: "#06121F"; font.pixelSize: 13; font.bold: true }
                                }
                            }

                            MouseArea {
                                id: rowMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.selectNetwork(modelData)
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: netList.count === 0
                            text: root.airplaneOn ? "Modo avión activado" : (!root.wifiOn ? "Wi-Fi apagado" : (root.scanning ? "Buscando redes…" : "No se encontraron redes"))
                            color: root.cSub
                            font.pixelSize: 13
                        }
                    }
                }

                // ----- Pedir contraseña -----
                Rectangle {
                    id: pwdOverlay
                    visible: root.pwdSsid !== ""
                    anchors.fill: parent
                    anchors.margins: 6
                    z: 20
                    radius: 14
                    color: "#F2120A24"
                    border.color: root.cAccent
                    border.width: 1.5
                    onVisibleChanged: {
                        if (visible) {
                            pwdField.text = ""
                            root.showPwd = false
                            pwdField.forceActiveFocus()
                        }
                    }

                    MouseArea { anchors.fill: parent }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 40, 360)
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            text: "Contraseña de “" + root.pwdSsid + "”"
                            color: root.cText
                            font.pixelSize: 15
                            font.bold: true
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: pwdField
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                echoMode: root.showPwd ? TextInput.Normal : TextInput.Password
                                placeholderText: "Escribe la contraseña"
                                placeholderTextColor: root.cSub
                                color: root.cText
                                font.pixelSize: 14
                                selectByMouse: true
                                background: Rectangle {
                                    radius: 10
                                    color: "#4422163F"
                                    border.color: pwdField.activeFocus ? root.cAccent : root.cEdge
                                    border.width: 1.2
                                }
                                onAccepted: root.submitPwd()
                                Keys.onEscapePressed: root.pwdSsid = ""
                            }

                            Text {
                                text: root.showPwd ? "Ocultar" : "Mostrar"
                                color: root.cAccent
                                font.pixelSize: 12
                                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.showPwd = !root.showPwd }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.statusKind === "error" ? root.statusMsg : (connProc.running ? "Conectando…" : "")
                            color: root.statusKind === "error" ? root.cErr : root.cSub
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 110
                                Layout.preferredHeight: 32
                                radius: 10
                                color: cancelMa.containsMouse ? "#663A2A6A" : "#442E204A"
                                border.color: root.cEdge
                                Text { anchors.centerIn: parent; text: "Cancelar"; color: root.cText; font.pixelSize: 13 }
                                MouseArea { id: cancelMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.pwdSsid = "" }
                            }
                            Rectangle {
                                Layout.preferredWidth: 110
                                Layout.preferredHeight: 32
                                radius: 10
                                opacity: (pwdField.text !== "" && !connProc.running) ? 1.0 : 0.5
                                color: okMa.containsMouse ? "#807A4BFF" : "#666A3BFF"
                                border.color: root.cAccent
                                Text { anchors.centerIn: parent; text: "Conectar"; color: root.cText; font.pixelSize: 13; font.bold: true }
                                MouseArea { id: okMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.submitPwd() }
                            }
                        }
                    }
                }
            }

            // ===== Opciones avanzadas =====
            Rectangle {
                Layout.fillWidth: true
                Layout.minimumHeight: 84
                Layout.preferredHeight: 84
                Layout.maximumHeight: 84
                radius: 16
                color: root.cCard
                border.color: root.cAccent
                border.width: 1.5
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    RowLayout {
                        spacing: 8
                        Text { text: "⚙"; color: root.cAccent; font.pixelSize: 16 }
                        Text { text: "Opciones Avanzadas"; color: root.cText; font.pixelSize: 14; font.bold: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        // Modo avión
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 10
                            Text { text: "✈"; color: root.cPurple; font.pixelSize: 24 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text { text: "Modo Avión"; color: root.cText; font.pixelSize: 13; font.bold: true }
                                Text {
                                    Layout.fillWidth: true
                                    text: "Desactivar todas las conexiones"
                                    color: root.cSub
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }
                            }
                            Toggle {
                                checked: root.airplaneOn
                                onColor: root.cPurple
                                onToggled: root.setAirplane(!root.airplaneOn)
                            }
                        }

                        Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; Layout.topMargin: 4; Layout.bottomMargin: 4; color: "#44FFFFFF" }

                        // Conexión automática
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 10
                            Text { text: "⟳"; color: root.cAccent; font.pixelSize: 24 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text { text: "Conexión automática"; color: root.cText; font.pixelSize: 13; font.bold: true }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.isConnected ? "Conectar sola a esta red" : "Conéctate a una red primero"
                                    color: root.cSub
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }
                            }
                            Toggle {
                                enabled: root.isConnected
                                checked: root.autoOn
                                onColor: root.cAccent
                                onToggled: root.setAuto(!root.autoOn)
                            }
                        }
                    }
                }
            }
        }
    }
}
