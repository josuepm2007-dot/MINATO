import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    implicitWidth: 824
    implicitHeight: 344

    // ---------- Paleta Neón Nocturno ----------
    readonly property color cBg: "#0B0617"
    readonly property color cCard: "#C8120A26"
    readonly property color cEdgeCyan: "#00E5FF"
    readonly property color cEdgePurple: "#B84DFF"
    readonly property color cText: "#FFFFFF"
    readonly property color cSub: "#C8BAFF"
    readonly property color cDim: "#8F86B8"
    readonly property color cAccent: "#00E5FF"
    readonly property color cPurple: "#B84DFF"
    readonly property color cPink: "#E94FC9"
    readonly property color cViolet: "#7B6CFF"
    readonly property color cOff: "#22173B"

    // ---------- Estado ----------
    property date now: new Date()
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    readonly property var cells: buildCells(viewYear, viewMonth)
    readonly property var dayNames: ["Lu", "Ma", "Mi", "Ju", "Vi", "Sá", "Do"]

    property int cpu: 0
    property int ram: 0
    property int temp: 0
    property int volume: 50

    property int batteryPercent: 0
    property string batteryStatus: "Unknown"
    property bool batteryOnline: false

    property string storageUsed: "—"
    property string storageAvail: "—"
    property int storagePercent: 0

    property string trackTitle: "Sin reproducción"
    property string trackArtist: ""
    property string trackArt: ""
    property bool isPlaying: false
    property real length: 1
    property real basePos: 0
    property real baseTime: 0
    property real currentTime: 0
    readonly property bool hasMedia: trackTitle !== "Sin reproducción"

    property var st: ({ wifi: false, bt: false, air: false, dnd: false })
    property string wifiName: ""

    readonly property var toggles: [
        { key: "wifi", label: "Wi-Fi", icon: "≋", tile: "#3800E5FF", ink: "#00E5FF" },
        { key: "bt", label: "Bluetooth", icon: "ᛒ", tile: "#38B84DFF", ink: "#B84DFF" },
        { key: "air", label: "Modo avión", icon: "✈", tile: "#3800E5FF", ink: "#7CEEFF" },
        { key: "dnd", label: "No molestar", icon: "☾", tile: "#38B84DFF", ink: "#D38BFF" }
    ]

    readonly property var metrics: [
        { icon: "⚙", label: "CPU", ring: "#00E5FF" },
        { icon: "▤", label: "RAM", ring: "#B84DFF" },
        { icon: "🌡", label: "Temp.", ring: "#00E5FF" }
    ]

    // ---------- Fondo ----------
    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: root.cBg
        border.color: root.cEdgeCyan
        border.width: 1.5

        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl("../../assets/backgrounds/fondo.jpg")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: 0.45
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#88160B36" }
                GradientStop { position: 1.0; color: "#D90B0617" }
            }
        }
    }

    // ---------- Funciones ----------
    function buildCells(y, m) {
        var offset = (new Date(y, m, 1).getDay() + 6) % 7
        var days = new Date(y, m + 1, 0).getDate()
        var t = new Date()
        var thisMonth = t.getFullYear() === y && t.getMonth() === m
        var out = []
        for (var i = 0; i < 42; i++) {
            var d = i - offset + 1
            if (d < 1 || d > days) out.push({ d: 0, today: false })
            else out.push({ d: d, today: thisMonth && d === t.getDate() })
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
        return "<span style='font-size:40px;font-weight:bold;color:#FFFFFF'>" + hh +
               "</span><span style='font-size:40px;font-weight:bold;color:#00E5FF'>:" + mi +
               "</span> <span style='font-size:14px;color:#B84DFF;font-weight:bold'>" + ap + "</span>"
    }

    function dateLabel() {
        var s = Qt.locale("es_ES").toString(now, "ddd, d 'de' MMM 'de' yyyy")
        return s.charAt(0).toUpperCase() + s.slice(1)
    }

    function fmt(s) {
        var t = Math.max(0, Math.floor(s))
        var m = Math.floor(t / 60)
        var r = t % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }

    function subtitleOf(key) {
        if (key === "wifi") return st.wifi ? "Conectado" : "Desactivado"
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

    function setToggle(key, value) {
        var s = Object.assign({}, root.st)
        s[key] = value
        if (key === "air") s.wifi = !value
        root.st = s

        var cmd = ""
        if (key === "wifi") cmd = "nmcli radio wifi " + (value ? "on" : "off")
        else if (key === "bt") cmd = value ? "bluetoothctl power on" : "bluetoothctl power off"
        else if (key === "air") cmd = value ? "nmcli radio all off" : "nmcli radio all on"
        else cmd = "kwriteconfig6 --file kwinrc --group Notifications --key DoNotDisturb " + (value ? "true" : "false")

        actionProc.command = ["bash", "-lc", cmd + " 2>/dev/null || true"]
        actionProc.running = true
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
        var ss = /ssid=(.*)/.exec(raw)
        var s = Object.assign({}, root.st)
        if (bt) s.bt = parseInt(bt[1]) > 0
        if (wf) s.wifi = wf[1] === "enabled"
        root.st = s
        root.wifiName = ss ? ss[1].trim() : ""
    }

    // ---------- Temporizadores ----------
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: statsProc.running = true }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: mediaProc.running = true }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: volProc.running = true }
    Timer { interval: 15000; running: true; repeat: true; onTriggered: stateProc.running = true }
    Timer { id: mediaRefresh; interval: 300; onTriggered: mediaProc.running = true }
    Timer { id: stateRefresh; interval: 1200; onTriggered: stateProc.running = true }
    Timer { interval: 15000; running: true; repeat: true; onTriggered: batteryProc.running = true }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: storageProc.running = true }
    Timer {
        interval: 100; running: true; repeat: true
        onTriggered: {
            if (root.isPlaying)
                root.currentTime = Math.min(root.length, root.basePos + (Date.now() - root.baseTime) / 1000)
            else
                root.currentTime = root.basePos
        }
    }

    Component.onCompleted: {
    statsProc.running = true
    volProc.running = true
    mediaProc.running = true
    stateProc.running = true
    batteryProc.running = true
    storageProc.running = true
    }

    // ---------- Procesos ----------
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
        id: volProc
        command: ["bash", "-lc", "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{print int($2*100)}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseInt(text.trim())
                if (!isNaN(v)) root.volume = v
            }
        }
    }
    Process { id: volSetProc }
    Process {
        id: mediaProc
        command: ["bash", "-lc", "echo \"$(playerctl metadata --format '{{status}}@@{{title}}@@{{artist}}@@{{mpris:artUrl}}@@{{mpris:length}}' 2>/dev/null)@@$(playerctl position 2>/dev/null)\""]
        stdout: StdioCollector { onStreamFinished: root.applyMedia(text) }
    }
    Process {
        id: stateProc
        command: ["bash", "-lc", "bt=$(bluetoothctl show 2>/dev/null | grep -c 'Powered: yes'); wf=$(nmcli -t radio wifi 2>/dev/null); ssid=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes' | cut -d: -f2 | head -1); echo \"bt=$bt wf=$wf ssid=$ssid\""]
        stdout: StdioCollector { onStreamFinished: root.applyState(text) }
    }
    Process { id: ctrlProc }
    Process { id: seekProc }
    Process {
        id: batteryProc
        command: ["bash", "-lc", "echo capacity=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null); echo status=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null); echo online=$(cat /sys/class/power_supply/ADP1/online 2>/dev/null)"]
        stdout: StdioCollector {
            onStreamFinished: {
                var c = /capacity=(\d+)/.exec(text)
                var st = /status=([^\n]+)/.exec(text)
                var on = /online=(\d+)/.exec(text)
                if (c) root.batteryPercent = Math.max(0, Math.min(100, parseInt(c[1])))
                if (st) root.batteryStatus = st[1].trim()
                if (on) root.batteryOnline = parseInt(on[1]) === 1
            }
        }
    }

    Process {
        id: storageProc
        command: ["bash", "-lc", "df -hP / | awk 'NR==2 {print $3 \"|\" $4 \"|\" $5}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                var p = text.trim().split("|")
                if (p.length === 3) {
                    root.storageUsed = p[0]
                    root.storageAvail = p[1]
                    root.storagePercent = parseInt(p[2]) || 0
                }
            }
        }
    }

    Process { id: actionProc }

    // ================= COLUMNA A (x 0 - 250) =================

    Rectangle {
        x: 0; y: 0
        width: 250; height: 142
        radius: 18
        clip: true
        color: root.cCard
        border.color: root.cEdgeCyan
        border.width: 1.5

        Text {
            x: 0; y: 18
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.RichText
            text: root.clockHtml()
            color: root.cText
        }
        Text {
            x: 0; y: 78
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.dateLabel()
            color: root.cSub
            font.pixelSize: 11
        }
        Text {
            x: 0; y: 112
            width: 140
            horizontalAlignment: Text.AlignHCenter
            text: "— MINATO —"
            color: root.cAccent
            font.pixelSize: 9
            font.letterSpacing: 3
            font.bold: true
        }
    }

    Rectangle {
        x: 0; y: 150
        width: 250; height: 44
        radius: 18
        color: root.cCard
        border.color: root.cEdgePurple
        border.width: 1.5

        Text { x: 14; y: 6; text: "🔊"; font.pixelSize: 11 }
        Text { x: 36; y: 7; text: "Volumen"; color: root.cText; font.pixelSize: 11; font.bold: true }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 7
            text: root.volume + "%"
            color: root.cAccent
            font.pixelSize: 11
            font.bold: true
        }
        Item {
            id: volSlider
            x: 14; y: 24
            width: parent.width - 28; height: 12

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 5; radius: 3
                color: root.cOff
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * Math.min(1, root.volume / 100)
                height: 5; radius: 3
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: root.cAccent }
                    GradientStop { position: 1.0; color: root.cPurple }
                }
            }
            Rectangle {
                x: Math.max(0, Math.min(volSlider.width - 10, volSlider.width * root.volume / 100 - 5))
                anchors.verticalCenter: parent.verticalCenter
                width: 10; height: 10; radius: 5
                color: "#FFFFFF"
                border.color: root.cAccent
                border.width: 2
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                onPressed: (mouse) => root.setVolume((mouse.x - 6) / volSlider.width * 100)
                onPositionChanged: (mouse) => { if (pressed) root.setVolume((mouse.x - 6) / volSlider.width * 100) }
            }
        }
    }

    Rectangle {
        x: 0; y: 202
        width: 250; height: 72
        radius: 18
        color: root.cCard
        border.color: root.cEdgeCyan
        border.width: 1.5

        Repeater {
            model: 3
            delegate: Item {
                required property int index
                readonly property real frac: root.metricFrac(index)
                readonly property string val: root.metricVal(index)
                readonly property string icon: root.metrics[index].icon
                readonly property string lbl: root.metrics[index].label
                readonly property string ringColor: root.metrics[index].ring

                x: 10 + index * 80
                y: 2
                width: 70; height: 68

                Canvas {
                    id: ring
                    x: 11; y: 0
                    width: 48; height: 48
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var cx = width / 2, cy = height / 2, r = width / 2 - 4
                        ctx.lineWidth = 4
                        ctx.lineCap = "round"
                        ctx.strokeStyle = "#22173B"
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                        ctx.stroke()
                        ctx.strokeStyle = ringColor
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.max(0, Math.min(1, frac)))
                        ctx.stroke()
                    }
                    onWidthChanged: requestPaint()
                    Component.onCompleted: requestPaint()
                }
                Text {
                    x: 0; y: 5
                    width: 70
                    horizontalAlignment: Text.AlignHCenter
                    text: icon
                    color: ringColor
                    font.pixelSize: 10
                }
                Text {
                    x: 7; y: 16
                    width: 56
                    horizontalAlignment: Text.AlignHCenter
                    text: val
                    color: root.cText
                    font.pixelSize: 11
                    font.bold: true
                }
                Text {
                    x: 0; y: 52
                    width: 70
                    horizontalAlignment: Text.AlignHCenter
                    text: lbl
                    color: root.cSub
                    font.pixelSize: 9
                }
            }
        }
    }

    // ================= BATERÍA =================
    Rectangle {
        x: 0; y: 282
        width: 250; height: 62
        radius: 18
        color: root.cCard
        border.color: root.cEdgePurple
        border.width: 1.5

        Text {
            x: 14; y: 7
            text: "▰  Batería"
            color: root.cText
            font.pixelSize: 11
            font.bold: true
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 7
            text: root.batteryPercent + "%"
            color: root.cAccent
            font.pixelSize: 12
            font.bold: true
        }
        Rectangle {
            x: 14; y: 28
            width: parent.width - 28; height: 6
            radius: 3
            color: root.cOff
            Rectangle {
                width: parent.width * root.batteryPercent / 100
                height: parent.height
                radius: 3
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.cAccent }
                    GradientStop { position: 1.0; color: root.cPurple }
                }
            }
        }
        Text {
            x: 14; y: 43
            text: root.batteryStatus === "Charging" ? "Cargando" :
                  root.batteryStatus === "Full" ? "Carga completa" :
                  root.batteryStatus === "Discharging" ? "En uso" :
                  root.batteryStatus === "Not charging" ? "Sin cargar" : "Estado no disponible"
            color: root.cSub
            font.pixelSize: 9
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 43
            text: root.batteryOnline ? "AC conectado" : "Batería"
            color: root.cDim
            font.pixelSize: 9
        }
    }

    // ================= COLUMNA B (x 260 - 560) =================

    Rectangle {
        x: 260; y: 0
        width: 300; height: 100
        radius: 18
        clip: true
        border.color: root.cEdgePurple
        border.width: 1.5
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#D92A1263" }
            GradientStop { position: 1.0; color: "#D9110A24" }
        }

        Text { x: 14; y: 30; text: "🌙"; font.pixelSize: 32 }
        Text { x: 66; y: 18; text: "24°C"; color: root.cText; font.pixelSize: 26; font.bold: true }
        Text { x: 66; y: 52; text: "Despejado"; color: root.cAccent; font.pixelSize: 11; font.bold: true }
        Text { x: 66; y: 70; text: "Nobol, EC"; color: root.cSub; font.pixelSize: 10 }

        Rectangle { x: 190; y: 18; width: 1.5; height: 76; color: "#6600E5FF" }

        Repeater {
            model: [
                { d: "Vie", i: "☀", t: "26°/20°" },
                { d: "Sáb", i: "☀", t: "27°/21°" },
                { d: "Dom", i: "☁", t: "28°/22°" }
            ]
            delegate: Column {
                required property var modelData
                required property int index
                x: 198 + index * 34
                y: 20
                width: 32
                spacing: 4
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.d
                    color: root.cSub
                    font.pixelSize: 9
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.i
                    color: "#FFD166"
                    font.pixelSize: 16
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.t
                    color: root.cText
                    font.pixelSize: 7
                }
            }
        }
    }

    // ================= ALMACENAMIENTO =================
    Rectangle {
        x: 260; y: 108
        width: 300; height: 52
        radius: 18
        color: root.cCard
        border.color: root.cEdgePurple
        border.width: 1.5

        Text {
            x: 14; y: 7
            text: "▤  Almacenamiento"
            color: root.cText
            font.pixelSize: 10
            font.bold: true
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 7
            text: root.storagePercent + "%"
            color: root.cAccent
            font.pixelSize: 10
            font.bold: true
        }
        Text {
            x: 14; y: 25
            text: "Usado " + root.storageUsed + "   ·   Libre " + root.storageAvail
            color: root.cSub
            font.pixelSize: 9
        }
        Rectangle {
            x: 14; y: 42
            width: parent.width - 28; height: 4
            radius: 2
            color: root.cOff
            Rectangle {
                width: parent.width * Math.max(0, Math.min(100, root.storagePercent)) / 100
                height: parent.height
                radius: 2
                color: root.cPurple
            }
        }
    }


    Rectangle {
        x: 260; y: 168
        width: 300; height: 176
        radius: 18
        color: root.cCard
        border.color: root.cEdgeCyan
        border.width: 1.5

        Text {
            x: 14; y: 8
            text: "‹"
            color: root.cAccent
            font.pixelSize: 20
            font.bold: true
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.shiftMonth(-1) }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 14
            text: root.monthLabel()
            color: root.cText
            font.pixelSize: 12
            font.bold: true
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 8
            text: "›"
            color: root.cAccent
            font.pixelSize: 20
            font.bold: true
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.shiftMonth(1) }
        }

        Row {
            x: 10; y: 34
            Repeater {
                model: root.dayNames
                Text {
                    required property string modelData
                    width: 40
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: root.cDim
                    font.pixelSize: 10
                }
            }
        }

        Grid {
            x: 10; y: 54
            columns: 7
            Repeater {
                model: root.cells
                Item {
                    required property var modelData
                    width: 40; height: 19
                    Rectangle {
                        anchors.centerIn: parent
                        width: 18; height: 18; radius: 9
                        visible: modelData.today
                        color: root.cPurple
                        border.color: root.cAccent
                        border.width: 1.5
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.d > 0 ? modelData.d : ""
                        color: modelData.today ? "#FFFFFF" : root.cSub
                        font.pixelSize: 11
                        font.bold: modelData.today
                    }
                }
            }
        }
    }

    // ================= COLUMNA C (x 570 - 824) =================

    Rectangle {
        x: 570; y: 0
        width: 254; height: 130
        radius: 18
        clip: true
        color: root.cCard
        border.color: root.cEdgePurple
        border.width: 1.5

        Rectangle {
            x: 12; y: 12
            width: 60; height: 60; radius: 10
            clip: true
            color: "#1B1233"
            border.color: root.cAccent
            border.width: 1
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
        Text {
            x: 84; y: 14
            width: 158
            text: root.trackTitle
            color: root.cText
            font.pixelSize: 12
            font.bold: true
            elide: Text.ElideRight
        }
        Text {
            x: 84; y: 34
            width: 158
            text: root.trackArtist || "Artista desconocido"
            color: root.cSub
            font.pixelSize: 10
            elide: Text.ElideRight
        }
        Text {
            x: 84; y: 50
            text: root.isPlaying ? "Reproduciendo" : "En pausa"
            color: root.isPlaying ? root.cAccent : root.cDim
            font.pixelSize: 9
            font.bold: root.isPlaying
        }

        Item {
            id: progBox
            x: 12; y: 80
            width: 230; height: 12

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 4; radius: 2
                color: root.cOff
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * Math.min(1, root.currentTime / root.length)
                height: 4; radius: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: root.cAccent }
                    GradientStop { position: 1.0; color: root.cPurple }
                }
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                onClicked: (mouse) => root.seekTo(Math.max(0, Math.min(1, (mouse.x - 6) / progBox.width)) * root.length)
            }
        }
        Text {
            x: 12; y: 94
            text: root.fmt(root.currentTime)
            color: root.cDim
            font.pixelSize: 9
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 94
            text: root.fmt(root.length)
            color: root.cDim
            font.pixelSize: 9
        }

        Text {
            x: 70; y: 98
            width: 26
            horizontalAlignment: Text.AlignHCenter
            text: "⏮"
            color: root.cText
            font.pixelSize: 16
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.control("previous") }
        }
        Rectangle {
            x: 113; y: 94
            width: 28; height: 28; radius: 14
            border.color: root.cAccent
            border.width: 1.5
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.cPurple }
                GradientStop { position: 1.0; color: "#5E17B8" }
            }
            Row {
                anchors.centerIn: parent
                spacing: 3
                visible: root.isPlaying
                Rectangle { width: 3; height: 10; radius: 1; color: "#FFFFFF" }
                Rectangle { width: 3; height: 10; radius: 1; color: "#FFFFFF" }
            }
            Text {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 1
                text: "▶"
                color: "#FFFFFF"
                font.pixelSize: 11
                visible: !root.isPlaying
            }
            MouseArea { anchors.fill: parent; onClicked: root.control("play-pause") }
        }
        Text {
            x: 158; y: 98
            width: 26
            horizontalAlignment: Text.AlignHCenter
            text: "⏭"
            color: root.cText
            font.pixelSize: 16
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.control("next") }
        }
    }

    Rectangle {
        x: 570; y: 140
        width: 254; height: 204
        radius: 18
        color: root.cCard
        border.color: root.cEdgeCyan
        border.width: 1.5

        Column {
            x: 10; y: 6
            width: parent.width - 20

            Repeater {
                model: root.toggles
                Item {
                    required property var modelData
                    width: parent.width; height: 48

                    Rectangle {
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34; height: 34; radius: 10
                        color: modelData.tile
                        border.color: root.st[modelData.key] ? modelData.ink : "#44FFFFFF"
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            color: modelData.ink
                            font.pixelSize: 18
                            font.bold: true
                        }
                    }
                    Text {
                        x: 46; y: 8
                        text: modelData.label
                        color: root.cText
                        font.pixelSize: 11
                        font.bold: true
                    }
                    Text {
                        x: 46; y: 25
                        width: 120
                        text: root.subtitleOf(modelData.key)
                        color: root.st[modelData.key] ? root.cAccent : root.cDim
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 38; height: 20; radius: 10
                        color: root.st[modelData.key] ? root.cAccent : root.cOff
                        border.color: root.st[modelData.key] ? "#FFFFFF" : "#5A4796"
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 180 } }

                        Rectangle {
                            y: 3
                            x: root.st[modelData.key] ? parent.width - 17 : 3
                            width: 14; height: 14; radius: 7
                            color: "white"
                            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.setToggle(modelData.key, !root.st[modelData.key])
                        }
                    }
                }
            }
        }
    }
}
