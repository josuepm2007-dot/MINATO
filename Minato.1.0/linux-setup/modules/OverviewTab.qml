import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "config"
import "components"

Item {
    id: root

    property string clockTime: "08:00"
    property string clockAp: "AM"
    property string clockDate: ""
    property int cpuPct: 24
    property int ramPct: 58
    property int tempC: 48
    property int batteryPct: 86
    property bool onAc: true
    property int storagePct: 43
    property string storageLabel: "24 GB usados · 32 GB libres"
    property int volumePct: 68
    property int brightnessPct: 85

    property string weatherTemp: "24°C"
    property string weatherDesc: "Despejado"

    property bool wifiOn: true
    property string wifiSsid: ""
    property bool btOn: true
    property string btDeviceName: ""
    property bool airplaneOn: false
    property bool dndOn: false

    property string mprisTitle: "Sin reproducción"
    property string mprisArtist: "MINATO Audio"
    property bool mprisPlaying: false
    property real mprisPosSec: 0
    property real mprisLenSec: 180

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property var calendarCells: []

    readonly property var monthNames: [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]
    readonly property var fullDays: ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"]
    readonly property var shortMonths: ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]

    function rebuildCalendar() {
        var first = new Date(root.viewYear, root.viewMonth, 1)
        var offset = (first.getDay() + 6) % 7
        var daysInMonth = new Date(root.viewYear, root.viewMonth + 1, 0).getDate()
        var daysInPrev = new Date(root.viewYear, root.viewMonth, 0).getDate()
        var today = new Date()
        var isThisMonth = (today.getFullYear() === root.viewYear && today.getMonth() === root.viewMonth)
        var out = []
        var nextDay = 1
        for (var i = 0; i < 42; i++) {
            var d = i - offset + 1
            if (d < 1) {
                out.push({ d: daysInPrev + d, inMonth: false, today: false })
            } else if (d > daysInMonth) {
                out.push({ d: nextDay++, inMonth: false, today: false })
            } else {
                out.push({ d: d, inMonth: true, today: isThisMonth && d === today.getDate() })
            }
        }
        root.calendarCells = out
    }

    function shiftMonth(delta) {
        var m = root.viewMonth + delta
        if (m < 0) {
            root.viewMonth = 11
            root.viewYear = root.viewYear - 1
        } else if (m > 11) {
            root.viewMonth = 0
            root.viewYear = root.viewYear + 1
        } else {
            root.viewMonth = m
        }
        root.rebuildCalendar()
    }

    function fmtSec(sec) {
        var t = Math.max(0, Math.floor(sec))
        var m = Math.floor(t / 60)
        var s = t % 60
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    Component.onCompleted: rebuildCalendar()

    Process {
        id: actionRunner
        running: false
        onExited: telemetryReader.running = true
    }

    Process {
        id: telemetryReader
        command: [
            "sh", "-c",
            "CPU=$(awk '/^cpu /{u=$2+$4; t=$2+$4+$5; if(t>0) printf \"%d\", (u*100)/t; else print 15}' /proc/stat); " +
            "RAM=$(free | awk '/Mem:/{printf \"%d\", $3*100/$2}'); " +
            "TEMP=$(for z in /sys/class/thermal/thermal_zone*; do if [ \"$(cat \"$z/type\" 2>/dev/null)\" = \"x86_pkg_temp\" ]; then awk '{printf \"%d\", $1/1000}' \"$z/temp\"; break; fi; done); " +
            "[ -z \"$TEMP\" ] && TEMP=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | awk '{printf \"%d\", $1/1000}'); [ -z \"$TEMP\" ] && TEMP=45; " +
            "BAT=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); [ -z \"$BAT\" ] && BAT=100; " +
            "AC=$(cat /sys/class/power_supply/AC*/online /sys/class/power_supply/ADP*/online 2>/dev/null | head -n1); [ -z \"$AC\" ] && AC=1; " +
            "DISK=$(df -BG --output=pcent,used,avail / | tail -n1 | awk '{gsub(\"%\",\"\",$1); gsub(\"G\",\"\",$2); gsub(\"G\",\"\",$3); print $1\":\"$2\":\"$3}'); " +
            "VOL=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{printf \"%d\", $2*100}'); [ -z \"$VOL\" ] && VOL=68; " +
            "BRI=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'); [ -z \"$BRI\" ] && BRI=80; " +
            "W=$(nmcli radio wifi 2>/dev/null); " +
            "SSID=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1==\"yes\"||$1==\"sí\"{print $2; exit}'); " +
            "BT=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}'); " +
            "BTDEV=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-); " +
            "MSTAT=$(playerctl status 2>/dev/null); " +
            "MTITLE=$(playerctl metadata title 2>/dev/null | tr '|' ' '); " +
            "MARTIST=$(playerctl metadata artist 2>/dev/null | tr '|' ' '); " +
            "MPOS=$(playerctl position 2>/dev/null | awk '{printf \"%d\", $1}'); [ -z \"$MPOS\" ] && MPOS=0; " +
            "MLEN=$(playerctl metadata mpris:length 2>/dev/null | awk '{printf \"%d\", $1/1000000}'); [ -z \"$MLEN\" ] || [ \"$MLEN\" -le 0 ] && MLEN=180; " +
            "echo \"$CPU|$RAM|$TEMP|$BAT|$AC|$DISK|$VOL|$BRI|$W|$SSID|$BT|$BTDEV|$MSTAT|$MTITLE|$MARTIST|$MPOS|$MLEN\""
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.split("|")
                if (p.length < 17) return
                root.cpuPct = parseInt(p[0]) || 0
                root.ramPct = parseInt(p[1]) || 0
                root.tempC = parseInt(p[2]) || 45
                root.batteryPct = parseInt(p[3]) || 100
                root.onAc = (p[4] === "1")
                var d = p[5].split(":")
                if (d.length === 3) {
                    root.storagePct = parseInt(d[0]) || 0
                    root.storageLabel = d[1] + " GB usados · " + d[2] + " GB libres"
                }
                root.volumePct = parseInt(p[6]) || 68
                root.brightnessPct = parseInt(p[7]) || 80
                root.wifiOn = (p[8] === "enabled")
                root.wifiSsid = p[9] || ""
                root.btOn = (p[10] === "yes")
                root.btDeviceName = p[11] || ""
                root.mprisPlaying = (p[12] === "Playing")
                root.mprisTitle = p[13] ? p[13] : "Sin reproducción"
                root.mprisArtist = p[14] ? p[14] : "MINATO Audio"
                root.mprisPosSec = parseInt(p[15]) || 0
                root.mprisLenSec = Math.max(1, parseInt(p[16]) || 180)
            }
        }
    }

    Process {
        id: weatherReader
        command: [
            "sh", "-c",
            "curl -s --max-time 3 'wttr.in/Nobol?lang=es&format=%t|%C' 2>/dev/null || true"
        ]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.trim().split("|")
                if (parts.length === 2 && parts[0].length > 0) {
                    root.weatherTemp = parts[0].replace("+", "")
                    root.weatherDesc = parts[1]
                }
            }
        }
    }

    Timer {
        interval: 1000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var now = new Date()
            var h24 = now.getHours()
            var h12 = h24 % 12 || 12
            var m = now.getMinutes()
            root.clockTime = (h12 < 10 ? "0" : "") + h12 + ":" + (m < 10 ? "0" : "") + m
            root.clockAp = h24 >= 12 ? "PM" : "AM"
            var dayWord = root.fullDays[now.getDay()]
            dayWord = dayWord.charAt(0).toUpperCase() + dayWord.slice(1)
            root.clockDate = dayWord + ", " + now.getDate() + " de " + root.shortMonths[now.getMonth()] + " de " + now.getFullYear()
        }
    }

    Timer {
        interval: 2200
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: telemetryReader.running = true
    }

    function runCmd(cmd) {
        actionRunner.command = cmd
        actionRunner.running = true
    }

    function launchDetached(cmd) {
        root.runCmd(["sh", "-c", "nohup " + cmd + " >/dev/null 2>&1 &"])
    }

    function setVolume(pct) {
        root.volumePct = Math.max(0, Math.min(100, Math.round(pct)))
        root.runCmd(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (root.volumePct / 100).toFixed(2)])
    }

    function setBrightness(pct) {
        root.brightnessPct = Math.max(2, Math.min(100, Math.round(pct)))
        root.runCmd(["brightnessctl", "set", root.brightnessPct + "%"])
    }

    function toggleDnd() {
        root.dndOn = !root.dndOn
        root.runCmd([
            "sh", "-c",
            "qdbus6 org.freedesktop.Notifications /org/freedesktop/Notifications org.kde.Notifications.Inhibit 'minato' 'DND' 2>/dev/null || " +
            "notify-send 'MINATO' '" + (root.dndOn ? "No molestar activado" : "No molestar desactivado") + "'"
        ])
    }

    // Background Wallpaper + Neon Scrim matching Web Preview
    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0822"
        border.width: 1
        border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.75)

        Image {
            anchors.fill: parent
            source: "fondo.jpg"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.78
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0.90, 1.0, 0.16) }
                GradientStop { position: 0.5; color: Qt.rgba(0.07, 0.04, 0.15, 0.42) }
                GradientStop { position: 1.0; color: Qt.rgba(0.72, 0.30, 1.0, 0.30) }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 11
            spacing: 10

            // ================= COLUMN 1: Clock + Sliders + Rings + Battery =================
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                // Clock Card
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 98
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.cyan

                    Column {
                        anchors.centerIn: parent
                        spacing: 2

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 2
                            Text {
                                text: root.clockTime.split(":")[0]
                                color: Theme.textPrimary
                                font.pixelSize: 34
                                font.bold: true
                            }
                            Text {
                                text: ":" + root.clockTime.split(":")[1]
                                color: Theme.cyan
                                font.pixelSize: 34
                                font.bold: true
                            }
                            Text {
                                text: root.clockAp
                                color: "#D6A8FF"
                                font.pixelSize: 11
                                font.bold: true
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 6
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.clockDate
                            color: Theme.textSecondary
                            font.pixelSize: 10.5
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "MINATO NEON"
                            color: Theme.cyan
                            font.pixelSize: 9
                            font.letterSpacing: 2.5
                            font.bold: true
                        }
                    }

                    // Spectacle Screenshot Button
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 9
                        width: 26; height: 26; radius: 7
                        color: shotMa.containsMouse ? Qt.rgba(0, 0.9, 1, 0.22) : Qt.rgba(1, 1, 1, 0.06)
                        border.width: 1
                        border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.45)

                        IconImage {
                            anchors.centerIn: parent
                            source: Quickshell.iconPath("spectacle")
                            implicitSize: 14
                        }
                        MouseArea {
                            id: shotMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.launchDetached("spectacle")
                        }
                    }
                }

                // Dual Gradient Sliders (Volumen + Brillo)
                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 82
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

                        // Volume Slider
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            RowLayout {
                                Layout.fillWidth: true
                                IconImage { source: Quickshell.iconPath("audio-volume-high"); implicitSize: 13 }
                                Text { text: "Volumen"; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                                Item { Layout.fillWidth: true }
                                Text { text: root.volumePct + "%"; color: Theme.cyan; font.pixelSize: 11; font.bold: true }
                            }
                            Item {
                                Layout.fillWidth: true
                                height: 14
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 6; radius: 3
                                    color: "#2B244A"
                                    Rectangle {
                                        width: Math.max(6, parent.width * (root.volumePct / 100))
                                        height: parent.height; radius: 3
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#00E5FF" }
                                            GradientStop { position: 0.55; color: "#B84DFF" }
                                            GradientStop { position: 1.0; color: "#E94FC9" }
                                        }
                                    }
                                }
                                Rectangle {
                                    width: 12; height: 12; radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - 12, parent.width * (root.volumePct / 100) - 6))
                                    color: "#FFFFFF"
                                    border.width: 2; border.color: "#00E5FF"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => root.setVolume((m.x / width) * 100)
                                    onPositionChanged: (m) => { if (pressed) root.setVolume((m.x / width) * 100) }
                                }
                            }
                        }

                        // Brightness Slider
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            RowLayout {
                                Layout.fillWidth: true
                                IconImage { source: Quickshell.iconPath("brightness-high"); implicitSize: 13 }
                                Text { text: "Brillo"; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                                Item { Layout.fillWidth: true }
                                Text { text: root.brightnessPct + "%"; color: "#FFD166"; font.pixelSize: 11; font.bold: true }
                            }
                            Item {
                                Layout.fillWidth: true
                                height: 14
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 6; radius: 3
                                    color: "#2B244A"
                                    Rectangle {
                                        width: Math.max(6, parent.width * (root.brightnessPct / 100))
                                        height: parent.height; radius: 3
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#B84DFF" }
                                            GradientStop { position: 1.0; color: "#FFD166" }
                                        }
                                    }
                                }
                                Rectangle {
                                    width: 12; height: 12; radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - 12, parent.width * (root.brightnessPct / 100) - 6))
                                    color: "#FFFFFF"
                                    border.width: 2; border.color: "#FFD166"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => root.setBrightness((m.x / width) * 100)
                                    onPositionChanged: (m) => { if (pressed) root.setBrightness((m.x / width) * 100) }
                                }
                            }
                        }
                    }
                }

                // CPU / RAM / Temp Circular Rings
                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 88
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.cyan

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4

                        Repeater {
                            model: [
                                { label: "CPU", val: root.cpuPct + "%", frac: root.cpuPct / 100.0, ring: "#00E5FF" },
                                { label: "RAM", val: root.ramPct + "%", frac: root.ramPct / 100.0, ring: "#B84DFF" },
                                { label: "Temp.", val: root.tempC + "°", frac: Math.min(1.0, root.tempC / 100.0), ring: "#E94FC9" }
                            ]
                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 1

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 52; height: 52

                                    Canvas {
                                        id: ringCanvas
                                        anchors.fill: parent
                                        property real pct: modelData.frac
                                        property color strokeCol: modelData.ring
                                        onPctChanged: requestPaint()
                                        onPaint: {
                                            var ctx = getContext("2d")
                                            ctx.clearRect(0, 0, width, height)
                                            var cx = width / 2
                                            var cy = height / 2
                                            var r = 21
                                            ctx.lineWidth = 4.5
                                            ctx.lineCap = "round"

                                            ctx.beginPath()
                                            ctx.arc(cx, cy, r, 0, Math.PI * 2)
                                            ctx.strokeStyle = "#2E2A4D"
                                            ctx.stroke()

                                            ctx.beginPath()
                                            ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.03, Math.min(1, pct)))
                                            ctx.strokeStyle = strokeCol
                                            ctx.stroke()
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.val
                                        color: Theme.textPrimary
                                        font.pixelSize: 10.5
                                        font.bold: true
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.label
                                    color: Theme.textSecondary
                                    font.pixelSize: 9.5
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.launchDetached("plasma-systemmonitor")
                    }
                }

                // Battery Progress Card
                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.magenta

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("battery-good"); implicitSize: 13 }
                            Text { text: "Batería"; color: Theme.textPrimary; font.pixelSize: 11.5; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: root.batteryPct + "%"; color: Theme.cyan; font.pixelSize: 12; font.bold: true }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 6; radius: 3
                            color: "#2B244A"
                            Rectangle {
                                width: Math.max(6, parent.width * (root.batteryPct / 100))
                                height: parent.height; radius: 3
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "#E94FC9" }
                                    GradientStop { position: 1.0; color: "#00E5FF" }
                                }
                            }
                        }

                        Text {
                            text: root.onAc ? "Conectada a corriente" : "En batería"
                            color: Theme.textSecondary
                            font.pixelSize: 10
                        }
                    }
                }
            }

            // ================= COLUMN 2: Weather + Storage + Interactive Calendar =================
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                // Weather Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 96
                    radius: 18
                    border.width: 1
                    border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.85)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0.16, 0.12, 0.37, 0.74) }
                        GradientStop { position: 1.0; color: Qt.rgba(0.08, 0.06, 0.18, 0.80) }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        IconImage {
                            source: Quickshell.iconPath("weather-clear-night")
                            implicitSize: 28
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text { text: root.weatherTemp; color: Theme.textPrimary; font.pixelSize: 21; font.bold: true }
                            Text { text: root.weatherDesc; color: Theme.cyan; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: "Nobol, EC"; color: "#B8C4FF"; font.pixelSize: 10 }
                        }

                        Rectangle { width: 1; Layout.fillHeight: true; color: Qt.rgba(0, 0.9, 1, 0.28) }

                        Row {
                            spacing: 7
                            Repeater {
                                model: [
                                    { d: "Vie", icon: "weather-clear", t: "26°" },
                                    { d: "Sáb", icon: "weather-few-clouds", t: "27°" },
                                    { d: "Dom", icon: "weather-clouds", t: "28°" }
                                ]
                                delegate: Column {
                                    required property var modelData
                                    spacing: 2
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.d; color: Theme.textSecondary; font.pixelSize: 9.5 }
                                    IconImage { anchors.horizontalCenter: parent.horizontalCenter; source: Quickshell.iconPath(modelData.icon); implicitSize: 15 }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; color: Theme.textPrimary; font.pixelSize: 9.5 }
                                }
                            }
                        }
                    }
                }

                // Storage Card -> Dolphin
                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 72
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("drive-harddisk"); implicitSize: 13 }
                            Text { text: "Almacenamiento"; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: root.storagePct + "%"; color: Theme.cyan; font.pixelSize: 11.5; font.bold: true }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 7; radius: 3.5
                            color: "#2B244A"
                            Rectangle {
                                width: Math.max(6, parent.width * (root.storagePct / 100))
                                height: parent.height; radius: 3.5
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "#00E5FF" }
                                    GradientStop { position: 1.0; color: "#B84DFF" }
                                }
                            }
                        }

                        Text {
                            text: root.storageLabel
                            color: Theme.textSecondary
                            font.pixelSize: 10
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.launchDetached("dolphin")
                    }
                }

                // Interactive Calendar Card
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle {
                                width: 22; height: 22; radius: 6
                                color: prevCalMa.containsMouse ? Qt.rgba(0, 0.9, 1, 0.2) : "transparent"
                                Text { anchors.centerIn: parent; text: "‹"; color: Theme.cyan; font.pixelSize: 16; font.bold: true }
                                MouseArea { id: prevCalMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.shiftMonth(-1) }
                            }
                            Item { Layout.fillWidth: true }
                            Row {
                                spacing: 5
                                IconImage { source: Quickshell.iconPath("office-calendar"); implicitSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    text: root.monthNames[root.viewMonth] + " " + root.viewYear
                                    color: Theme.textPrimary
                                    font.pixelSize: 12.5
                                    font.bold: true
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 22; height: 22; radius: 6
                                color: nextCalMa.containsMouse ? Qt.rgba(0, 0.9, 1, 0.2) : "transparent"
                                Text { anchors.centerIn: parent; text: "›"; color: Theme.cyan; font.pixelSize: 16; font.bold: true }
                                MouseArea { id: nextCalMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.shiftMonth(1) }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            Repeater {
                                model: ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
                                delegate: Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    color: Theme.cyan
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 7
                            rowSpacing: 1
                            columnSpacing: 1

                            Repeater {
                                model: root.calendarCells
                                delegate: Item {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 22; height: 22; radius: 11
                                        visible: modelData.today
                                        border.width: 1; border.color: "#FFFFFF"
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "#B84DFF" }
                                            GradientStop { position: 1.0; color: "#00E5FF" }
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.d
                                        color: modelData.today ? "#FFFFFF" : (modelData.inMonth ? Theme.textPrimary : "#7A73A6")
                                        font.pixelSize: 11
                                        font.bold: modelData.today
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ================= COLUMN 3: Mini Player + Smart Pill Toggles =================
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                // Mini Music Player Card
                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 156
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                width: 46; height: 46; radius: 10
                                border.width: 1; border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.8)
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "#7C3AED" }
                                    GradientStop { position: 1.0; color: "#00E5FF" }
                                }
                                IconImage {
                                    anchors.centerIn: parent
                                    source: Quickshell.iconPath("audio-x-generic")
                                    implicitSize: 22
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: root.mprisTitle
                                    color: Theme.textPrimary
                                    font.pixelSize: 12.5
                                    font.bold: true
                                }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: root.mprisArtist
                                    color: Theme.textSecondary
                                    font.pixelSize: 10.5
                                }
                            }
                        }

                        // Progress bar + timestamps
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Item {
                                Layout.fillWidth: true
                                height: 10
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 4; radius: 2
                                    color: "#2B244A"
                                    Rectangle {
                                        width: Math.max(4, parent.width * Math.min(1, root.mprisPosSec / Math.max(1, root.mprisLenSec)))
                                        height: parent.height; radius: 2
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#00E5FF" }
                                            GradientStop { position: 1.0; color: "#B84DFF" }
                                        }
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        var sec = Math.floor((m.x / width) * root.mprisLenSec)
                                        root.runCmd(["playerctl", "position", String(sec)])
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: root.fmtSec(root.mprisPosSec); color: "#968EC4"; font.pixelSize: 9.5 }
                                Item { Layout.fillWidth: true }
                                Text { text: root.fmtSec(root.mprisLenSec); color: "#968EC4"; font.pixelSize: 9.5 }
                            }
                        }

                        // Transport Buttons
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 18

                            Item {
                                width: 26; height: 26
                                IconImage { anchors.centerIn: parent; source: Quickshell.iconPath("media-skip-backward"); implicitSize: 16 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runCmd(["playerctl", "previous"]) }
                            }

                            Rectangle {
                                width: 36; height: 36; radius: 18
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "#B84DFF" }
                                    GradientStop { position: 1.0; color: "#00E5FF" }
                                }
                                IconImage {
                                    anchors.centerIn: parent
                                    source: Quickshell.iconPath(root.mprisPlaying ? "media-playback-pause" : "media-playback-start")
                                    implicitSize: 16
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runCmd(["playerctl", "play-pause"])
                                }
                            }

                            Item {
                                width: 26; height: 26
                                IconImage { anchors.centerIn: parent; source: Quickshell.iconPath("media-skip-forward"); implicitSize: 16 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runCmd(["playerctl", "next"]) }
                            }
                        }
                    }
                }

                // Smart Connectivity & Focus Pill Toggles Card
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.68
                    borderAccent: Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        Repeater {
                            model: [
                                {
                                    key: "wifi",
                                    title: "Wi-Fi",
                                    icon: "network-wireless",
                                    sub: root.airplaneOn ? "Modo avión" : (root.wifiOn ? (root.wifiSsid || "Sin conexión") : "Desactivado"),
                                    active: root.wifiOn && !root.airplaneOn,
                                    accent: "#00E5FF"
                                },
                                {
                                    key: "bt",
                                    title: "Bluetooth",
                                    icon: "bluetooth-active",
                                    sub: root.btOn ? (root.btDeviceName || "Activado") : "Desactivado",
                                    active: root.btOn,
                                    accent: "#5FB8FF"
                                },
                                {
                                    key: "air",
                                    title: "Modo avión",
                                    icon: "network-flight-mode",
                                    sub: root.airplaneOn ? "Activado" : "Desactivado",
                                    active: root.airplaneOn,
                                    accent: "#B84DFF"
                                },
                                {
                                    key: "dnd",
                                    title: "No molestar",
                                    icon: "notifications-disabled",
                                    sub: root.dndOn ? "Silenciado" : "Desactivado",
                                    active: root.dndOn,
                                    accent: "#E94FC9"
                                }
                            ]
                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 10

                                // Icon Tile
                                Rectangle {
                                    width: 34; height: 34; radius: 9
                                    color: Qt.rgba(modelData.active ? 0.45 : 0.16, 0.25, 0.55, 0.26)
                                    border.width: 1
                                    border.color: modelData.active ? modelData.accent : "#4C3B7A"

                                    IconImage {
                                        anchors.centerIn: parent
                                        source: Quickshell.iconPath(modelData.icon)
                                        implicitSize: 17
                                    }
                                }

                                // Label & Subtitle
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: modelData.title
                                        color: Theme.textPrimary
                                        font.pixelSize: 12.5
                                        font.bold: true
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: modelData.sub
                                        color: modelData.active ? Theme.cyan : "#968EC4"
                                        font.pixelSize: 10.5
                                    }
                                }

                                // Real Pill Switch
                                Rectangle {
                                    width: 40; height: 22; radius: 11
                                    color: modelData.active ? "#B84DFF" : "#2B244A"
                                    border.width: 1
                                    border.color: modelData.active ? "#00E5FF" : "#554D7A"

                                    Rectangle {
                                        width: 16; height: 16; radius: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: modelData.active ? 20 : 3
                                        color: "#FFFFFF"
                                        Behavior on x { NumberAnimation { duration: 140 } }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (modelData.key === "wifi") {
                                                root.wifiOn = !root.wifiOn
                                                root.runCmd(["nmcli", "radio", "wifi", root.wifiOn ? "on" : "off"])
                                            } else if (modelData.key === "bt") {
                                                root.btOn = !root.btOn
                                                root.runCmd(["bluetoothctl", "power", root.btOn ? "on" : "off"])
                                            } else if (modelData.key === "air") {
                                                root.airplaneOn = !root.airplaneOn
                                                root.runCmd(["nmcli", "radio", "all", root.airplaneOn ? "off" : "on"])
                                            } else {
                                                root.toggleDnd()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
