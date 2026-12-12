import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../config"
import "../components"

Item {
    id: root

    property string clockTime: "00:00"
    property string clockDate: ""
    property int cpuPct: 20
    property int ramPct: 55
    property int tempC: 48
    property int batteryPct: 85
    property bool onAc: true
    property int storagePct: 30
    property string storageLabel: "—"
    property int volumePct: 68
    property int brightnessPct: 80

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
            "echo \"$CPU|$RAM|$TEMP|$BAT|$AC|$DISK|$VOL|$BRI|$W|$SSID|$BT|$BTDEV|$MSTAT|$MTITLE|$MARTIST\""
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.split("|")
                if (p.length < 15) return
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
                if (p[13]) root.mprisTitle = p[13]
                if (p[14]) root.mprisArtist = p[14]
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
            var h = now.getHours()
            var m = now.getMinutes()
            root.clockTime = (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m
            root.clockDate = Qt.formatDate(now, "ddd, d MMM yyyy")
        }
    }

    Timer {
        interval: 2500
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: telemetryReader.running = true
    }

    function launchDetached(cmd) {
        actionRunner.command = ["sh", "-c", "nohup " + cmd + " >/dev/null 2>&1 &"]
        actionRunner.running = true
    }

    function setVolume(pct) {
        root.volumePct = Math.max(0, Math.min(100, pct))
        actionRunner.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (root.volumePct / 100).toFixed(2)]
        actionRunner.running = true
    }

    function setBrightness(pct) {
        root.brightnessPct = Math.max(5, Math.min(100, pct))
        actionRunner.command = ["brightnessctl", "set", root.brightnessPct + "%"]
        actionRunner.running = true
    }

    function toggleDnd() {
        root.dndOn = !root.dndOn
        actionRunner.command = [
            "sh", "-c",
            "qdbus6 org.freedesktop.Notifications /org/freedesktop/Notifications org.kde.Notifications.Inhibit 'minato' 'DND' 2>/dev/null || " +
            "notify-send 'MINATO' '" + (root.dndOn ? "No molestar activado" : "No molestar desactivado") + "'"
        ]
        actionRunner.running = true
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // Column 1: Clock + Quick Volume/Brightness + CPU/RAM/Temp + Battery
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            GlassPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 112
                borderAccent: Theme.cyan

                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.clockTime; color: Theme.textPrimary; font.pixelSize: 34; font.bold: true }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.clockDate; color: Theme.textSecondary; font.pixelSize: 11 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "MINATO NEON"; color: Theme.cyan; font.pixelSize: 9; font.bold: true }
                }

                Rectangle {
                    anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 8
                    width: 28; height: 28; radius: 8
                    color: Theme.bgElevated; border.width: 1; border.color: Theme.cyan
                    Text { anchors.centerIn: parent; text: "📷"; font.pixelSize: 12 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.launchDetached("spectacle") }
                }
            }

            // Dual Sliders: Volume & Brightness
            GlassPanel {
                Layout.fillWidth: true
                height: 78
                borderAccent: Theme.violet
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Volumen: " + root.volumePct + "%"; color: Theme.cyan; font.pixelSize: 11; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Rectangle { width: 26; height: 20; radius: 6; color: Theme.bgElevated; Text { anchors.centerIn: parent; text: "-"; color: Theme.textPrimary } MouseArea { anchors.fill: parent; onClicked: root.setVolume(root.volumePct - 5) } }
                        Rectangle { width: 26; height: 20; radius: 6; color: Theme.bgElevated; Text { anchors.centerIn: parent; text: "+"; color: Theme.textPrimary } MouseArea { anchors.fill: parent; onClicked: root.setVolume(root.volumePct + 5) } }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Brillo: " + root.brightnessPct + "%"; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Rectangle { width: 26; height: 20; radius: 6; color: Theme.bgElevated; Text { anchors.centerIn: parent; text: "-"; color: Theme.textPrimary } MouseArea { anchors.fill: parent; onClicked: root.setBrightness(root.brightnessPct - 5) } }
                        Rectangle { width: 26; height: 20; radius: 6; color: Theme.bgElevated; Text { anchors.centerIn: parent; text: "+"; color: Theme.textPrimary } MouseArea { anchors.fill: parent; onClicked: root.setBrightness(root.brightnessPct + 5) } }
                    }
                }
            }

            // CPU / RAM / Temp -> click launches plasma-systemmonitor
            GlassPanel {
                Layout.fillWidth: true
                height: 72
                borderAccent: Theme.cyan
                RowLayout {
                    anchors.fill: parent; anchors.margins: 10
                    Column { Layout.fillWidth: true; Text { text: "CPU"; color: Theme.textSecondary; font.pixelSize: 10 } Text { text: root.cpuPct + "%"; color: Theme.cyan; font.pixelSize: 15; font.bold: true } }
                    Column { Layout.fillWidth: true; Text { text: "RAM"; color: Theme.textSecondary; font.pixelSize: 10 } Text { text: root.ramPct + "%"; color: Theme.violet; font.pixelSize: 15; font.bold: true } }
                    Column { Layout.fillWidth: true; Text { text: "Temp"; color: Theme.textSecondary; font.pixelSize: 10 } Text { text: root.tempC + "°C"; color: Theme.magenta; font.pixelSize: 15; font.bold: true } }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.launchDetached("plasma-systemmonitor") }
            }

            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.magenta
                Column {
                    anchors.centerIn: parent; spacing: 2
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Batería: " + root.batteryPct + "%"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.onAc ? "Conectada a corriente" : "En batería"; color: Theme.cyan; font.pixelSize: 10 }
                }
            }
        }

        // Column 2: Weather + Storage (click -> Dolphin)
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            GlassPanel {
                Layout.fillWidth: true
                height: 96
                borderAccent: Theme.cyan
                Column {
                    anchors.centerIn: parent; spacing: 2
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.weatherTemp + " · Nobol, EC"; color: Theme.textPrimary; font.pixelSize: 16; font.bold: true }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.weatherDesc; color: Theme.cyan; font.pixelSize: 11 }
                }
            }

            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.violet
                Column {
                    anchors.centerIn: parent; spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Almacenamiento: " + root.storagePct + "%"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.storageLabel; color: Theme.textSecondary; font.pixelSize: 11 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Toca para abrir Dolphin ↗"; color: Theme.cyan; font.pixelSize: 10 }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.launchDetached("dolphin") }
            }
        }

        // Column 3: Mini Player + Smart System Toggles
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            GlassPanel {
                Layout.fillWidth: true
                height: 110
                borderAccent: Theme.violet
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 4
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: root.mprisTitle; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: root.mprisArtist; color: Theme.textSecondary; font.pixelSize: 11 }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter; spacing: 14
                        Rectangle { width: 30; height: 30; radius: 15; color: Theme.bgElevated; Text { anchors.centerIn: parent; text: "⏮"; color: Theme.cyan } MouseArea { anchors.fill: parent; onClicked: { actionRunner.command = ["playerctl", "previous"]; actionRunner.running = true } } }
                        Rectangle { width: 34; height: 34; radius: 17; color: Theme.violet; Text { anchors.centerIn: parent; text: root.mprisPlaying ? "⏸" : "▶"; color: "#FFFFFF" } MouseArea { anchors.fill: parent; onClicked: { actionRunner.command = ["playerctl", "play-pause"]; actionRunner.running = true } } }
                        Rectangle { width: 30; height: 30; radius: 15; color: Theme.bgElevated; Text { anchors.centerIn: parent; text: "⏭"; color: Theme.cyan } MouseArea { anchors.fill: parent; onClicked: { actionRunner.command = ["playerctl", "next"]; actionRunner.running = true } } }
                    }
                }
            }

            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.cyan
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6

                    Repeater {
                        model: [
                            { key: "wifi", title: "Wi-Fi", sub: root.airplaneOn ? "Modo avión" : (root.wifiOn ? (root.wifiSsid || "Activado") : "Apagado"), active: root.wifiOn && !root.airplaneOn },
                            { key: "bt", title: "Bluetooth", sub: root.btOn ? (root.btDeviceName || "Activado") : "Apagado", active: root.btOn },
                            { key: "air", title: "Modo Avión", sub: root.airplaneOn ? "Activado" : "Desactivado", active: root.airplaneOn },
                            { key: "dnd", title: "No molestar", sub: root.dndOn ? "Silenciado" : "Desactivado", active: root.dndOn }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                            color: modelData.active ? Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.28) : Theme.bgElevated
                            border.width: 1; border.color: modelData.active ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.4)
                            RowLayout {
                                anchors.fill: parent; anchors.margins: 8
                                Column {
                                    Layout.fillWidth: true
                                    Text { text: modelData.title; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                                    Text { width: 140; elide: Text.ElideRight; text: modelData.sub; color: modelData.active ? Theme.cyan : Theme.textMuted; font.pixelSize: 10 }
                                }
                                Text { text: modelData.active ? "ON" : "OFF"; color: modelData.active ? Theme.emerald : Theme.textMuted; font.pixelSize: 11; font.bold: true }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.key === "wifi") {
                                        actionRunner.command = ["nmcli", "radio", "wifi", root.wifiOn ? "off" : "on"]
                                        actionRunner.running = true
                                    } else if (modelData.key === "bt") {
                                        actionRunner.command = ["bluetoothctl", "power", root.btOn ? "off" : "on"]
                                        actionRunner.running = true
                                    } else if (modelData.key === "air") {
                                        root.airplaneOn = !root.airplaneOn
                                        actionRunner.command = ["nmcli", "radio", "all", root.airplaneOn ? "off" : "on"]
                                        actionRunner.running = true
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
