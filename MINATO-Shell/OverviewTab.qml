import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    // ---------- Paleta Neón (Cian / Púrpura / Rosa) ----------
    readonly property color cCard: "#7A120A26"
    readonly property color cCardSoft: "#66180F33"
    readonly property color cEdge: "#7A5B4BFF"
    readonly property color cText: "#F6F4FF"
    readonly property color cSub: "#C6D2FF"
    readonly property color cDim: "#968EC4"
    readonly property color cAccent: "#00E5FF"
    readonly property color cBlue: "#5FB8FF"
    readonly property color cPink: "#E94FC9"
    readonly property color cViolet: "#B84DFF"
    readonly property color cOff: "#2B244A"

    readonly property string syncFile: Quickshell.env("HOME") + "/.cache/minato-net-sync.json"

    // ---------- Estado ----------
    property date now: new Date()
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    readonly property var cells: buildCells(viewYear, viewMonth)
    readonly property var dayNames: ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]

    property int cpu: 0
    property int ram: 0
    property int temp: 0
    property int volume: 50

    property int battery: 100
    property string batteryStatus: "Comprobando..."
    property bool batteryAc: false
    property int storageUsed: 0
    property int storageFree: 0
    property int storagePercent: 0

    property string trackTitle: "Sin reproducción"
    property string trackArtist: ""
    property string trackArt: ""
    property bool isPlaying: false
    property real length: 1
    property real basePos: 0
    property real baseTime: 0
    property real currentTime: 0

    property var st: ({ wifi: true, bt: false, air: false, dnd: false })

    readonly property var toggles: [
        { key: "wifi", label: "Wi-Fi", icon: "ᯤ", tile: "#3300E5FF", ink: "#00E5FF" },
        { key: "bt", label: "Bluetooth", icon: "ᛒ", tile: "#335FB8FF", ink: "#5FB8FF" },
        { key: "air", label: "Modo avión", icon: "✈", tile: "#33B84DFF", ink: "#E0BEFF" },
        { key: "dnd", label: "No molestar", icon: "☾", tile: "#33E94FC9", ink: "#F7A6FF" }
    ]

    readonly property var metrics: [
        { icon: "⚙", label: "CPU", ring: "#00E5FF" },
        { icon: "▤", label: "RAM", ring: "#B84DFF" },
        { icon: "🌡", label: "Temp.", ring: "#E94FC9" }
    ]

    // ---------- Fondo con halo neón ----------
    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0822"
        border.color: root.cAccent
        border.width: 1.2

        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl("fondo.jpg")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#3300E5FF" }
                GradientStop { position: 0.5; color: "#42120A26" }
                GradientStop { position: 1.0; color: "#59B84DFF" }
            }
            opacity: 0.45
        }
    }

    // ---------- Funciones ----------
    function buildCells(y, m) {
        var offset = (new Date(y, m, 1).getDay() + 6) % 7
        var daysInMonth = new Date(y, m + 1, 0).getDate()
        var daysInPrev = new Date(y, m, 0).getDate()
        var t = new Date()
        var thisMonth = t.getFullYear() === y && t.getMonth() === m
        var out = []
        var nextDay = 1
        for (var i = 0; i < 42; i++) {
            var d = i - offset + 1
            if (d < 1) {
                out.push({ d: daysInPrev + d, inMonth: false, today: false })
            } else if (d > daysInMonth) {
                out.push({ d: nextDay++, inMonth: false, today: false })
            } else {
                out.push({ d: d, inMonth: true, today: thisMonth && d === t.getDate() })
            }
        }
        return out
    }

    function monthLabel() {
        var s = Qt.locale("es_ES").monthName(viewMonth)
        return s.charAt(0).toUpperCase() + s.slice(1) + " " + viewYear
    }

    function shiftMonth(delta) {
        var m = viewMonth + delta
        if (m < 0) { viewMonth = 11; viewYear = viewYear - 1 }
        else if (m > 11) { viewMonth = 0; viewYear = viewYear + 1 }
        else viewMonth = m
    }

    function clockHtml() {
        var h = now.getHours()
        var mi = ("0" + now.getMinutes()).slice(-2)
        var hh = ("0" + ((h % 12) || 12)).slice(-2)
        var ap = h >= 12 ? "PM" : "AM"
        return "<span style='font-size:46px;font-weight:bold;color:#F6F4FF'>" + hh +
               "</span><span style='font-size:46px;font-weight:bold;color:#00E5FF'>:" + mi +
               "</span> <span style='font-size:15px;color:#D6A8FF'>" + ap + "</span>"
    }

    function dateLabel() {
        var s = Qt.locale("es_ES").toString(now, "ddd, d 'de' MMM 'de' yyyy")
        return s.charAt(0).toUpperCase() + s.slice(1)
    }

    function fmt(s) {
        var t = Math.max(0, Math.floor(s))
        return Math.floor(t / 60) + ":" + (t % 60 < 10 ? "0" : "") + (t % 60)
    }

    function subtitleOf(key) {
        if (key === "wifi") return st.air ? "Modo avión" : (st.wifi ? "Conectado" : "Desactivado")
        if (key === "bt") return st.bt ? "Activado" : "Desactivado"
        if (key === "air") return st.air ? "Activado" : "Desactivado"
        return st.dnd ? "Activado" : "Desactivado"
    }

    function metricFrac(i) {
        if (i === 0) return cpu / 100
        if (i === 1) return ram / 100
        return Math.min(1, temp / 100)
    }

    function metricVal(i) {
        if (i === 0) return cpu + "%"
        if (i === 1) return ram + "%"
        return temp + "°"
    }


   function applyBattery(raw) {
       var b = /battery=(\d+)/.exec(raw)
       var st = /status=([^\s]+)/.exec(raw)
       var ac = /ac=(\d+)/.exec(raw)

       if (b) root.battery = Math.max(0, Math.min(100, parseInt(b[1])))
       if (ac) root.batteryAc = parseInt(ac[1]) > 0

       if (st) {
           if (st[1] === "Charging") root.batteryStatus = "Cargando"
           else if (st[1] === "Full") root.batteryStatus = "Completa"
           else if (st[1] === "Discharging") root.batteryStatus = "En uso"
           else root.batteryStatus = "Conectada"
       }
   }

   function applyStorage(raw) {
        var values = /(\d+)\s+(\d+)\s+(\d+)/.exec(raw)
        if (values) {
            root.storageUsed = parseInt(values[1])
            root.storageFree = parseInt(values[2])
            root.storagePercent = Math.max(0, Math.min(100, parseInt(values[3])))
        }
    }

   function writeSync(wifiState, airState) {
        var payload = JSON.stringify({
            wifi: !!wifiState,
            air: !!airState,
            updatedAt: Date.now()
        })
        Quickshell.execDetached([
            "bash", "-lc",
            "mkdir -p \"$HOME/.cache\" && printf '%s\\n' '" + payload + "' > '" + root.syncFile + "'"
        ])
    }

    function applySyncFile(raw) {
        var s = raw.trim()
        if (s === "") return
        try {
            var obj = JSON.parse(s)
            var next = Object.assign({}, root.st)
            if (typeof obj.air === "boolean") next.air = obj.air
            if (typeof obj.wifi === "boolean") next.wifi = !next.air && obj.wifi
            root.st = next
        } catch (e) {}
    }

    function setToggle(key, value) {
        var s = Object.assign({}, root.st)
        s[key] = value
        if (key === "air") s.wifi = !value
        if (key === "wifi" && value) s.air = false
        root.st = s

        var cmd = ""
        if (key === "wifi") cmd = "nmcli radio wifi " + (value ? "on" : "off")
        else if (key === "bt") cmd = value ? "bluetoothctl power on" : "bluetoothctl power off"
        else if (key === "air") cmd = value ? "nmcli radio all off" : "nmcli radio all on"
        else cmd = "kwriteconfig6 --file kwinrc --group Notifications --key DoNotDisturb " + (value ? "true" : "false")

        actionProc.command = ["bash", "-lc", cmd + " 2>/dev/null || true"]
        actionProc.running = true

        if (key === "wifi" || key === "air") {
            writeSync(s.wifi && !s.air, s.air)
        }
        stateRefresh.restart()
    }

    function setVolume(percent) {
        var v = Math.max(0, Math.min(100, Math.round(percent)))
        volume = v
        volSetProc.command = ["bash", "-lc", "wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (v / 100).toFixed(2) + " 2>/dev/null || true"]
        volSetProc.running = true
    }

    function control(action) {
        ctrlProc.command = ["bash", "-lc", "playerctl " + action + " 2>/dev/null || true"]
        ctrlProc.running = true
        mediaRefresh.restart()
    }

    function seekTo(sec) {
        basePos = sec
        baseTime = Date.now()
        seekProc.command = ["bash", "-lc", "playerctl position " + sec.toFixed(1) + " 2>/dev/null || true"]
        seekProc.running = true
    }

    function applyMedia(raw) {
        var p = raw.trim().split("@@")
        var playing = (p[0] || "").trim() === "Playing"
        var title = (p[1] || "").trim() || "Sin reproducción"
        var artist = (p[2] || "").trim()
        var art = (p[3] || "").trim()
        var len = parseFloat(p[4])
        var pos = parseFloat(p[5]) || 0
        root.length = len > 0 ? len / 1000000 : 1
        root.trackArt = art
        root.trackArtist = artist
        root.trackTitle = title
        if (playing !== root.isPlaying || Math.abs(pos - root.currentTime) > 1) {
            root.basePos = pos
            root.baseTime = Date.now()
        }
        root.isPlaying = playing
    }

    function applyState(raw) {
        var bt = /bt=(\d+)/.exec(raw)
        var wf = /wf=(\w+)/.exec(raw)
        var s = Object.assign({}, root.st)
        if (bt) s.bt = parseInt(bt[1]) > 0
        if (wf && !s.air) s.wifi = wf[1] === "enabled"
        root.st = s
    }

    // ---------- Temporizadores y Procesos ----------
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: statsProc.running = true }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: mediaProc.running = true }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: { volProc.running = true; if (!syncReadProc.running) syncReadProc.running = true } }
    Timer { interval: 15000; running: true; repeat: true; onTriggered: stateProc.running = true }
    Timer { interval: 10000; running: true; repeat: true; onTriggered: batteryProc.running = true }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: storageProc.running = true }
    Timer { id: mediaRefresh; interval: 300; onTriggered: mediaProc.running = true }
    Timer { id: stateRefresh; interval: 1200; onTriggered: stateProc.running = true }
    Timer {
        interval: 100; running: true; repeat: true
        onTriggered: {
            if (root.isPlaying) root.currentTime = Math.min(root.length, root.basePos + (Date.now() - root.baseTime) / 1000)
            else root.currentTime = root.basePos
        }
    }

    Component.onCompleted: {
        statsProc.running = true
        volProc.running = true
        mediaProc.running = true
        stateProc.running = true
        syncReadProc.running = true
       batteryProc.running = true
       storageProc.running = true
    }

    Process {
        id: statsProc
        command: ["bash", "-lc", "a=$(awk '/^cpu /{print $2+$3+$4+$5+$6+$7+$8, $5}' /proc/stat); sleep 0.4; b=$(awk '/^cpu /{print $2+$3+$4+$5+$6+$7+$8, $5}' /proc/stat); cpu=$(echo $a $b | awk '{t=$3-$1; i=$4-$2; print (t>0 ? int(100*(t-i)/t) : 0)}'); ram=$(free | awk '/Mem:/{print int($3*100/$2)}'); t=$(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1); [ -z \"$t\" ] && t=$(cat /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null | sort -n | tail -1); temp=$(( ${t:-0} / 1000 )); echo cpu=$cpu ram=$ram temp=$temp"]
        stdout: StdioCollector {
            onStreamFinished: {
                var c = /cpu=(\d+)/.exec(text)
                var r = /ram=(\d+)/.exec(text)
                var t = /temp=(\d+)/.exec(text)
                if (c) root.cpu = parseInt(c[1])
                if (r) root.ram = parseInt(r[1])
                if (t) root.temp = parseInt(t[1])
            }
        }
    }
   Process {
       id: batteryProc
       command: ["bash", "-lc", "b=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo 0); s=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null || echo Unknown); a=$(cat /sys/class/power_supply/ADP1/online 2>/dev/null || echo 0); echo battery=$b status=$s ac=$a"]
       stdout: StdioCollector { onStreamFinished: root.applyBattery(text) }
   }

   Process {
       id: storageProc
       command: ["bash", "-lc", "df -BG --output=used,avail,pcent / 2>/dev/null | tail -n 1 | tr -d 'G%'"]
       stdout: StdioCollector { onStreamFinished: root.applyStorage(text) }
   }

    Process { id: volProc; command: ["bash", "-lc", "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{print int($2*100)}'"]; stdout: StdioCollector { onStreamFinished: { var v = parseInt(text.trim()); if (!isNaN(v)) root.volume = v } } }
    Process { id: mediaProc; command: ["bash", "-lc", "echo \"$(playerctl metadata --format '{{status}}@@{{title}}@@{{artist}}@@{{mpris:artUrl}}@@{{mpris:length}}' 2>/dev/null)@@$(playerctl position 2>/dev/null)\""]; stdout: StdioCollector { onStreamFinished: root.applyMedia(text) } }
    Process { id: stateProc; command: ["bash", "-lc", "bt=$(bluetoothctl show 2>/dev/null | grep -c 'Powered: yes'); wf=$(nmcli -t radio wifi 2>/dev/null); echo \"bt=$bt wf=$wf\""]; stdout: StdioCollector { onStreamFinished: root.applyState(text) } }
    Process { id: syncReadProc; command: ["bash", "-lc", "cat '" + root.syncFile + "' 2>/dev/null || true"]; stdout: StdioCollector { onStreamFinished: root.applySyncFile(text) } }
    Process { id: volSetProc }
    Process { id: ctrlProc }
    Process { id: seekProc }
    Process { id: actionProc }

    // ==================================================
    // LAYOUT DE 3 COLUMNAS NEÓN
    // ==================================================
    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 14

        // ----- COLUMNA IZQUIERDA: Reloj + Volumen + Sistema -----
        ColumnLayout {
            Layout.preferredWidth: Math.max(230, Math.min(285, root.width * 0.27))
            Layout.fillHeight: true
            spacing: 12

            // 1. Reloj
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 195
                radius: 18
                clip: true
                color: root.cCard
                border.color: root.cAccent
                border.width: 1.5

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.color: root.cViolet
                    border.width: 1
                    opacity: 0.35
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Text { anchors.horizontalCenter: parent.horizontalCenter; textFormat: Text.RichText; text: root.clockHtml() }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.dateLabel(); color: root.cSub; font.pixelSize: 13 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "— MINATO NEON —"; color: root.cAccent; font.pixelSize: 10; font.letterSpacing: 3 }
                }
            }

            // 2. Volumen
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 68
                radius: 18
                color: root.cCard
                border.color: root.cViolet
                border.width: 1.3

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    anchors.topMargin: 10
                    anchors.bottomMargin: 10
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "🔊"; font.pixelSize: 14; color: root.cAccent }
                        Text { text: "Volumen"; color: root.cText; font.pixelSize: 13; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Text { text: root.volume + "%"; color: root.cAccent; font.pixelSize: 12; font.bold: true }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 6; radius: 3; color: root.cOff
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * Math.min(1, root.volume / 100)
                            height: 6; radius: 3
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: root.cAccent }
                                GradientStop { position: 0.55; color: root.cViolet }
                                GradientStop { position: 1.0; color: root.cPink }
                            }
                        }
                        Rectangle {
                            x: Math.max(0, Math.min(parent.width - 14, parent.width * root.volume / 100 - 7))
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14; height: 14; radius: 7; color: "#FFFFFF"
                            border.color: root.cAccent; border.width: 2
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (mouse) => root.setVolume((mouse.x / width) * 100)
                            onPositionChanged: (mouse) => { if (pressed) root.setVolume((mouse.x / width) * 100) }
                        }
                    }
                }
            }

            // 3. Sistema
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 102
                radius: 18
                color: root.cCard
                border.color: root.cAccent
                border.width: 1.3

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Repeater {
                        model: 3
                        delegate: Item {
                            required property int index
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Canvas {
                                id: mCanvas
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: -5
                                width: Math.min(parent.width, parent.height - 14) * 0.85
                                height: width
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    var cx = width / 2, cy = height / 2, r = Math.max(8, width / 2 - 4)
                                    ctx.lineWidth = 4.5; ctx.lineCap = "round"
                                    ctx.strokeStyle = "#2E2A4D"
                                    ctx.beginPath(); ctx.arc(cx, cy, r, 0, 2 * Math.PI); ctx.stroke()
                                    ctx.strokeStyle = root.metrics[index].ring
                                    ctx.beginPath()
                                    ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * root.metricFrac(index))
                                    ctx.stroke()
                                }
                                onWidthChanged: requestPaint()
                                Component.onCompleted: requestPaint()
                                Connections {
                                    target: root
                                    function onCpuChanged() { mCanvas.requestPaint() }
                                    function onRamChanged() { mCanvas.requestPaint() }
                                    function onTempChanged() { mCanvas.requestPaint() }
                                }
                            }
                            Column {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: -5
                                spacing: 0
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.metrics[index].icon; color: root.metrics[index].ring; font.pixelSize: 10 }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.metricVal(index); color: root.cText; font.pixelSize: 12; font.bold: true }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                text: root.metrics[index].label
                                color: root.cSub
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }

        // Tarjeta de batería
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 76
            radius: 18
            color: root.cCard
            border.color: root.cPink
            border.width: 1.3

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "ϟ"; color: root.cPink; font.pixelSize: 17 }
                    Text { text: "Batería"; color: root.cText; font.pixelSize: 12; font.bold: true }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.battery + "%"
                        color: root.cAccent
                        font.pixelSize: 14
                        font.bold: true
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        height: 7
                        radius: 4
                        color: root.cOff

                        Rectangle {
                            width: parent.width * root.battery / 100
                            height: parent.height
                            radius: 4
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: root.cPink }
                                GradientStop { position: 1.0; color: root.cAccent }
                            }
                        }
                    }

                    Text {
                        text: root.batteryAc ? "⚡" : ""
                        color: root.cAccent
                        font.pixelSize: 12
                    }
                }

                Text {
                    text: root.batteryAc ? "Conectada a corriente" : root.batteryStatus
                    color: root.cSub
                    font.pixelSize: 10
                }
            }
        }

        // ----- COLUMNA CENTRAL: Clima + Calendario -----
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 270
            spacing: 12

            // 4. Clima
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 112
                Layout.maximumHeight: 118
                radius: 18
                clip: true
                border.color: root.cAccent
                border.width: 1.3
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#A62A1F5E" }
                    GradientStop { position: 1.0; color: "#A615102E" }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    spacing: 14

                    Text { text: "🌙"; font.pixelSize: 34 }
                    ColumnLayout {
                        spacing: 1
                        Text { text: "24°C"; color: root.cText; font.pixelSize: 28; font.bold: true }
                        Text { text: "Despejado"; color: root.cAccent; font.pixelSize: 13 }
                        Text { text: "Nobol, EC"; color: root.cDim; font.pixelSize: 11 }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        width: 1
                        Layout.fillHeight: true
                        Layout.topMargin: 14
                        Layout.bottomMargin: 14
                        color: "#4800E5FF"
                    }
                    RowLayout {
                        spacing: 14
                        Repeater {
                            model: [
                                { d: "Vie", i: "☀", t: "26°" },
                                { d: "Sáb", i: "☀", t: "27°" },
                                { d: "Dom", i: "☁", t: "28°" }
                            ]
                            delegate: Column {
                                required property var modelData
                                spacing: 3
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.d; color: root.cSub; font.pixelSize: 11 }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.i; color: "#FFD166"; font.pixelSize: 18 }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; color: root.cText; font.pixelSize: 11 }
                            }
                        }
                    }
                }
            }

           // 5. Almacenamiento
           Rectangle {
               Layout.fillWidth: true
               Layout.preferredHeight: 76
               radius: 18
               color: root.cCard
               border.color: root.cViolet
               border.width: 1.3

               ColumnLayout {
                   anchors.fill: parent
                   anchors.margins: 12
                   spacing: 6

                   RowLayout {
                       Layout.fillWidth: true
                       Text { text: "▣"; color: root.cViolet; font.pixelSize: 15 }
                       Text { text: "Almacenamiento"; color: root.cText; font.pixelSize: 12; font.bold: true }
                       Item { Layout.fillWidth: true }
                       Text {
                           text: root.storagePercent + "%"
                           color: root.cAccent
                           font.pixelSize: 13
                           font.bold: true
                       }
                   }

                   Rectangle {
                       Layout.fillWidth: true
                       height: 7
                       radius: 4
                       color: root.cOff

                       Rectangle {
                           width: parent.width * root.storagePercent / 100
                           height: parent.height
                           radius: 4
                           gradient: Gradient {
                               orientation: Gradient.Horizontal
                               GradientStop { position: 0.0; color: root.cAccent }
                               GradientStop { position: 1.0; color: root.cViolet }
                           }
                       }
                   }

                   Text {
                       text: root.storageUsed + " GB usados  ·  " + root.storageFree + " GB libres"
                       color: root.cSub
                       font.pixelSize: 10
                   }
               }
           }

            // 5. Calendario
            Rectangle {
                id: calCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 18
                clip: true
                color: root.cCard
                border.color: root.cViolet
                border.width: 1.5

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    anchors.topMargin: 12
                    anchors.bottomMargin: 12
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        Rectangle {
                            width: 26; height: 26; radius: 8
                            color: prevCalMa.containsMouse ? "#3300E5FF" : "transparent"
                            border.color: prevCalMa.containsMouse ? root.cAccent : "transparent"
                            Text { anchors.centerIn: parent; text: "‹"; color: root.cAccent; font.pixelSize: 20 }
                            MouseArea { id: prevCalMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.shiftMonth(-1) }
                        }
                        Item { Layout.fillWidth: true }
                        Text { text: "🗓 " + root.monthLabel(); color: root.cText; font.pixelSize: 15; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 26; height: 26; radius: 8
                            color: nextCalMa.containsMouse ? "#3300E5FF" : "transparent"
                            border.color: nextCalMa.containsMouse ? root.cAccent : "transparent"
                            Text { anchors.centerIn: parent; text: "›"; color: root.cAccent; font.pixelSize: 20 }
                            MouseArea { id: nextCalMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.shiftMonth(1) }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 20
                        spacing: 0
                        Repeater {
                            model: root.dayNames
                            Text {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                color: root.cAccent
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }
                    }

                    GridLayout {
                        id: calGrid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 7
                        rows: 6
                        rowSpacing: 4
                        columnSpacing: 4

                        Repeater {
                            model: root.cells
                            Item {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: 1

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width, parent.height) - 2
                                    height: width
                                    radius: width / 2
                                    visible: modelData.today
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: root.cViolet }
                                        GradientStop { position: 1.0; color: root.cAccent }
                                    }
                                    border.color: "#FFFFFF"
                                    border.width: 1.2
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.d
                                    color: modelData.today ? "#FFFFFF" : (modelData.inMonth ? root.cText : "#7A73A6")
                                    opacity: modelData.inMonth ? 1.0 : 0.72
                                    font.pixelSize: 13
                                    font.bold: modelData.today
                                }
                            }
                        }
                    }
                }
            }
        }

        // ----- COLUMNA DERECHA: Reproductor + Toggles -----
        ColumnLayout {
            Layout.preferredWidth: Math.max(230, Math.min(285, root.width * 0.27))
            Layout.fillHeight: true
            spacing: 12

            // 6. Reproductor
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 166
                radius: 18
                clip: true
                color: root.cCard
                border.color: root.cViolet
                border.width: 1.3

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 52; height: 52; radius: 10; clip: true
                            color: "#261838"
                            border.color: root.cAccent; border.width: 1.2
                            Image {
                                anchors.fill: parent
                                source: root.trackArt
                                fillMode: Image.PreserveAspectCrop
                                visible: root.trackArt !== ""
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "♪"
                                color: root.cAccent
                                font.pixelSize: 22
                                visible: root.trackArt === ""
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: root.trackTitle; color: root.cText; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: root.trackArtist || "Sin artista"; color: root.cSub; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: root.cOff }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * Math.min(1, root.currentTime / root.length)
                            height: 4; radius: 2
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: root.cAccent }
                                GradientStop { position: 1.0; color: root.cViolet }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (mouse) => root.seekTo(Math.max(0, Math.min(1, mouse.x / width)) * root.length)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: root.fmt(root.currentTime); color: root.cDim; font.pixelSize: 10 }
                        Item { Layout.fillWidth: true }
                        Text { text: root.fmt(root.length); color: root.cDim; font.pixelSize: 10 }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 18
                        Text {
                            text: "⏮"
                            color: root.cAccent; font.pixelSize: 18
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.control("previous") }
                        }
                        Rectangle {
                            width: 36; height: 36; radius: 18
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: root.cViolet }
                                GradientStop { position: 1.0; color: root.cAccent }
                            }
                            Text { anchors.centerIn: parent; text: root.isPlaying ? "⏸" : "▶"; color: "#FFFFFF"; font.pixelSize: 16 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.control("play-pause") }
                        }
                        Text {
                            text: "⏭"
                            color: root.cAccent; font.pixelSize: 18
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.control("next") }
                        }
                    }
                }
            }

            // 7. Toggles
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 18
                color: root.cCard
                border.color: root.cAccent
                border.width: 1.3

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    Repeater {
                        model: root.toggles
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 9
                                color: modelData.tile
                                border.color: root.st[modelData.key] ? modelData.ink : "#4C3B7A"
                                border.width: root.st[modelData.key] ? 1.3 : 1
                                Text { anchors.centerIn: parent; text: modelData.icon; color: modelData.ink; font.pixelSize: 16; font.bold: true }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text { text: modelData.label; color: root.cText; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true }
                                Text { text: root.subtitleOf(modelData.key); color: root.st[modelData.key] ? root.cAccent : root.cDim; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                            }
                            Rectangle {
                                Layout.preferredWidth: 40; Layout.preferredHeight: 22; radius: 11
                                color: root.st[modelData.key] ? root.cViolet : root.cOff
                                border.color: root.st[modelData.key] ? root.cAccent : "#554D7A"
                                border.width: 1.2
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Rectangle {
                                    y: 2
                                    x: root.st[modelData.key] ? parent.width - 20 : 2
                                    width: 18; height: 18; radius: 9
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 150 } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setToggle(modelData.key, !root.st[modelData.key])
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
