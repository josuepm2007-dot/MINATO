import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../theme"
import "../components"

Item {
    id: root

    property bool powered: true
    property bool discoverable: false
    property bool scanning: false
    property string expandedMac: ""
    property string searchTerm: ""
    property var pairedDevices: []
    property var availableDevices: []
    property var filteredAvailable: []
    property int connectedCount: 0
    property string primaryName: "Ninguno"
    property string primaryMac: ""
    property string primaryKind: "headphones"
    property int primaryBattery: -1
    property string statusMsg: ""
    property double lastInputMs: 0

    function markInput() {
        root.lastInputMs = Date.now()
    }

    function setStatus(msg) {
        root.statusMsg = msg
        statusTimer.restart()
    }

    function resolveKind(iconStr, nameStr) {
        var ic = (iconStr || "").toLowerCase()
        var nm = (nameStr || "").toLowerCase()
        if (ic.indexOf("headset") >= 0 || ic.indexOf("headphone") >= 0) return "headphones"
        if (ic.indexOf("speaker") >= 0 || ic.indexOf("audio-card") >= 0) return "speaker"
        if (ic.indexOf("keyboard") >= 0) return "keyboard"
        if (ic.indexOf("mouse") >= 0) return "mouse"
        if (ic.indexOf("gaming") >= 0 || ic.indexOf("joystick") >= 0) return "gamepad"
        if (ic.indexOf("phone") >= 0) return "phone"
        if (ic.indexOf("computer") >= 0 || ic.indexOf("laptop") >= 0) return "computer"

        if (/(wh-|wf-|buds|airpods|headset|headphone|earbud|auricular|freebuds|jabra|sony|bose|beats|kz|qcy)/.test(nm)) return "headphones"
        if (/(jbl|flip|charge|boom|speaker|altavoz|soundbar|echo|alexa|marshall)/.test(nm)) return "speaker"
        if (/(keychron|keyboard|teclado|mx keys|k2|k3|anne pro)/.test(nm)) return "keyboard"
        if (/(mouse|raton|ratón|mx master|anywhere|viper|deathadder|g502|g305)/.test(nm)) return "mouse"
        if (/(dualsense|dualshock|xbox|gamepad|controller|joy-con|8bitdo|mando|pro controller)/.test(nm)) return "gamepad"
        if (/(pixel|iphone|galaxy|redmi|xiaomi|poco|oneplus|motorola|huawei|oppo|realme|joss|phone|celular)/.test(nm)) return "phone"
        if (/(laptop|desktop|thinkpad|macbook|xtratech|pc-|notebook)/.test(nm)) return "computer"
        return "bluetooth"
    }

    function applyFilter() {
        var q = (root.searchTerm || "").trim().toLowerCase()
        if (!q) {
            root.filteredAvailable = root.availableDevices
            return
        }
        var out = []
        for (var i = 0; i < root.availableDevices.length; i++) {
            var d = root.availableDevices[i]
            if (d.name.toLowerCase().indexOf(q) >= 0 || d.mac.toLowerCase().indexOf(q) >= 0) {
                out.push(d)
            }
        }
        root.filteredAvailable = out
    }

    Timer {
        id: statusTimer
        interval: 3200
        repeat: false
        onTriggered: root.statusMsg = ""
    }

    Process {
        id: btRunner
        running: false
        onExited: {
            if (!btReader.running) btReader.running = true
        }
    }

    Process {
        id: btScanner
        command: ["sh", "-c", "export LC_ALL=C; bluetoothctl --timeout 8 scan on >/dev/null 2>&1 || true"]
        running: false
        onExited: {
            root.scanning = false
            if (!btReader.running) btReader.running = true
        }
    }

    Process {
        id: btReader
        command: [
            "sh", "-c",
            "export LC_ALL=C; " +
            "SHOW=$(bluetoothctl show 2>/dev/null | sed 's/\\x1b\\[[0-9;]*m//g'); " +
            "PWR=$(printf '%s\\n' \"$SHOW\" | awk '/Powered:/{print $2; exit}'); " +
            "DISC=$(printf '%s\\n' \"$SHOW\" | awk '/Discoverable:/{print $2; exit}'); " +
            "[ -z \"$PWR\" ] && PWR='no'; [ -z \"$DISC\" ] && DISC='no'; " +
            "echo \"META|$PWR|$DISC\"; " +
            "bluetoothctl devices 2>/dev/null | sed 's/\\x1b\\[[0-9;]*m//g' | while IFS= read -r LINE || [ -n \"$LINE\" ]; do " +
            "  set -- $LINE; " +
            "  [ \"$1\" = \"Device\" ] || continue; " +
            "  MAC=\"$2\"; shift 2; NAME=\"$*\"; " +
            "  [ -n \"$MAC\" ] || continue; " +
            "  INFO=$(bluetoothctl info \"$MAC\" 2>/dev/null | sed 's/\\x1b\\[[0-9;]*m//g'); " +
            "  PAIRED=$(printf '%s\\n' \"$INFO\" | awk '/Paired:/{print $2; exit}'); " +
            "  CONN=$(printf '%s\\n' \"$INFO\" | awk '/Connected:/{print $2; exit}'); " +
            "  TRUST=$(printf '%s\\n' \"$INFO\" | awk '/Trusted:/{print $2; exit}'); " +
            "  BAT=$(printf '%s\\n' \"$INFO\" | sed -n 's/.*Battery Percentage:.*(\\([0-9]*\\)).*/\\1/p' | head -n1); " +
            "  [ -z \"$BAT\" ] && BAT=-1; " +
            "  ICON=$(printf '%s\\n' \"$INFO\" | awk '/Icon:/{print $2; exit}'); " +
            "  RSSI=$(printf '%s\\n' \"$INFO\" | awk '/RSSI:/{print $2; exit}'); " +
            "  echo \"DEV|$MAC|$NAME|$PAIRED|$CONN|$TRUST|$BAT|$ICON|$RSSI\"; " +
            "done"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split("\n")
                var paired = []
                var avail = []
                var connCount = 0
                var pName = "Ninguno"
                var pMac = ""
                var pKind = "headphones"
                var pBat = -1
                var fresh = (Date.now() - root.lastInputMs) > 1800

                for (var i = 0; i < lines.length; i++) {
                    var row = lines[i].trim()
                    if (!row) continue
                    var p = row.split("|")
                    if (p[0] === "META") {
                        if (fresh) {
                            root.powered = (p[1] === "yes")
                            root.discoverable = (p[2] === "yes")
                        }
                    } else if (p[0] === "DEV" && p.length >= 8) {
                        var isPaired = (p[3] === "yes")
                        var isConn = (p[4] === "yes")
                        var dName = (p[2] && p[2].length > 0) ? p[2] : p[1]
                        var dIcon = p[7] || ""
                        var dKind = root.resolveKind(dIcon, dName)
                        var dRssi = p.length >= 9 ? (p[8] || "") : ""
                        var item = {
                            mac: p[1],
                            name: dName,
                            paired: isPaired,
                            connected: isConn,
                            trusted: (p[5] === "yes"),
                            battery: parseInt(p[6]),
                            icon: dIcon,
                            kind: dKind,
                            rssi: dRssi
                        }
                        if (isPaired) {
                            paired.push(item)
                            if (isConn) {
                                connCount += 1
                                if (pMac === "") {
                                    pName = item.name
                                    pMac = item.mac
                                    pKind = item.kind
                                    pBat = item.battery
                                }
                            }
                        } else {
                            avail.push(item)
                        }
                    }
                }
                paired.sort(function(a, b) { return (b.connected ? 1 : 0) - (a.connected ? 1 : 0) })
                root.pairedDevices = paired
                root.availableDevices = avail
                root.applyFilter()
                root.connectedCount = connCount
                root.primaryName = pName
                root.primaryMac = pMac
                root.primaryKind = pKind
                root.primaryBattery = pBat
            }
        }
    }

    Timer {
        interval: 3000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!btReader.running)
                btReader.running = true
        }
    }

    Timer {
        interval: 1400
        running: root.visible && root.scanning
        repeat: true
        onTriggered: {
            if (!btReader.running)
                btReader.running = true
        }
    }

    function togglePower() {
        root.markInput()
        root.powered = !root.powered
        var target = root.powered ? "on" : "off"
        if (!root.powered) root.scanning = false
        Quickshell.execDetached([
            "sh", "-c",
            "export LC_ALL=C; " +
            (root.powered ? "rfkill unblock bluetooth 2>/dev/null || true; " : "") +
            "bluetoothctl power " + target
        ])
        root.setStatus(root.powered ? "Bluetooth encendido" : "Bluetooth apagado")
    }

    function toggleDiscoverable() {
        if (!root.powered) return
        root.markInput()
        root.discoverable = !root.discoverable
        Quickshell.execDetached([
            "sh", "-c",
            "export LC_ALL=C; bluetoothctl discoverable-timeout 120 && bluetoothctl discoverable " + (root.discoverable ? "on" : "off")
        ])
        root.setStatus(root.discoverable ? "Equipo visible por 2 minutos" : "Visibilidad oculta")
    }

    function startScan() {
        if (!root.powered || root.scanning) return
        root.scanning = true
        root.setStatus("Buscando dispositivos cercanos…")
        btScanner.running = true
    }

    function connectDevice(mac) {
        root.setStatus("Conectando…")
        btRunner.command = [
            "sh", "-c",
            "export LC_ALL=C; " +
            "bluetoothctl pair '" + mac + "' >/dev/null 2>&1 || true; " +
            "bluetoothctl trust '" + mac + "' >/dev/null 2>&1 || true; " +
            "bluetoothctl connect '" + mac + "'"
        ]
        btRunner.running = true
    }

    function disconnectDevice(mac) {
        root.setStatus("Desconectando…")
        btRunner.command = ["bluetoothctl", "disconnect", mac]
        btRunner.running = true
    }

    function forgetDevice(mac) {
        root.expandedMac = ""
        root.setStatus("Dispositivo eliminado")
        btRunner.command = ["bluetoothctl", "remove", mac]
        btRunner.running = true
    }

    function toggleTrust(mac, currentlyTrusted) {
        btRunner.command = ["bluetoothctl", currentlyTrusted ? "untrust" : "trust", mac]
        btRunner.running = true
    }

    function setAudioProfile(mac, mode) {
        var card = "bluez_card." + mac.replace(/:/g, "_")
        var profile = (mode === "a2dp") ? "a2dp-sink" : "headset-head-unit"
        Quickshell.execDetached([
            "sh", "-c",
            "export LC_ALL=C; " +
            "pactl set-card-profile '" + card + "' '" + profile + "' 2>/dev/null || " +
            "pactl set-card-profile '" + card + "' '" + (mode === "a2dp" ? "a2dp-sink-sbc" : "headset-head-unit-msbc") + "' 2>/dev/null || true"
        ])
        root.setStatus(mode === "a2dp" ? "Perfil A2DP HD aplicado" : "Perfil HFP Mic aplicado")
    }

    function openBtSettings() {
        Quickshell.execDetached(["sh", "-c", "kcmshell6 kcm_bluetooth >/dev/null 2>&1 || systemsettings kcm_bluetooth >/dev/null 2>&1 &"])
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#09041C"
        border.width: 1.5
        border.color: Theme.cyan

        Image {
            anchors.fill: parent
            source: "../../assets/backgrounds/blutu.png"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.78
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0.0, 0.32, 0.48, 0.24) }
                GradientStop { position: 0.5; color: Qt.rgba(0.05, 0.02, 0.14, 0.38) }
                GradientStop { position: 1.0; color: Qt.rgba(0.26, 0.08, 0.42, 0.48) }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 11
            spacing: 11

            // LEFT PANEL: Power Ring + Title + Discoverable + Active Primary + Actions
            GlassPanel {
                Layout.preferredWidth: 274
                Layout.minimumWidth: 274
                Layout.maximumWidth: 274
                Layout.fillHeight: true
                cornerRadius: 20
                surfaceOpacity: 0.88
                borderAccent: Theme.cyan

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 13
                    spacing: 8

                    // Power Ring + Status Header
                    Column {
                        Layout.fillWidth: true
                        spacing: 5

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 86; height: 86; radius: 43
                            color: root.powered ? Qt.rgba(0.09, 0.05, 0.26, 0.90) : Qt.rgba(0.11, 0.07, 0.23, 0.85)
                            border.width: 2
                            border.color: root.powered ? Theme.violet : "#4A4078"

                            Canvas {
                                anchors.fill: parent
                                visible: root.powered
                                Component.onCompleted: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.lineWidth = 3.8
                                    ctx.lineCap = "round"
                                    var grad = ctx.createLinearGradient(0, 0, width, height)
                                    grad.addColorStop(0, "#00E5FF")
                                    grad.addColorStop(1, "#B84DFF")
                                    ctx.beginPath()
                                    ctx.arc(width / 2, height / 2, 37, -Math.PI * 0.72, Math.PI * 0.35)
                                    ctx.strokeStyle = grad
                                    ctx.stroke()
                                }
                            }

                            BtDeviceIcon {
                                anchors.centerIn: parent
                                kind: "bluetooth"
                                iconSize: 34
                                iconColor: root.powered ? Theme.cyan : "#7870A8"
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.togglePower()
                            }
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "Bluetooth"
                            color: "#F4F0FF"
                            font.pixelSize: 20
                            font.bold: true
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 6
                            Rectangle {
                                width: 8; height: 8; radius: 4
                                anchors.verticalCenter: parent.verticalCenter
                                color: root.powered ? "#22E58B" : "#9C6BFF"
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.powered
                                    ? (root.connectedCount > 0 ? (root.connectedCount + " conectado" + (root.connectedCount > 1 ? "s" : "")) : "Activado")
                                    : "Desactivado"
                                color: root.powered ? "#22E58B" : "#B4AADF"
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }

                        Item { width: 1; height: 2 }

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 174; height: 27; radius: 14
                            opacity: root.powered ? 1.0 : 0.45
                            color: (root.discoverable && root.powered) ? Qt.rgba(0.0, 0.90, 1.0, 0.22) : Qt.rgba(0.11, 0.06, 0.28, 0.85)
                            border.width: 1
                            border.color: (root.discoverable && root.powered) ? Theme.cyan : "#7C4DFF"
                            Text {
                                anchors.centerIn: parent
                                text: (root.discoverable && root.powered) ? "Equipo visible (2m)" : "Hacer equipo visible"
                                color: (root.discoverable && root.powered) ? Theme.cyan : "#D6CCFF"
                                font.pixelSize: 11
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: root.powered ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: root.toggleDiscoverable()
                            }
                        }
                    }

                    // Active Primary Device Card (with device-specific identifying icon!)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 68
                        implicitHeight: 68
                        radius: 15
                        color: Qt.rgba(0.10, 0.06, 0.26, 0.90)
                        border.width: 1.5
                        border.color: root.primaryMac.length > 0 ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.78)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 11
                            anchors.rightMargin: 11
                            spacing: 10

                            Rectangle {
                                width: 34; height: 34; radius: 10
                                color: root.primaryMac.length > 0 ? Qt.rgba(0.0, 0.90, 1.0, 0.16) : Qt.rgba(0.72, 0.30, 1.0, 0.14)
                                border.width: 1
                                border.color: root.primaryMac.length > 0 ? Theme.cyan : Qt.rgba(0.72, 0.30, 1.0, 0.45)
                                BtDeviceIcon {
                                    anchors.centerIn: parent
                                    kind: root.primaryMac.length > 0 ? root.primaryKind : "headphones"
                                    iconSize: 18
                                    iconColor: root.primaryMac.length > 0 ? Theme.cyan : "#A79DD1"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: "Principal activo:"
                                    color: "#B4AADF"
                                    font.pixelSize: 10
                                }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: root.primaryName
                                    color: "#F4F0FF"
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: root.primaryMac.length > 0 ? "Conectado · Multipunto" : "Multipunto listo"
                                    color: root.primaryMac.length > 0 ? Theme.cyan : "#968EC4"
                                    font.pixelSize: 10
                                }
                            }

                            // Battery indicator when reported
                            Column {
                                visible: root.primaryBattery >= 0 && root.primaryMac.length > 0
                                spacing: 2
                                Layout.alignment: Qt.AlignVCenter
                                Rectangle {
                                    width: 30; height: 13; radius: 3
                                    color: "transparent"
                                    border.width: 1; border.color: "#22E58B"
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        anchors.margins: 2
                                        width: Math.max(2, (parent.width - 4) * Math.max(0, Math.min(100, root.primaryBattery)) / 100.0)
                                        radius: 1
                                        color: "#22E58B"
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.primaryBattery + "%"
                                    color: "#F4F0FF"
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // Primary Action Button
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 35
                        implicitHeight: 35
                        radius: 17
                        border.width: 1.5
                        border.color: Theme.cyan
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#6D3BFF" }
                            GradientStop { position: 1.0; color: "#B84DFF" }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: root.primaryMac.length > 0
                                ? ("Desconectar " + root.primaryName.split(" ")[0])
                                : (root.powered ? "Apagar Bluetooth" : "Encender Bluetooth")
                            color: "#FFFFFF"
                            font.pixelSize: 12
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.primaryMac.length > 0) root.disconnectDevice(root.primaryMac)
                                else root.togglePower()
                            }
                        }
                    }

                    // Scan Button
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 35
                        implicitHeight: 35
                        radius: 17
                        opacity: root.powered ? 1.0 : 0.48
                        color: Qt.rgba(0.10, 0.06, 0.26, 0.88)
                        border.width: 1.5
                        border.color: Theme.violet
                        Text {
                            anchors.centerIn: parent
                            text: root.scanning ? "Buscando…" : "Buscar dispositivos"
                            color: "#F4F0FF"
                            font.pixelSize: 12
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: root.powered ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.startScan()
                        }
                    }

                    Text {
                        visible: root.statusMsg.length > 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: root.statusMsg
                        color: Theme.cyan
                        font.pixelSize: 10
                    }
                }
            }

            // RIGHT COLUMN: Dispositivos emparejados + Disponibles
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                // Top Card: Dispositivos emparejados
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 20
                    surfaceOpacity: 0.88
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 11
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7

                            IconImage { source: Quickshell.iconPath("emblem-symbolic-link"); implicitSize: 15 }
                            Text {
                                text: "Dispositivos emparejados"
                                color: "#F4F0FF"
                                font.pixelSize: 13
                                font.bold: true
                            }
                            Rectangle {
                                width: pairedBadgeTxt.implicitWidth + 12
                                height: 19
                                radius: 6
                                color: Qt.rgba(1, 1, 1, 0.10)
                                border.width: 1
                                border.color: Qt.rgba(0.0, 0.90, 1.0, 0.35)
                                Text {
                                    id: pairedBadgeTxt
                                    anchors.centerIn: parent
                                    text: root.connectedCount + "/" + root.pairedDevices.length
                                    color: Theme.cyan
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 82; height: 22; radius: 7
                                color: manageMa.containsMouse ? Qt.rgba(0.0, 0.90, 1.0, 0.16) : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "Gestionar ›"
                                    color: Theme.cyan
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                MouseArea {
                                    id: manageMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.openBtSettings()
                                }
                            }
                        }

                        // Empty state when no paired devices
                        Item {
                            visible: root.pairedDevices.length === 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Text {
                                anchors.centerIn: parent
                                text: "No hay dispositivos emparejados"
                                color: "#B4AADF"
                                font.pixelSize: 12
                            }
                        }

                        ListView {
                            visible: root.pairedDevices.length > 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: root.pairedDevices
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool expanded: root.expandedMac === modelData.mac
                                readonly property bool isConn: root.powered && modelData.connected
                                width: ListView.view.width
                                height: expanded ? 104 : 52
                                radius: 14
                                color: isConn ? Qt.rgba(0.14, 0.10, 0.36, 0.92) : Qt.rgba(0.09, 0.06, 0.22, 0.84)
                                border.width: isConn ? 1.5 : 1
                                border.color: isConn ? Theme.cyan : Qt.rgba(0.45, 0.32, 0.78, 0.72)

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 6

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        // Device-specific identifying icon!
                                        BtDeviceIcon {
                                            kind: modelData.kind || "bluetooth"
                                            iconSize: 20
                                            iconColor: isConn ? Theme.cyan : "#D8CFFF"
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        Rectangle {
                                            width: 7; height: 7; radius: 4
                                            Layout.alignment: Qt.AlignVCenter
                                            color: isConn ? "#22E58B" : "#9C6BFF"
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 5
                                                Text {
                                                    Layout.maximumWidth: 260
                                                    elide: Text.ElideRight
                                                    text: modelData.name
                                                    color: "#F4F0FF"
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }
                                                Rectangle {
                                                    visible: modelData.trusted
                                                    width: 16; height: 16; radius: 5
                                                    color: Qt.rgba(0.13, 0.90, 0.55, 0.16)
                                                    border.width: 1; border.color: Qt.rgba(0.13, 0.90, 0.55, 0.55)
                                                    Text { anchors.centerIn: parent; text: "✓"; color: "#22E58B"; font.pixelSize: 9; font.bold: true }
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                                text: (isConn ? "Conectado" : "Emparejado") +
                                                      (modelData.battery >= 0 ? " · " + modelData.battery + "%" : "") +
                                                      (modelData.trusted ? " · Confiable" : "")
                                                color: isConn ? "#8EF6FF" : "#B4AADF"
                                                font.pixelSize: 10
                                            }
                                        }

                                        // Connect / Disconnect circular button
                                        Rectangle {
                                            width: 30; height: 30; radius: 15
                                            Layout.alignment: Qt.AlignVCenter
                                            opacity: root.powered ? 1.0 : 0.45
                                            color: isConn ? Qt.rgba(0.0, 0.90, 1.0, 0.22) : Qt.rgba(0.15, 0.09, 0.28, 0.90)
                                            border.width: 1.5
                                            border.color: isConn ? Theme.cyan : "#7C4DFF"
                                            Canvas {
                                                anchors.centerIn: parent
                                                width: 13; height: 13
                                                property bool conn: isConn
                                                onConnChanged: requestPaint()
                                                Component.onCompleted: requestPaint()
                                                onPaint: {
                                                    var ctx = getContext("2d")
                                                    ctx.clearRect(0, 0, width, height)
                                                    ctx.fillStyle = conn ? "#00E5FF" : "#E6DFFF"
                                                    if (conn) {
                                                        // Pause/Disconnect bars or check
                                                        ctx.fillRect(3, 2, 2.5, 9)
                                                        ctx.fillRect(7.5, 2, 2.5, 9)
                                                    } else {
                                                        ctx.beginPath()
                                                        ctx.moveTo(3, 1.5); ctx.lineTo(11, 6.5); ctx.lineTo(3, 11.5); ctx.closePath()
                                                        ctx.fill()
                                                    }
                                                }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: root.powered ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: {
                                                    if (!root.powered) return
                                                    if (isConn) root.disconnectDevice(modelData.mac)
                                                    else root.connectDevice(modelData.mac)
                                                }
                                            }
                                        }

                                        // Options gear circular button
                                        Rectangle {
                                            width: 30; height: 30; radius: 15
                                            Layout.alignment: Qt.AlignVCenter
                                            color: expanded ? Qt.rgba(0.0, 0.90, 1.0, 0.22) : Qt.rgba(0.15, 0.09, 0.28, 0.90)
                                            border.width: 1.5
                                            border.color: expanded ? Theme.cyan : "#7C4DFF"
                                            IconImage {
                                                anchors.centerIn: parent
                                                source: Quickshell.iconPath("preferences-system")
                                                implicitSize: 14
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.expandedMac = (root.expandedMac === modelData.mac ? "" : modelData.mac)
                                            }
                                        }
                                    }

                                    // Expanded Options Row
                                    RowLayout {
                                        visible: expanded
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: modelData.mac; color: "#968EC4"; font.pixelSize: 10 }
                                        Item { Layout.fillWidth: true }
                                        Rectangle {
                                            width: 60; height: 24; radius: 7
                                            color: Theme.bgDeep; border.width: 1; border.color: Theme.cyan
                                            Text { anchors.centerIn: parent; text: "A2DP HD"; color: Theme.cyan; font.pixelSize: 10; font.bold: true }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setAudioProfile(modelData.mac, "a2dp") }
                                        }
                                        Rectangle {
                                            width: 58; height: 24; radius: 7
                                            color: Theme.bgDeep; border.width: 1; border.color: Theme.violet
                                            Text { anchors.centerIn: parent; text: "HFP Mic"; color: Theme.textPrimary; font.pixelSize: 10 }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setAudioProfile(modelData.mac, "hfp") }
                                        }
                                        Rectangle {
                                            width: 64; height: 24; radius: 7
                                            color: Theme.bgDeep; border.width: 1; border.color: Theme.emerald
                                            Text { anchors.centerIn: parent; text: modelData.trusted ? "Confiable" : "Confiar"; color: Theme.emerald; font.pixelSize: 10; font.bold: true }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleTrust(modelData.mac, modelData.trusted) }
                                        }
                                        Rectangle {
                                            width: 54; height: 24; radius: 7
                                            color: Qt.rgba(Theme.danger.r, Theme.danger.g, Theme.danger.b, 0.25)
                                            border.width: 1; border.color: Theme.danger
                                            Text { anchors.centerIn: parent; text: "Olvidar"; color: "#FF9EB2"; font.pixelSize: 10; font.bold: true }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.forgetDevice(modelData.mac) }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Bottom Card: Disponibles (with search filter + Actualizar button)
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    Layout.minimumHeight: 176
                    Layout.preferredHeight: 176
                    Layout.maximumHeight: 176
                    cornerRadius: 20
                    surfaceOpacity: 0.88
                    borderAccent: Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 11
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7

                            IconImage { source: Quickshell.iconPath("network-wireless"); implicitSize: 14 }
                            Text {
                                text: "Disponibles"
                                color: "#F4F0FF"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            // Filter input
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 24
                                implicitHeight: 24
                                radius: 7
                                color: Qt.rgba(0.05, 0.03, 0.13, 0.88)
                                border.width: 1
                                border.color: filterInput.activeFocus ? Theme.cyan : Qt.rgba(1, 1, 1, 0.16)

                                TextInput {
                                    id: filterInput
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: "#FFFFFF"
                                    font.pixelSize: 11
                                    text: root.searchTerm
                                    onTextChanged: {
                                        root.searchTerm = text
                                        root.applyFilter()
                                    }
                                }
                                Text {
                                    visible: root.searchTerm.length === 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    text: "Filtrar…"
                                    color: "#8F88B8"
                                    font.pixelSize: 11
                                }
                            }

                            Rectangle {
                                width: 82; height: 24; radius: 7
                                opacity: root.powered ? 1.0 : 0.45
                                color: refreshBtMa.containsMouse ? Qt.rgba(0.0, 0.90, 1.0, 0.16) : Qt.rgba(0.11, 0.07, 0.24, 0.80)
                                border.width: 1; border.color: Qt.rgba(0.0, 0.90, 1.0, 0.55)
                                Text {
                                    anchors.centerIn: parent
                                    text: root.scanning ? "Buscando…" : "↻ Actualizar"
                                    color: Theme.cyan
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                                MouseArea {
                                    id: refreshBtMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: root.powered ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.startScan()
                                }
                            }
                        }

                        // Empty state when disabled or no matches
                        Item {
                            visible: !root.powered || root.filteredAvailable.length === 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Text {
                                anchors.centerIn: parent
                                text: !root.powered
                                    ? "Activa el Bluetooth para buscar"
                                    : (root.scanning ? "Buscando dispositivos cercanos…" : "Sin dispositivos disponibles · Pulsa Actualizar")
                                color: "#B4AADF"
                                font.pixelSize: 12
                            }
                        }

                        ListView {
                            visible: root.powered && root.filteredAvailable.length > 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 5
                            model: root.filteredAvailable
                            delegate: Rectangle {
                                required property var modelData
                                width: ListView.view.width
                                height: 42
                                radius: 12
                                color: Qt.rgba(0.09, 0.06, 0.22, 0.84)
                                border.width: 1
                                border.color: Qt.rgba(0.45, 0.32, 0.78, 0.72)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    BtDeviceIcon {
                                        kind: modelData.kind || "bluetooth"
                                        iconSize: 18
                                        iconColor: "#D8CFFF"
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: modelData.name
                                            color: "#F4F0FF"
                                            font.pixelSize: 12
                                            font.bold: true
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: (modelData.rssi && modelData.rssi.length > 0 ? (modelData.rssi + " dBm · ") : "") + modelData.mac
                                            color: "#B4AADF"
                                            font.pixelSize: 10
                                        }
                                    }

                                    Rectangle {
                                        width: 78; height: 26; radius: 13
                                        border.width: 1; border.color: Theme.cyan
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#7D3CFF" }
                                            GradientStop { position: 1.0; color: "#B84DFF" }
                                        }
                                        Text { anchors.centerIn: parent; text: "Conectar"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.connectDevice(modelData.mac) }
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
