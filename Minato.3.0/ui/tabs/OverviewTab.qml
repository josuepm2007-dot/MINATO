import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../theme"
import "../components"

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
    property string mprisSource: ""
    property string mprisSourceRaw: ""
    property string mprisRawArtUrl: ""
    property string mprisCoverUrl: ""
    property string lastCoverKey: ""
    property bool mprisPlaying: false
    property real mprisPosSec: 0
    property real mprisLenSec: 180

    property double lastInputMs: 0
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property var calendarCells: []

    readonly property var monthNames: [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]
    readonly property var fullDays: ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"]
    readonly property var shortMonths: ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]

    function markUserInput() {
        root.lastInputMs = Date.now()
    }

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
        id: telemetryReader
        command: [
            "sh", "-c",
            "export LC_ALL=C; " +
            "CPU=$(awk '/^cpu /{u=$2+$4; t=$2+$4+$5; if(t>0) printf \"%d\", (u*100)/t; else print 15}' /proc/stat); " +
            "RAM=$(free | awk '/Mem:/{printf \"%d\", $3*100/$2}'); " +
            "TEMP=$(for z in /sys/class/thermal/thermal_zone*; do if [ \"$(cat \"$z/type\" 2>/dev/null)\" = \"x86_pkg_temp\" ]; then awk '{printf \"%d\", $1/1000}' \"$z/temp\"; break; fi; done); " +
            "[ -z \"$TEMP\" ] && TEMP=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | awk '{printf \"%d\", $1/1000}'); [ -z \"$TEMP\" ] && TEMP=45; " +
            "BAT=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); [ -z \"$BAT\" ] && BAT=100; " +
            "AC=$(cat /sys/class/power_supply/AC*/online /sys/class/power_supply/ADP*/online 2>/dev/null | head -n1); [ -z \"$AC\" ] && AC=1; " +
            "DISK=$(df -BG --output=pcent,used,avail / | tail -n1 | awk '{gsub(\"%\",\"\",$1); gsub(\"G\",\"\",$2); gsub(\"G\",\"\",$3); print $1\":\"$2\":\"$3}'); " +
            "VOL=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{printf \"%d\", $2*100}'); [ -z \"$VOL\" ] && VOL=68; " +
            "BRI=''; " +
            "if command -v qdbus6 >/dev/null 2>&1; then " +
            "  BC=$(qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl.brightness 2>/dev/null || true); " +
            "  BM=$(qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl.brightnessMax 2>/dev/null || true); " +
            "  if [ -n \"$BC\" ] && [ -n \"$BM\" ] && [ \"$BM\" -gt 0 ] 2>/dev/null; then BRI=$(( BC * 100 / BM )); fi; " +
            "fi; " +
            "[ -z \"$BRI\" ] && BRI=$(brightnessctl -c backlight -m 2>/dev/null | head -n1 | cut -d, -f4 | tr -d '%'); " +
            "[ -z \"$BRI\" ] && BRI=$(brightnessctl -m 2>/dev/null | head -n1 | cut -d, -f4 | tr -d '%'); " +
            "[ -z \"$BRI\" ] && BRI=80; " +
            "W=$(nmcli radio wifi 2>/dev/null); " +
            "SSID=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1==\"yes\"||$1==\"sí\"{print $2; exit}'); " +
            "BT=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); " +
            "BTDEV=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-); " +
            "AIR=0; if [ \"$W\" = \"disabled\" ] && [ \"$BT\" != \"yes\" ] && rfkill list wifi 2>/dev/null | grep -qi 'Soft blocked: yes'; then AIR=1; fi; " +
            "ACTIVE_P=''; " +
            "for PL in $(playerctl -l 2>/dev/null); do " +
            "  ST=$(playerctl -p \"$PL\" status 2>/dev/null); " +
            "  if [ \"$ST\" = \"Playing\" ]; then ACTIVE_P=\"$PL\"; break; fi; " +
            "  [ -z \"$ACTIVE_P\" ] && ACTIVE_P=\"$PL\"; " +
            "done; " +
            "PF=''; [ -n \"$ACTIVE_P\" ] && PF=\"-p $ACTIVE_P\"; " +
            "MSTAT=$(playerctl $PF status 2>/dev/null || echo Stopped); " +
            "MTITLE=$(playerctl $PF metadata title 2>/dev/null | tr '|\\n' '  '); " +
            "MARTIST=$(playerctl $PF metadata artist 2>/dev/null | tr '|\\n' '  '); " +
            "MART=$(playerctl $PF metadata mpris:artUrl 2>/dev/null | tr '|\\n' '  '); " +
            "MPOS=$(playerctl $PF position 2>/dev/null | awk '{printf \"%d\", $1}'); [ -z \"$MPOS\" ] && MPOS=0; " +
            "MLEN=$(playerctl $PF metadata mpris:length 2>/dev/null | awk '{printf \"%d\", $1/1000000}'); [ -z \"$MLEN\" ] || [ \"$MLEN\" -le 0 ] && MLEN=180; " +
            "echo \"$CPU|$RAM|$TEMP|$BAT|$AC|$DISK|$VOL|$BRI|$W|$SSID|$BT|$BTDEV|$MSTAT|$MTITLE|$MARTIST|$MPOS|$MLEN|$AIR|$ACTIVE_P|$MART\""
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.split("|")
                if (p.length < 18) return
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

                var freshControls = (Date.now() - root.lastInputMs) > 1800
                if (freshControls) {
                    root.volumePct = parseInt(p[6]) || 68
                    root.brightnessPct = parseInt(p[7]) || 80
                    root.wifiOn = (p[8] === "enabled" || p[8] === "activado")
                    root.btOn = (p[10] === "yes")
                    root.airplaneOn = (p[17] === "1")
                }
                root.wifiSsid = p[9] || ""
                root.btDeviceName = p[11] || ""
                root.mprisPlaying = (p[12] === "Playing")
                var titleVal = (p[13] || "").trim()
                var artistVal = (p[14] || "").trim()
                root.mprisTitle = titleVal.length > 0 ? titleVal : "Sin reproducción"
                root.mprisArtist = artistVal.length > 0 ? artistVal : "MINATO Audio"
                root.mprisPosSec = parseInt(p[15]) || 0
                root.mprisLenSec = Math.max(1, parseInt(p[16]) || 180)
                var rawSrc = (p.length >= 19 ? p[18] : "").trim()
                root.mprisSourceRaw = rawSrc
                var lowSrc = rawSrc.toLowerCase()
                if (lowSrc.indexOf("spotify") >= 0) root.mprisSource = "Spotify"
                else if (lowSrc.indexOf("firefox") >= 0) root.mprisSource = "Firefox"
                else if (lowSrc.indexOf("chrom") >= 0 || lowSrc.indexOf("brave") >= 0) root.mprisSource = "Navegador"
                else if (lowSrc.indexOf("elisa") >= 0) root.mprisSource = "Elisa"
                else if (lowSrc.indexOf("vlc") >= 0) root.mprisSource = "VLC"
                else if (rawSrc.length > 0) root.mprisSource = rawSrc.split(".")[0]
                else root.mprisSource = ""
                var artVal = (p.length >= 20 ? p[19] : "").trim()
                root.mprisRawArtUrl = artVal
                var cKey = root.mprisArtist + "||" + root.mprisTitle + "||" + artVal
                if (root.mprisTitle === "Sin reproducción") {
                    root.lastCoverKey = ""
                    root.mprisCoverUrl = ""
                } else if (cKey !== root.lastCoverKey) {
                    root.lastCoverKey = cKey
                    root.fetchMiniCover(artVal, root.mprisArtist, root.mprisTitle)
                }
            }
        }
    }

    Process {
        id: miniCoverFetcher
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var path = text.trim()
                if (path.length > 0) root.mprisCoverUrl = path
            }
        }
    }

    function fetchMiniCover(artUrl, artist, title) {
        if (miniCoverFetcher.running) miniCoverFetcher.running = false
        miniCoverFetcher.command = [
            "python3", "-c",
            "import hashlib, json, os, re, shutil, sys, urllib.parse, urllib.request\n" +
            "art, artist, title = sys.argv[1].strip(), sys.argv[2].strip(), sys.argv[3].strip()\n" +
            "os.makedirs('/tmp/minato-covers', exist_ok=True)\n" +
            "key = hashlib.md5(f'{art}|{artist}|{title}'.encode('utf-8')).hexdigest()\n" +
            "dst = f'/tmp/minato-covers/{key}.jpg'\n" +
            "if os.path.exists(dst) and os.path.getsize(dst) > 512:\n" +
            "    print('file://' + dst); sys.exit(0)\n" +
            "if art.startswith('file://'):\n" +
            "    p = urllib.parse.unquote(art[7:])\n" +
            "    if os.path.exists(p) and os.path.getsize(p) > 256:\n" +
            "        shutil.copyfile(p, dst); print('file://' + dst); sys.exit(0)\n" +
            "if art.startswith('http://') or art.startswith('https://'):\n" +
            "    try:\n" +
            "        req = urllib.request.Request(art, headers={'User-Agent': 'Mozilla/5.0'})\n" +
            "        with urllib.request.urlopen(req, timeout=5) as r:\n" +
            "            data = r.read()\n" +
            "            if len(data) > 512:\n" +
            "                open(dst, 'wb').write(data); print('file://' + dst); sys.exit(0)\n" +
            "    except Exception:\n" +
            "        pass\n" +
            "clean_t = re.sub(r'\\s*[\\(\\[].*?[\\)\\]]', '', title).strip()\n" +
            "clean_a = re.split(r'[,·&/]|\\bfeat\\.?\\b|\\bft\\.?\\b', artist, flags=re.I)[0].strip()\n" +
            "if clean_a == 'MINATO Audio': clean_a = ''\n" +
            "try:\n" +
            "    q = f'{clean_a} {clean_t}'.strip()\n" +
            "    req = urllib.request.Request('https://api.deezer.com/search?limit=3&q=' + urllib.parse.quote(q), headers={'User-Agent': 'Mozilla/5.0'})\n" +
            "    with urllib.request.urlopen(req, timeout=5) as r:\n" +
            "        items = json.loads(r.read().decode('utf-8')).get('data') or []\n" +
            "        for it in items:\n" +
            "            img_url = (it.get('album') or {}).get('cover_medium') or (it.get('album') or {}).get('cover_big')\n" +
            "            if img_url:\n" +
            "                with urllib.request.urlopen(urllib.request.Request(img_url, headers={'User-Agent': 'Mozilla/5.0'}), timeout=5) as ir:\n" +
            "                    data = ir.read()\n" +
            "                    if len(data) > 512:\n" +
            "                        open(dst, 'wb').write(data); print('file://' + dst); sys.exit(0)\n" +
            "except Exception:\n" +
            "    pass\n",
            artUrl, artist, title
        ]
        miniCoverFetcher.running = true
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
        interval: 1500
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!telemetryReader.running)
                telemetryReader.running = true
        }
    }

    function runDetachedShell(script) {
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; " + script])
    }

    function launchDetached(cmd) {
        Quickshell.execDetached(["sh", "-c", "nohup " + cmd + " >/dev/null 2>&1 &"])
    }

    function setVolume(pct) {
        root.markUserInput()
        root.volumePct = Math.max(0, Math.min(100, Math.round(pct)))
        root.runDetachedShell("wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (root.volumePct / 100).toFixed(2))
    }

    function setBrightness(pct) {
        root.markUserInput()
        var p = Math.max(2, Math.min(100, Math.round(pct)))
        root.brightnessPct = p
        root.runDetachedShell(
            "PCT=" + p + "; " +
            "if command -v qdbus6 >/dev/null 2>&1 && MAX=$(qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl.brightnessMax 2>/dev/null) && [ -n \"$MAX\" ] && [ \"$MAX\" -gt 0 ] 2>/dev/null; then " +
            "  VAL=$(( MAX * PCT / 100 )); " +
            "  qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl.setBrightness \"$VAL\" >/dev/null 2>&1 || true; " +
            "fi; " +
            "brightnessctl -c backlight set \"${PCT}%\" >/dev/null 2>&1 || brightnessctl set \"${PCT}%\" >/dev/null 2>&1 || true"
        )
    }

    function toggleWifi() {
        root.markUserInput()
        root.wifiOn = !root.wifiOn
        if (root.wifiOn) root.airplaneOn = false
        var target = root.wifiOn ? "on" : "off"
        root.runDetachedShell(
            (root.wifiOn ? "rfkill unblock wifi 2>/dev/null || true; " : "") +
            "nmcli radio wifi " + target
        )
    }

    function toggleBluetooth() {
        root.markUserInput()
        root.btOn = !root.btOn
        if (root.btOn) root.airplaneOn = false
        var target = root.btOn ? "on" : "off"
        root.runDetachedShell(
            (root.btOn ? "rfkill unblock bluetooth 2>/dev/null || true; " : "") +
            "bluetoothctl power " + target
        )
    }

    function toggleAirplane() {
        root.markUserInput()
        root.airplaneOn = !root.airplaneOn
        if (root.airplaneOn) {
            root.wifiOn = false
            root.btOn = false
            root.runDetachedShell("rfkill block all 2>/dev/null || true; nmcli radio all off 2>/dev/null || true; bluetoothctl power off 2>/dev/null || true")
        } else {
            root.wifiOn = true
            root.btOn = true
            root.runDetachedShell("rfkill unblock all 2>/dev/null || true; nmcli radio all on 2>/dev/null || true; bluetoothctl power on 2>/dev/null || true")
        }
    }

    function toggleDnd() {
        root.markUserInput()
        root.dndOn = !root.dndOn
        root.runDetachedShell(
            "qdbus6 org.freedesktop.Notifications /org/freedesktop/Notifications org.kde.Notifications.Inhibit 'minato' 'DND' 2>/dev/null || " +
            "notify-send 'MINATO' '" + (root.dndOn ? "No molestar activado" : "No molestar desactivado") + "'"
        )
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0822"
        border.width: 1.5
        border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.85)

        Image {
            anchors.fill: parent
            source: "../../assets/backgrounds/fondo.jpg"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.56
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0.90, 1.0, 0.16) }
                GradientStop { position: 0.5; color: Qt.rgba(0.06, 0.03, 0.15, 0.48) }
                GradientStop { position: 1.0; color: Qt.rgba(0.55, 0.22, 0.82, 0.34) }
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

                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 98
                    cornerRadius: 18
                    surfaceOpacity: 0.87
                    borderAccent: Theme.cyan

                    Column {
                        anchors.centerIn: parent
                        spacing: 2

                        RowLayout {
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
                                Layout.alignment: Qt.AlignBottom
                                Layout.bottomMargin: 6
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.clockDate
                            color: Theme.textSecondary
                            font.pixelSize: 11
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
                    surfaceOpacity: 0.87
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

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
                                Layout.preferredHeight: 14
                                implicitHeight: 14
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
                                Layout.preferredHeight: 14
                                implicitHeight: 14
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
                    surfaceOpacity: 0.87
                    borderAccent: Theme.cyan

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4

                        Repeater {
                            model: [
                                { kind: "cpu", label: "CPU", ring: "#00E5FF" },
                                { kind: "ram", label: "RAM", ring: "#B84DFF" },
                                { kind: "temp", label: "Temp.", ring: "#E94FC9" }
                            ]
                            delegate: ColumnLayout {
                                required property var modelData
                                readonly property real fracVal: modelData.kind === "cpu"
                                    ? (root.cpuPct / 100.0)
                                    : (modelData.kind === "ram" ? (root.ramPct / 100.0) : Math.min(1.0, root.tempC / 100.0))
                                readonly property string displayVal: modelData.kind === "cpu"
                                    ? (root.cpuPct + "%")
                                    : (modelData.kind === "ram" ? (root.ramPct + "%") : (root.tempC + "°"))
                                Layout.fillWidth: true
                                spacing: 1

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredWidth: 52
                                    Layout.preferredHeight: 52
                                    implicitWidth: 52
                                    implicitHeight: 52

                                    Canvas {
                                        id: ringCanvas
                                        anchors.fill: parent
                                        property real pct: fracVal
                                        property color strokeCol: modelData.ring
                                        Component.onCompleted: requestPaint()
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
                                        text: displayVal
                                        color: Theme.textPrimary
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.label
                                    color: Theme.textSecondary
                                    font.pixelSize: 10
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
                    surfaceOpacity: 0.87
                    borderAccent: Theme.magenta

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("battery-good"); implicitSize: 13 }
                            Text { text: "Batería"; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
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

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 96
                    radius: 18
                    border.width: 1.5
                    border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.88)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0.14, 0.10, 0.33, 0.90) }
                        GradientStop { position: 1.0; color: Qt.rgba(0.06, 0.04, 0.15, 0.93) }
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
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.d; color: Theme.textSecondary; font.pixelSize: 10 }
                                    IconImage { anchors.horizontalCenter: parent.horizontalCenter; source: Quickshell.iconPath(modelData.icon); implicitSize: 15 }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; color: Theme.textPrimary; font.pixelSize: 10 }
                                }
                            }
                        }
                    }
                }

                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 72
                    cornerRadius: 18
                    surfaceOpacity: 0.87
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
                            Text { text: root.storagePct + "%"; color: Theme.cyan; font.pixelSize: 12; font.bold: true }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 7; radius: 4
                            color: "#2B244A"
                            Rectangle {
                                width: Math.max(6, parent.width * (root.storagePct / 100))
                                height: parent.height; radius: 4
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

                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.87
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
                                    font.pixelSize: 13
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
                                        text: String(modelData.d)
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

                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 156
                    cornerRadius: 18
                    surfaceOpacity: 0.87
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 11
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            ClippingRectangle {
                                width: 48; height: 48; radius: 11
                                contentUnderBorder: true
                                border.width: 1; border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.85)
                                color: "#2A1B52"
                                Rectangle {
                                    anchors.fill: parent
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: "#7C3AED" }
                                        GradientStop { position: 1.0; color: "#00E5FF" }
                                    }
                                }
                                Image {
                                    id: miniCoverImg
                                    anchors.fill: parent
                                    source: root.mprisCoverUrl
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: false
                                    visible: status === Image.Ready
                                }
                                IconImage {
                                    anchors.centerIn: parent
                                    visible: miniCoverImg.status !== Image.Ready
                                    source: Quickshell.iconPath("audio-x-generic")
                                    implicitSize: 22
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    Rectangle {
                                        width: 6; height: 6; radius: 3
                                        color: root.mprisSource === "Spotify" ? "#2EE66B" : (root.mprisSource === "Firefox" ? "#FF8A3D" : "#00E5FF")
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: root.mprisSource.length > 0
                                            ? (root.mprisSource + " · " + (root.mprisPlaying ? "Reproduciendo" : "En pausa"))
                                            : "Sin fuente activa"
                                        color: root.mprisPlaying ? Theme.cyan : "#968EC4"
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: root.mprisTitle
                                    color: Theme.textPrimary
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: root.mprisArtist
                                    color: Theme.textSecondary
                                    font.pixelSize: 11
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 10
                                implicitHeight: 10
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
                                        var pf = root.mprisSourceRaw.length > 0 ? ("-p " + root.mprisSourceRaw + " ") : ""
                                        root.runDetachedShell("playerctl " + pf + "position " + sec)
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: root.fmtSec(root.mprisPosSec); color: "#968EC4"; font.pixelSize: 10 }
                                Item { Layout.fillWidth: true }
                                Text { text: root.fmtSec(root.mprisLenSec); color: "#968EC4"; font.pixelSize: 10 }
                            }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 18

                            Item {
                                width: 26; height: 26
                                Canvas {
                                    anchors.centerIn: parent
                                    width: 12; height: 12
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        ctx.fillStyle = "#E6ECFF"
                                        ctx.fillRect(1, 2, 2, 8)
                                        ctx.beginPath(); ctx.moveTo(11, 2); ctx.lineTo(4, 6); ctx.lineTo(11, 10); ctx.closePath(); ctx.fill()
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        var pf = root.mprisSourceRaw.length > 0 ? ("-p " + root.mprisSourceRaw + " ") : ""
                                        root.runDetachedShell("playerctl " + pf + "previous")
                                    }
                                }
                            }

                            Rectangle {
                                width: 38; height: 38; radius: 19
                                color: "#1D1240"
                                border.width: 2; border.color: Theme.violet
                                Canvas {
                                    id: miniPlayCanvas
                                    anchors.centerIn: parent
                                    width: 14; height: 14
                                    property bool playing: root.mprisPlaying
                                    onPlayingChanged: requestPaint()
                                    Component.onCompleted: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        ctx.fillStyle = "#FFFFFF"
                                        if (playing) {
                                            ctx.fillRect(2, 1, 3.5, 12)
                                            ctx.fillRect(8.5, 1, 3.5, 12)
                                        } else {
                                            ctx.beginPath(); ctx.moveTo(3, 1); ctx.lineTo(13, 7); ctx.lineTo(3, 13); ctx.closePath(); ctx.fill()
                                        }
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.mprisPlaying = !root.mprisPlaying
                                        var pf = root.mprisSourceRaw.length > 0 ? ("-p " + root.mprisSourceRaw + " ") : ""
                                        root.runDetachedShell("playerctl " + pf + "play-pause")
                                    }
                                }
                            }

                            Item {
                                width: 26; height: 26
                                Canvas {
                                    anchors.centerIn: parent
                                    width: 12; height: 12
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        ctx.fillStyle = "#E6ECFF"
                                        ctx.beginPath(); ctx.moveTo(1, 2); ctx.lineTo(8, 6); ctx.lineTo(1, 10); ctx.closePath(); ctx.fill()
                                        ctx.fillRect(9, 2, 2, 8)
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        var pf = root.mprisSourceRaw.length > 0 ? ("-p " + root.mprisSourceRaw + " ") : ""
                                        root.runDetachedShell("playerctl " + pf + "next")
                                    }
                                }
                            }
                        }
                    }
                }

                // Smart Connectivity & Focus Pill Toggles Card (entire row clickable)
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.87
                    borderAccent: Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

                        Repeater {
                            model: [
                                {
                                    key: "wifi",
                                    title: "Wi-Fi",
                                    icon: "network-wireless",
                                    sub: root.airplaneOn ? "Modo avión" : (root.wifiOn ? (root.wifiSsid || "Activado") : "Desactivado"),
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
                                    icon: "network-offline",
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
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 12
                                color: modelData.active ? Qt.rgba(0.22, 0.12, 0.44, 0.84) : Qt.rgba(0.10, 0.06, 0.22, 0.72)
                                border.width: 1
                                border.color: modelData.active ? modelData.accent : Qt.rgba(0.55, 0.45, 0.88, 0.35)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 9
                                    anchors.rightMargin: 9
                                    spacing: 10

                                    Rectangle {
                                        width: 34; height: 34; radius: 9
                                        color: Qt.rgba(modelData.active ? 0.45 : 0.16, 0.25, 0.55, 0.30)
                                        border.width: 1
                                        border.color: modelData.active ? modelData.accent : "#4C3B7A"

                                        IconImage {
                                            anchors.centerIn: parent
                                            source: Quickshell.iconPath(modelData.icon)
                                            implicitSize: 17
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: modelData.title
                                            color: Theme.textPrimary
                                            font.pixelSize: 13
                                            font.bold: true
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: modelData.sub
                                            color: modelData.active ? Theme.cyan : "#968EC4"
                                            font.pixelSize: 11
                                        }
                                    }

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
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (modelData.key === "wifi") root.toggleWifi()
                                        else if (modelData.key === "bt") root.toggleBluetooth()
                                        else if (modelData.key === "air") root.toggleAirplane()
                                        else root.toggleDnd()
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
