import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "config"
import "components"

Item {
    id: root

    property bool wifiOn: true
    property bool airplaneOn: false
    property bool hotspotOn: false
    property string activeSsid: ""
    property string activeBand: "5 GHz"
    property int signalPct: 0
    property string localIp: "—"
    property string gatewayIp: "—"
    property string savedPassword: ""
    property bool revealPassword: false
    property string dnsPreset: "auto"
    property string pingMs: "—"
    property string viewMode: "networks"
    property string filterMode: "all"
    property var networks: []

    property bool pwdPromptOpen: false
    property string pwdTargetSsid: ""
    property string pwdInput: ""
    property string manualPwdInput: ""

    property bool hiddenOpen: false
    property string hiddenSsid: ""
    property string hiddenPwd: ""

    Process {
        id: nmRunner
        running: false
        onExited: refreshAll()
    }

    Process {
        id: radioReader
        command: [
            "sh", "-c",
            "W=$(nmcli radio wifi 2>/dev/null | tr -d '\\n'); " +
            "H=$(nmcli -t -f NAME connection show --active 2>/dev/null | grep -E '^(MINATO-Hotspot|Hotspot)$' | head -n1); " +
            "echo \"$W|$H\""
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.trim().split("|")
                root.wifiOn = (parts[0] === "enabled")
                root.hotspotOn = (parts.length > 1 && parts[1].length > 0)
            }
        }
    }

    Process {
        id: wifiScanner
        command: [
            "sh", "-c",
            "nmcli -t -f IN-USE,SSID,SIGNAL,FREQ,SECURITY device wifi list --rescan no 2>/dev/null | head -n 16"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split("\n")
                var parsed = []
                var foundActive = ""
                var foundSig = 0
                var foundBand = "5 GHz"

                for (var i = 0; i < lines.length; i++) {
                    var row = lines[i].trim()
                    if (!row) continue
                    var parts = row.split(":")
                    if (parts.length < 4) continue
                    var inUse = (parts[0] === "*")
                    var ssid = parts[1]
                    if (!ssid) continue
                    var sig = parseInt(parts[2]) || 0
                    var freq = parseInt(parts[3]) || 2412
                    var sec = parts.slice(4).join(":")
                    var band = freq >= 4900 ? "5 GHz" : "2.4 GHz"
                    if (inUse) {
                        foundActive = ssid
                        foundSig = sig
                        foundBand = band
                    }
                    parsed.push({
                        ssid: ssid,
                        signal: sig,
                        freq: freq,
                        band: band,
                        secured: (sec && sec !== "--"),
                        inuse: inUse
                    })
                }
                root.networks = parsed
                root.activeSsid = foundActive
                root.signalPct = foundSig
                root.activeBand = foundBand
                if (foundActive.length > 0) {
                    detailsReader.running = true
                    passwordReader.running = true
                }
            }
        }
    }

    Process {
        id: detailsReader
        command: [
            "sh", "-c",
            "DEV=$(nmcli -t -f DEVICE,TYPE,STATE device | grep ':wifi:connected' | cut -d: -f1 | head -n1); " +
            "if [ -n \"$DEV\" ]; then echo \"$(nmcli -g IP4.ADDRESS device show \"$DEV\" | head -n1)|$(nmcli -g IP4.GATEWAY device show \"$DEV\" | head -n1)\"; fi"
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.trim().split("|")
                if (parts[0]) root.localIp = parts[0].split("/")[0]
                if (parts[1]) root.gatewayIp = parts[1]
            }
        }
    }

    Process {
        id: passwordReader
        command: [
            "sh", "-c",
            "if [ -n \"" + root.activeSsid + "\" ]; then " +
            "nmcli -s -g 802-11-wireless-security.psk connection show \"" + root.activeSsid + "\" 2>/dev/null; fi"
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                root.savedPassword = line.trim()
            }
        }
    }

    Process {
        id: pingRunner
        command: [
            "sh", "-c",
            "ping -c 1 -W 2 1.1.1.1 2>/dev/null | sed -n 's/.*time=\\([0-9.]*\\) ms.*/\\1 ms/p'"
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                if (line.trim().length > 0) root.pingMs = line.trim()
            }
        }
    }

    Timer {
        interval: 4000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: refreshAll()
    }

    function refreshAll() {
        radioReader.running = true
        wifiScanner.running = true
    }

    function rescanWifi() {
        nmRunner.command = ["nmcli", "device", "wifi", "rescan"]
        nmRunner.running = true
    }

    function toggleWifi() {
        var next = !root.wifiOn
        nmRunner.command = ["nmcli", "radio", "wifi", next ? "on" : "off"]
        nmRunner.running = true
    }

    function toggleAirplane() {
        var next = !root.airplaneOn
        root.airplaneOn = next
        nmRunner.command = ["nmcli", "radio", "all", next ? "off" : "on"]
        nmRunner.running = true
    }

    function connectTo(ssid, pwd, isHidden) {
        var cmd = ["nmcli", "device", "wifi", "connect", ssid]
        if (pwd && pwd.length > 0) {
            cmd.push("password")
            cmd.push(pwd)
        }
        if (isHidden) {
            cmd.push("hidden")
            cmd.push("yes")
        }
        nmRunner.command = cmd
        nmRunner.running = true
    }

    function saveManualPassword(ssid, pwd) {
        if (!ssid || pwd.length < 4) return
        root.savedPassword = pwd
        nmRunner.command = ["nmcli", "connection", "modify", ssid, "wifi-sec.psk", pwd]
        nmRunner.running = true
    }

    function forgetNetwork(ssid) {
        if (!ssid) return
        nmRunner.command = ["nmcli", "connection", "delete", ssid]
        nmRunner.running = true
    }

    function setDns(preset) {
        root.dnsPreset = preset
        if (!root.activeSsid) return
        if (preset === "auto") {
            nmRunner.command = ["sh", "-c", "nmcli connection modify \"" + root.activeSsid + "\" ipv4.ignore-auto-dns no ipv4.dns \"\" && nmcli connection up \"" + root.activeSsid + "\""]
        } else {
            var dns = preset === "cloudflare" ? "1.1.1.1 1.0.0.1" : "8.8.8.8 8.8.4.4"
            nmRunner.command = ["sh", "-c", "nmcli connection modify \"" + root.activeSsid + "\" ipv4.ignore-auto-dns yes ipv4.dns \"" + dns + "\" && nmcli connection up \"" + root.activeSsid + "\""]
        }
        nmRunner.running = true
    }

    function toggleHotspot() {
        var next = !root.hotspotOn
        root.hotspotOn = next
        if (next) {
            nmRunner.command = [
                "sh", "-c",
                "IFACE=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2==\"wifi\"{print $1; exit}'); " +
                "nmcli device wifi hotspot ifname \"$IFACE\" con-name MINATO-Hotspot ssid MINATO-Hotspot password minato2026 && " +
                "notify-send 'MINATO Zona Wi-Fi' 'Activa: MINATO-Hotspot (clave: minato2026)'"
            ]
        } else {
            nmRunner.command = [
                "sh", "-c",
                "nmcli connection down MINATO-Hotspot 2>/dev/null || nmcli connection down Hotspot 2>/dev/null || true"
            ]
        }
        nmRunner.running = true
    }

    function copySavedPassword() {
        if (!root.savedPassword) return
        nmRunner.command = [
            "sh", "-c",
            "printf '%s' '" + root.savedPassword.replace(/'/g, "'\\''") + "' | (wl-copy 2>/dev/null || xclip -selection clipboard 2>/dev/null || true)"
        ]
        nmRunner.running = true
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0822"
        border.width: 1
        border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.72)

        Image {
            anchors.fill: parent
            source: "wifi.png"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.34
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.05, 0.03, 0.14, 0.58)
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

        // Left Status & Telemetry Panel
        GlassPanel {
            Layout.preferredWidth: 230
            Layout.fillHeight: true
            borderAccent: Theme.cyan

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Interruptor Wi-Fi"; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        width: 44; height: 22; radius: 11
                        color: root.wifiOn ? Theme.cyan : Theme.bgElevated
                        border.width: 1; border.color: Theme.textPrimary
                        Rectangle {
                            width: 16; height: 16; radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.wifiOn ? 25 : 3
                            color: "#FFFFFF"
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleWifi() }
                    }
                }

                Column {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 2
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.activeSsid.length > 0 ? root.activeSsid : (root.wifiOn ? "Desconectado" : "Apagado")
                        color: Theme.textPrimary
                        font.pixelSize: 15
                        font.bold: true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.activeSsid.length > 0 ? (root.signalPct + "% · " + root.activeBand) : "Sin enlace"
                        color: root.activeSsid.length > 0 ? Theme.emerald : Theme.textMuted
                        font.pixelSize: 11
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Rectangle {
                        Layout.fillWidth: true; height: 30; radius: 8
                        color: Theme.bgElevated
                        border.width: 1; border.color: Theme.violet
                        Text { anchors.centerIn: parent; text: "Desconectar"; color: Theme.textPrimary; font.pixelSize: 11 }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.activeSsid) { nmRunner.command = ["nmcli", "connection", "down", root.activeSsid]; nmRunner.running = true }
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 30; radius: 8
                        color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.16)
                        border.width: 1; border.color: Theme.cyan
                        Text { anchors.centerIn: parent; text: "Ver clave"; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                passwordReader.running = true
                                root.viewMode = "vault"
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                GlassPanel {
                    Layout.fillWidth: true
                    height: 92
                    cornerRadius: 12
                    borderAccent: Theme.violet
                    Column {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4
                        Text { text: "IP: " + root.localIp; color: Theme.textPrimary; font.pixelSize: 11 }
                        Text { text: "Puerta: " + root.gatewayIp; color: Theme.textSecondary; font.pixelSize: 11 }
                        RowLayout {
                            width: parent.width
                            Text { text: "Ping: " + root.pingMs; color: Theme.emerald; font.pixelSize: 11; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 48; height: 20; radius: 6
                                color: Theme.bgElevated; border.width: 1; border.color: Theme.cyan
                                Text { anchors.centerIn: parent; text: "Medir"; color: Theme.cyan; font.pixelSize: 10 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pingRunner.running = true }
                            }
                        }
                    }
                }
            }
        }

        // Right Column: Networks / Password Vault + Bottom Controls
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.violet

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "networks", label: "Redes" },
                                { id: "vault", label: "Claves y Detalles" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: 116; height: 28; radius: 8
                                color: root.viewMode === modelData.id ? Theme.bgElevated : "transparent"
                                border.width: root.viewMode === modelData.id ? 1 : 0
                                border.color: Theme.cyan
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: root.viewMode === modelData.id ? Theme.cyan : Theme.textSecondary
                                    font.pixelSize: 11; font.bold: true
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.viewMode = modelData.id }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 72; height: 28; radius: 8
                            color: Theme.bgElevated; border.width: 1; border.color: Theme.violet
                            Text { anchors.centerIn: parent; text: "+ Oculta"; color: Theme.textPrimary; font.pixelSize: 11 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.hiddenOpen = true }
                        }

                        Rectangle {
                            width: 82; height: 28; radius: 8
                            color: Theme.bgElevated; border.width: 1; border.color: Theme.cyan
                            Text { anchors.centerIn: parent; text: "Actualizar"; color: Theme.textPrimary; font.pixelSize: 11 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.rescanWifi() }
                        }
                    }

                    // Networks List View
                    ListView {
                        visible: root.viewMode === "networks" && !root.pwdPromptOpen && !root.hiddenOpen
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        model: root.networks
                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 40
                            radius: 10
                            color: modelData.inuse ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.2) : "transparent"
                            border.width: modelData.inuse ? 1 : 0
                            border.color: Theme.cyan

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 8
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: modelData.ssid
                                    color: Theme.textPrimary
                                    font.pixelSize: 12
                                    font.bold: modelData.inuse
                                }
                                Text {
                                    text: modelData.band + " · " + modelData.signal + "%"
                                    color: Theme.textSecondary
                                    font.pixelSize: 10
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.inuse) return
                                    if (modelData.secured) {
                                        root.pwdTargetSsid = modelData.ssid
                                        root.pwdInput = ""
                                        root.pwdPromptOpen = true
                                    } else {
                                        root.connectTo(modelData.ssid, "", false)
                                    }
                                }
                            }
                        }
                    }

                    // Password Vault & DNS View
                    ColumnLayout {
                        visible: root.viewMode === "vault" && !root.pwdPromptOpen && !root.hiddenOpen
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        Text {
                            text: "Contraseña guardada (" + (root.activeSsid || "Sin red activa") + "):"
                            color: Theme.cyan; font.pixelSize: 12; font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Rectangle {
                                Layout.fillWidth: true; height: 34; radius: 8
                                color: Theme.bgDeep; border.width: 1; border.color: Theme.cyan
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left; anchors.leftMargin: 10
                                    text: root.savedPassword.length > 0
                                        ? (root.revealPassword ? root.savedPassword : "••••••••••••")
                                        : "No encontrada en NetworkManager"
                                    color: Theme.textPrimary; font.pixelSize: 12
                                }
                            }
                            Rectangle {
                                width: 70; height: 34; radius: 8; color: Theme.bgElevated; border.width: 1; border.color: Theme.cyan
                                Text { anchors.centerIn: parent; text: root.revealPassword ? "Ocultar" : "Ver"; color: Theme.textPrimary; font.pixelSize: 11 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.revealPassword = !root.revealPassword }
                            }
                            Rectangle {
                                width: 66; height: 34; radius: 8; color: Theme.bgElevated; border.width: 1; border.color: Theme.violet
                                Text { anchors.centerIn: parent; text: "Copiar"; color: Theme.textPrimary; font.pixelSize: 11 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.copySavedPassword() }
                            }
                        }

                        // DNS Switcher + Forget
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { text: "DNS:"; color: Theme.textSecondary; font.pixelSize: 11 }
                            Repeater {
                                model: [
                                    { id: "auto", label: "Auto" },
                                    { id: "cloudflare", label: "1.1.1.1" },
                                    { id: "google", label: "8.8.8.8" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: 64; height: 26; radius: 6
                                    color: root.dnsPreset === modelData.id ? Theme.violet : Theme.bgElevated
                                    Text { anchors.centerIn: parent; text: modelData.label; color: Theme.textPrimary; font.pixelSize: 10; font.bold: true }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setDns(modelData.id) }
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 92; height: 26; radius: 6
                                color: Qt.rgba(Theme.danger.r, Theme.danger.g, Theme.danger.b, 0.25)
                                border.width: 1; border.color: Theme.danger
                                Text { anchors.centerIn: parent; text: "Olvidar red"; color: Theme.textPrimary; font.pixelSize: 10; font.bold: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.forgetNetwork(root.activeSsid) }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // Password Prompt for New Network
                    ColumnLayout {
                        visible: root.pwdPromptOpen
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8
                        Item { Layout.fillHeight: true }
                        Text { Layout.alignment: Qt.AlignHCenter; text: "Contraseña para " + root.pwdTargetSsid; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter; width: 280; height: 36; radius: 8
                            color: Theme.bgDeep; border.width: 1; border.color: Theme.cyan
                            TextInput {
                                anchors.fill: parent; anchors.margins: 8
                                color: Theme.textPrimary; font.pixelSize: 12
                                text: root.pwdInput
                                onTextChanged: root.pwdInput = text
                            }
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter; spacing: 8
                            Rectangle {
                                width: 96; height: 30; radius: 8; color: Theme.bgElevated
                                Text { anchors.centerIn: parent; text: "Cancelar"; color: Theme.textPrimary; font.pixelSize: 11 }
                                MouseArea { anchors.fill: parent; onClicked: root.pwdPromptOpen = false }
                            }
                            Rectangle {
                                width: 96; height: 30; radius: 8; color: Theme.violet; border.width: 1; border.color: Theme.cyan
                                Text { anchors.centerIn: parent; text: "Conectar"; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        root.connectTo(root.pwdTargetSsid, root.pwdInput, false)
                                        root.pwdPromptOpen = false
                                    }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // Hidden Network Connect Prompt
                    ColumnLayout {
                        visible: root.hiddenOpen
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8
                        Item { Layout.fillHeight: true }
                        Text { Layout.alignment: Qt.AlignHCenter; text: "Conectar a red oculta"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter; width: 280; height: 34; radius: 8
                            color: Theme.bgDeep; border.width: 1; border.color: Theme.cyan
                            TextInput {
                                anchors.fill: parent; anchors.margins: 8
                                color: Theme.textPrimary; font.pixelSize: 12
                                text: root.hiddenSsid
                                onTextChanged: root.hiddenSsid = text
                            }
                        }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter; width: 280; height: 34; radius: 8
                            color: Theme.bgDeep; border.width: 1; border.color: Theme.violet
                            TextInput {
                                anchors.fill: parent; anchors.margins: 8
                                color: Theme.textPrimary; font.pixelSize: 12
                                text: root.hiddenPwd
                                onTextChanged: root.hiddenPwd = text
                            }
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter; spacing: 8
                            Rectangle {
                                width: 96; height: 30; radius: 8; color: Theme.bgElevated
                                Text { anchors.centerIn: parent; text: "Cancelar"; color: Theme.textPrimary; font.pixelSize: 11 }
                                MouseArea { anchors.fill: parent; onClicked: root.hiddenOpen = false }
                            }
                            Rectangle {
                                width: 96; height: 30; radius: 8; color: Theme.violet; border.width: 1; border.color: Theme.cyan
                                Text { anchors.centerIn: parent; text: "Conectar"; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        root.connectTo(root.hiddenSsid, root.hiddenPwd, true)
                                        root.hiddenOpen = false
                                    }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
            }

            // Bottom Advanced Options Card
            GlassPanel {
                Layout.fillWidth: true
                height: 54
                borderAccent: Theme.cyan

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                        color: root.airplaneOn ? Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.35) : Theme.bgElevated
                        border.width: 1; border.color: root.airplaneOn ? Theme.violet : Theme.cyan
                        Text { anchors.centerIn: parent; text: "Modo Avión: " + (root.airplaneOn ? "ON" : "OFF"); color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleAirplane() }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                        color: root.hotspotOn ? Qt.rgba(Theme.emerald.r, Theme.emerald.g, Theme.emerald.b, 0.25) : Theme.bgElevated
                        border.width: 1; border.color: root.hotspotOn ? Theme.emerald : Theme.cyan
                        Text {
                            anchors.centerIn: parent
                            text: root.hotspotOn ? "Hotspot: MINATO-Hotspot · minato2026" : "Zona Wi-Fi: OFF"
                            color: Theme.textPrimary
                            font.pixelSize: 11
                            font.bold: true
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleHotspot() }
                    }
                }
            }
        }
    }
    }
}
