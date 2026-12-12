import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "config"
import "components"

Item {
    id: root

    property bool powered: true
    property bool discoverable: false
    property bool scanning: false
    property string expandedMac: ""
    property string searchFilter: ""
    property var pairedDevices: []
    property var availableDevices: []
    property int connectedCount: 0
    property string primaryName: "Ninguno"
    property int primaryBattery: -1

    Process {
        id: btRunner
        running: false
        onExited: btReader.running = true
    }

    Process {
        id: btScanner
        command: ["bluetoothctl", "--timeout", "6", "scan", "on"]
        running: false
        onExited: {
            root.scanning = false
            btReader.running = true
        }
    }

    Process {
        id: btReader
        command: [
            "sh", "-c",
            "SHOW=$(bluetoothctl show 2>/dev/null); " +
            "PWR=$(echo \"$SHOW\" | awk '/Powered:/{print $2; exit}'); " +
            "DISC=$(echo \"$SHOW\" | awk '/Discoverable:/{print $2; exit}'); " +
            "echo \"META|$PWR|$DISC\"; " +
            "bluetoothctl devices 2>/dev/null | while read -r _ MAC NAME; do " +
            "  INFO=$(bluetoothctl info \"$MAC\" 2>/dev/null); " +
            "  PAIRED=$(echo \"$INFO\" | awk '/Paired:/{print $2; exit}'); " +
            "  CONN=$(echo \"$INFO\" | awk '/Connected:/{print $2; exit}'); " +
            "  TRUST=$(echo \"$INFO\" | awk '/Trusted:/{print $2; exit}'); " +
            "  BAT=$(echo \"$INFO\" | sed -n 's/.*Battery Percentage:.*(\\([0-9]*\\)).*/\\1/p' | head -n1); " +
            "  [ -z \"$BAT\" ] && BAT=-1; " +
            "  ICON=$(echo \"$INFO\" | awk '/Icon:/{print $2; exit}'); " +
            "  echo \"DEV|$MAC|$NAME|$PAIRED|$CONN|$TRUST|$BAT|$ICON\"; " +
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
                var pBat = -1

                for (var i = 0; i < lines.length; i++) {
                    var row = lines[i].trim()
                    if (!row) continue
                    var p = row.split("|")
                    if (p[0] === "META") {
                        root.powered = (p[1] === "yes")
                        root.discoverable = (p[2] === "yes")
                    } else if (p[0] === "DEV" && p.length >= 8) {
                        var isPaired = (p[3] === "yes")
                        var isConn = (p[4] === "yes")
                        var item = {
                            mac: p[1],
                            name: p[2],
                            paired: isPaired,
                            connected: isConn,
                            trusted: (p[5] === "yes"),
                            battery: parseInt(p[6]),
                            icon: p[7]
                        }
                        if (isPaired) {
                            paired.push(item)
                            if (isConn) {
                                connCount += 1
                                if (pName === "Ninguno") {
                                    pName = item.name
                                    pBat = item.battery
                                }
                            }
                        } else {
                            avail.push(item)
                        }
                    }
                }
                root.pairedDevices = paired
                root.availableDevices = avail
                root.connectedCount = connCount
                root.primaryName = pName
                root.primaryBattery = pBat
            }
        }
    }

    Timer {
        interval: 3500
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: btReader.running = true
    }

    function togglePower() {
        btRunner.command = ["bluetoothctl", "power", root.powered ? "off" : "on"]
        btRunner.running = true
    }

    function toggleDiscoverable() {
        var next = !root.discoverable
        btRunner.command = [
            "sh", "-c",
            "bluetoothctl discoverable-timeout 120 && bluetoothctl discoverable " + (next ? "on" : "off")
        ]
        btRunner.running = true
    }

    function startScan() {
        if (!root.powered || root.scanning) return
        root.scanning = true
        btScanner.running = true
    }

    function connectDevice(mac) {
        btRunner.command = [
            "sh", "-c",
            "bluetoothctl pair '" + mac + "' >/dev/null 2>&1 || true; " +
            "bluetoothctl trust '" + mac + "' >/dev/null 2>&1 || true; " +
            "bluetoothctl connect '" + mac + "'"
        ]
        btRunner.running = true
    }

    function disconnectDevice(mac) {
        btRunner.command = ["bluetoothctl", "disconnect", mac]
        btRunner.running = true
    }

    function forgetDevice(mac) {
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
        btRunner.command = [
            "sh", "-c",
            "pactl set-card-profile '" + card + "' '" + profile + "' 2>/dev/null || " +
            "pactl set-card-profile '" + card + "' '" + (mode === "a2dp" ? "a2dp-sink-sbc" : "headset-head-unit-msbc") + "' 2>/dev/null || true"
        ]
        btRunner.running = true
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
            source: "blutu.png"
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

            // Left Panel: Power, Discoverable, Primary Connected, Scan
            GlassPanel {
                Layout.preferredWidth: 250
                Layout.fillHeight: true
                borderAccent: Theme.cyan

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 84; height: 84; radius: 42
                        color: root.powered ? Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.25) : Theme.bgElevated
                        border.width: 2
                        border.color: root.powered ? Theme.cyan : Theme.textMuted
                        IconImage {
                            anchors.centerIn: parent
                            source: Quickshell.iconPath(root.powered ? "bluetooth-active" : "bluetooth-disabled")
                            implicitSize: 38
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.togglePower() }
                    }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.powered ? (root.connectedCount > 0 ? root.connectedCount + " conectado(s)" : "Activado") : "Desactivado"
                    color: root.powered ? Theme.emerald : Theme.textMuted
                    font.pixelSize: 13; font.bold: true
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 170; height: 28; radius: 14
                    color: root.discoverable ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.2) : Theme.bgElevated
                    border.width: 1; border.color: root.discoverable ? Theme.cyan : Theme.violet
                    Text {
                        anchors.centerIn: parent
                        text: root.discoverable ? "Visible (2m)" : "Hacer visible"
                        color: Theme.textPrimary; font.pixelSize: 11; font.bold: true
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleDiscoverable() }
                }

                GlassPanel {
                    Layout.fillWidth: true
                    height: 68
                    borderAccent: Theme.violet
                    Column {
                        anchors.centerIn: parent; spacing: 2
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Principal activo"; color: Theme.textSecondary; font.pixelSize: 10 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; width: 200; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; text: root.primaryName; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                        Text {
                            visible: root.primaryBattery >= 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Batería: " + root.primaryBattery + "%"
                            color: Theme.emerald; font.pixelSize: 10
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 17
                    color: Theme.violet; border.width: 1; border.color: Theme.cyan
                    Text { anchors.centerIn: parent; text: root.powered ? "Apagar Bluetooth" : "Encender Bluetooth"; color: "#FFFFFF"; font.pixelSize: 12; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.togglePower() }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 17
                    color: Theme.bgElevated; border.width: 1; border.color: Theme.violet
                    Text { anchors.centerIn: parent; text: root.scanning ? "Buscando…" : "Buscar dispositivos"; color: Theme.textPrimary; font.pixelSize: 12 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.startScan() }
                }
            }
        }

        // Right Column: Paired (multipoint + A2DP/HFP + trust) + Available
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Paired
            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.violet

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    Text { text: "Emparejados (" + root.connectedCount + "/" + root.pairedDevices.length + ")"; color: Theme.cyan; font.pixelSize: 13; font.bold: true }

                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true; spacing: 6
                        model: root.pairedDevices
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool expanded: root.expandedMac === modelData.mac
                            width: ListView.view.width
                            height: expanded ? 108 : 48
                            radius: 12
                            color: modelData.connected ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.16) : Theme.bgElevated
                            border.width: 1
                            border.color: modelData.connected ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.5)

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true; spacing: 8
                                    Column {
                                        Layout.fillWidth: true
                                        Text { text: modelData.name; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                                        Text {
                                            text: (modelData.connected ? "Conectado" : "Emparejado") +
                                                  (modelData.battery >= 0 ? " · " + modelData.battery + "%" : "") +
                                                  (modelData.trusted ? " · Confiable" : "")
                                            color: modelData.connected ? Theme.emerald : Theme.textSecondary
                                            font.pixelSize: 10
                                        }
                                    }
                                    Rectangle {
                                        width: 80; height: 26; radius: 8
                                        color: Theme.bgDeep; border.width: 1; border.color: Theme.cyan
                                        Text { anchors.centerIn: parent; text: modelData.connected ? "Desconectar" : "Conectar"; color: Theme.textPrimary; font.pixelSize: 10 }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: modelData.connected ? root.disconnectDevice(modelData.mac) : root.connectDevice(modelData.mac)
                                        }
                                    }
                                    Rectangle {
                                        width: 56; height: 26; radius: 8
                                        color: Theme.bgDeep; border.width: 1; border.color: Theme.violet
                                        Text { anchors.centerIn: parent; text: "Opciones"; color: Theme.textSecondary; font.pixelSize: 10 }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: root.expandedMac = (root.expandedMac === modelData.mac ? "" : modelData.mac)
                                        }
                                    }
                                }

                                RowLayout {
                                    visible: expanded
                                    Layout.fillWidth: true; spacing: 6
                                    Text { text: modelData.mac; color: Theme.textMuted; font.pixelSize: 10 }
                                    Item { Layout.fillWidth: true }
                                    Rectangle {
                                        width: 58; height: 24; radius: 6; color: Theme.bgDeep; border.width: 1; border.color: Theme.cyan
                                        Text { anchors.centerIn: parent; text: "A2DP HD"; color: Theme.cyan; font.pixelSize: 9; font.bold: true }
                                        MouseArea { anchors.fill: parent; onClicked: root.setAudioProfile(modelData.mac, "a2dp") }
                                    }
                                    Rectangle {
                                        width: 58; height: 24; radius: 6; color: Theme.bgDeep; border.width: 1; border.color: Theme.violet
                                        Text { anchors.centerIn: parent; text: "HFP Mic"; color: Theme.textPrimary; font.pixelSize: 9 }
                                        MouseArea { anchors.fill: parent; onClicked: root.setAudioProfile(modelData.mac, "hfp") }
                                    }
                                    Rectangle {
                                        width: 62; height: 24; radius: 6; color: Theme.bgDeep; border.width: 1; border.color: Theme.emerald
                                        Text { anchors.centerIn: parent; text: modelData.trusted ? "Auto OK" : "Confiar"; color: Theme.emerald; font.pixelSize: 9 }
                                        MouseArea { anchors.fill: parent; onClicked: root.toggleTrust(modelData.mac, modelData.trusted) }
                                    }
                                    Rectangle {
                                        width: 54; height: 24; radius: 6; color: Qt.rgba(Theme.danger.r, Theme.danger.g, Theme.danger.b, 0.25)
                                        Text { anchors.centerIn: parent; text: "Olvidar"; color: Theme.textPrimary; font.pixelSize: 9 }
                                        MouseArea { anchors.fill: parent; onClicked: root.forgetDevice(modelData.mac) }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Available
            GlassPanel {
                Layout.fillWidth: true
                height: 170
                borderAccent: Theme.cyan

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    Text { text: "Disponibles (" + root.availableDevices.length + ")"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }

                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true; spacing: 4
                        model: root.availableDevices
                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width; height: 38; radius: 10
                            color: Theme.bgElevated
                            RowLayout {
                                anchors.fill: parent; anchors.margins: 8
                                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.name + " (" + modelData.mac + ")"; color: Theme.textPrimary; font.pixelSize: 11 }
                                Rectangle {
                                    width: 72; height: 24; radius: 12; color: Theme.violet; border.width: 1; border.color: Theme.cyan
                                    Text { anchors.centerIn: parent; text: "Conectar"; color: "#FFFFFF"; font.pixelSize: 10; font.bold: true }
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
