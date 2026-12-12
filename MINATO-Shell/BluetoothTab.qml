// BluetoothTab.qml — MINATO Control Center (Neón)
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Item {
    id: root

    // ---------- AJUSTES ----------
    property url backgroundSource: Qt.resolvedUrl("blutu.png")
    property real overlayOpacity: 0.34   // más bajo = más transparencia sobre blutu.png
    readonly property bool tall: height >= 420
    readonly property int circleSize: tall ? Math.max(90, Math.min(170, height - 348)) : 80

    readonly property color cText: "#f4f0ff"
    readonly property color cDim: "#b4aadf"
    readonly property color cAccent: "#00e5ff"
    readonly property color cPurple: "#b84dff"
    readonly property color cDeepPurple: "#6d3bff"
    readonly property color cOk: "#22e58b"
    readonly property color cCyan: "#00e5ff"
    readonly property color cIcon: "#e2dcff"

    // ---------- ESTADO ----------
    property bool powered: false
    property bool scanning: false
    property bool busy: false
    property string statusMsg: ""
    property var paired: []
    property var available: []
    property var current: null
    property var kde: ({})
    property string lastText: ""

    // ---------- LÓGICA ----------
    function kindFor(i) {
        if (!i) return "bluetooth"
        var s = i.toLowerCase()
        if (s.indexOf("headset") >= 0 || s.indexOf("headphones") >= 0) return "headphones"
        if (s.indexOf("mouse") >= 0) return "mouse"
        if (s.indexOf("gaming") >= 0) return "gamepad"
        if (s.indexOf("keyboard") >= 0) return "keyboard"
        if (s.indexOf("phone") >= 0) return "phone"
        if (s.indexOf("computer") >= 0 || s.indexOf("laptop") >= 0) return "computer"
        if (s.indexOf("speaker") >= 0 || s.indexOf("audio-card") >= 0) return "speaker"
        return "bluetooth"
    }

    function parseDevices(text) {
        var list = [], d = null
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var l = lines[i].trim()
            if (l.startsWith("DEV ")) {
                if (d) list.push(d)
                d = { mac: l.substring(4), name: "", alias: "", icon: "", paired: false, connected: false, battery: -1 }
                continue
            }
            if (!d) continue
            var k = l.indexOf(":")
            if (k < 0) continue
            var key = l.substring(0, k), val = l.substring(k + 1).trim()
            if (key === "Name") d.name = val
            else if (key === "Alias") d.alias = val
            else if (key === "Icon") d.icon = val
            else if (key === "Paired") d.paired = (val === "yes")
            else if (key === "Connected") d.connected = (val === "yes")
            else if (key === "Battery Percentage") {
                var m = val.match(/\((\d+)\)/)
                if (m) d.battery = parseInt(m[1])
            }
        }
        if (d) list.push(d)
        var macLike = /^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i
        return list.map(x => { x.name = x.name || x.alias; return x })
                   .filter(x => x.name && !macLike.test(x.name))
    }

    function applyDevices(text) {
        lastText = text
        var all = parseDevices(text)
        all.forEach(d => {
            var b = kde[d.name.toLowerCase()]
            if (b !== undefined) d.battery = b
        })
        paired = all.filter(d => d.paired).sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0))
        available = all.filter(d => !d.paired)
        current = paired.find(d => d.connected) || null
    }

    function refresh() {
        if (!showProc.running) showProc.running = true
        if (!listProc.running) listProc.running = true
        if (!kdeProc.running) kdeProc.running = true
    }

    function run(msg, script, mac) {
        if (actionProc.running) return
        statusMsg = msg
        busy = true
        actionProc.command = ["sh", "-c", script, "sh", mac || ""]
        actionProc.running = true
    }

    function togglePower() {
        run(powered ? "Apagando…" : "Encendiendo…",
            powered ? "bluetoothctl power off" : "rfkill unblock bluetooth; bluetoothctl power on")
    }
    function connectTo(d) {
        var s = d.paired
            ? 'bluetoothctl connect "$1"'
            : 'bluetoothctl pair "$1" && bluetoothctl trust "$1" && bluetoothctl connect "$1"'
        run("Conectando a " + d.name + "…", s, d.mac)
    }
    function disconnectFrom(d) { run("Desconectando…", 'bluetoothctl disconnect "$1"', d.mac) }
    function forget(d) { run("Olvidando " + d.name + "…", 'bluetoothctl remove "$1"', d.mac) }
    function startScan() { if (powered && !scanProc.running) scanProc.running = true }
    function useAsAudio() {
        Quickshell.execDetached(["sh", "-c",
            "pactl set-default-sink $(pactl list short sinks | grep -i bluez | head -1 | cut -f2)"])
    }
    function openSettings() { Quickshell.execDetached(["systemsettings", "kcm_bluetooth"]) }

    // ---------- PROCESOS ----------
    Process {
        id: showProc
        command: ["bluetoothctl", "show"]
        stdout: StdioCollector { onStreamFinished: root.powered = text.indexOf("Powered: yes") >= 0 }
    }
    Process {
        id: listProc
        command: ["sh", "-c",
            "bluetoothctl devices | while read -r _ mac _; do echo \"DEV $mac\"; bluetoothctl info \"$mac\"; done"]
        stdout: StdioCollector { onStreamFinished: root.applyDevices(text) }
    }
    Process {
        id: kdeProc
        command: ["sh", "-c", 'kdeconnect-cli -a --id-name-only 2>/dev/null | while read -r id name; do c=$(busctl --user get-property org.kde.kdeconnect /modules/kdeconnect/devices/$id/battery org.kde.kdeconnect.device.battery charge 2>/dev/null); c=${c##* }; [ -n "$c" ] && echo "$name|$c"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                var m = {}
                text.split("\n").forEach(l => {
                    var k = l.lastIndexOf("|")
                    if (k > 0) {
                        var v = parseInt(l.substring(k + 1))
                        if (!isNaN(v) && v >= 0) m[l.substring(0, k).trim().toLowerCase()] = v
                    }
                })
                root.kde = m
                if (root.lastText !== "") root.applyDevices(root.lastText)
            }
        }
    }
    Process {
        id: actionProc
        onExited: (code) => {
            root.busy = false
            root.statusMsg = code === 0 ? "" : "No se pudo completar la acción"
            root.refresh()
            clearMsg.restart()
        }
    }
    Process {
        id: scanProc
        command: ["bluetoothctl", "--timeout", "8", "scan", "on"]
        onRunningChanged: { root.scanning = running; if (!running) root.refresh() }
    }
    Timer { id: clearMsg; interval: 4000; onTriggered: if (!root.busy) root.statusMsg = "" }
    Timer {
        interval: 4000; repeat: true; triggeredOnStart: true
        running: root.visible
        onTriggered: root.refresh()
    }

    // ---------- COMPONENTES REUTILIZABLES ----------
    component Ico: Canvas {
        property string kind: ""
        property color tint: "#e2dcff"
        onKindChanged: requestPaint()
        onTintChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d")
            c.reset()
            c.clearRect(0, 0, width, height)
            c.scale(width / 24, height / 24)
            c.strokeStyle = tint; c.fillStyle = tint
            c.lineWidth = 1.8; c.lineCap = "round"; c.lineJoin = "round"
            var PI = Math.PI
            c.beginPath()
            switch (kind) {
            case "headphones":
                c.arc(12, 13, 8, PI, 2 * PI); c.stroke()
                c.beginPath(); c.roundedRect(3, 13, 5, 8, 2, 2); c.stroke()
                c.beginPath(); c.roundedRect(16, 13, 5, 8, 2, 2); c.stroke()
                break
            case "mouse":
                c.roundedRect(7, 3, 10, 18, 5, 5); c.stroke()
                c.beginPath(); c.moveTo(12, 3); c.lineTo(12, 9); c.stroke()
                break
            case "gamepad":
                c.roundedRect(2, 7, 20, 11, 5.5, 5.5); c.stroke()
                c.beginPath(); c.moveTo(7, 10); c.lineTo(7, 15); c.moveTo(4.5, 12.5); c.lineTo(9.5, 12.5); c.stroke()
                c.beginPath(); c.arc(16, 11, 1.1, 0, 2 * PI); c.fill()
                c.beginPath(); c.arc(18.5, 14, 1.1, 0, 2 * PI); c.fill()
                break
            case "phone":
                c.roundedRect(7, 2.5, 10, 19, 2.5, 2.5); c.stroke()
                c.beginPath(); c.moveTo(11, 18.5); c.lineTo(13, 18.5); c.stroke()
                break
            case "keyboard":
                c.roundedRect(2, 6, 20, 12, 2, 2); c.stroke()
                c.beginPath()
                c.moveTo(6, 10); c.lineTo(7, 10); c.moveTo(10, 10); c.lineTo(11, 10)
                c.moveTo(14, 10); c.lineTo(15, 10); c.moveTo(18, 10); c.lineTo(18.5, 10)
                c.moveTo(7, 14); c.lineTo(17, 14); c.stroke()
                break
            case "computer":
                c.roundedRect(3, 4, 18, 12, 2, 2); c.stroke()
                c.beginPath(); c.moveTo(8, 20); c.lineTo(16, 20); c.moveTo(12, 16); c.lineTo(12, 20); c.stroke()
                break
            case "speaker":
                c.roundedRect(6, 2.5, 12, 19, 2.5, 2.5); c.stroke()
                c.beginPath(); c.arc(12, 15, 3, 0, 2 * PI); c.stroke()
                c.beginPath(); c.arc(12, 7, 1, 0, 2 * PI); c.fill()
                break
            case "volume":
                c.moveTo(4, 9); c.lineTo(8, 9); c.lineTo(13, 5); c.lineTo(13, 19); c.lineTo(8, 15); c.lineTo(4, 15)
                c.closePath(); c.stroke()
                c.beginPath(); c.arc(14, 12, 4, -0.8, 0.8); c.stroke()
                c.beginPath(); c.arc(14, 12, 8, -0.8, 0.8); c.stroke()
                break
            case "play":
                c.moveTo(8, 5); c.lineTo(19, 12); c.lineTo(8, 19); c.closePath(); c.fill()
                break
            case "gear":
                c.arc(12, 12, 3, 0, 2 * PI); c.stroke()
                c.beginPath(); c.arc(12, 12, 6.8, 0, 2 * PI); c.stroke()
                c.beginPath(); c.lineWidth = 3
                for (var i = 0; i < 8; i++) {
                    var a = i * PI / 4
                    c.moveTo(12 + 7.2 * Math.cos(a), 12 + 7.2 * Math.sin(a))
                    c.lineTo(12 + 9.8 * Math.cos(a), 12 + 9.8 * Math.sin(a))
                }
                c.stroke()
                break
            case "link":
                c.save(); c.translate(12, 12); c.rotate(-PI / 4)
                c.roundedRect(-10, -3.5, 11, 7, 3.5, 3.5); c.stroke()
                c.beginPath(); c.roundedRect(-1, -3.5, 11, 7, 3.5, 3.5); c.stroke()
                c.restore()
                break
            case "broadcast":
                c.arc(12, 12, 1.8, 0, 2 * PI); c.fill()
                c.beginPath(); c.arc(12, 12, 5, -PI / 4, PI / 4); c.stroke()
                c.beginPath(); c.arc(12, 12, 5, 3 * PI / 4, 5 * PI / 4); c.stroke()
                c.beginPath(); c.arc(12, 12, 9, -PI / 4, PI / 4); c.stroke()
                c.beginPath(); c.arc(12, 12, 9, 3 * PI / 4, 5 * PI / 4); c.stroke()
                c.beginPath(); c.moveTo(12, 14); c.lineTo(12, 21); c.stroke()
                break
            case "refresh":
                c.arc(12, 12, 8, -PI * 0.15, PI * 1.45); c.stroke()
                c.beginPath(); c.moveTo(20.5, 3.8); c.lineTo(19.1, 8.4); c.lineTo(14.6, 7.2); c.stroke()
                break
            case "search":
                c.arc(10.5, 10.5, 6.5, 0, 2 * PI); c.stroke()
                c.beginPath(); c.moveTo(15.5, 15.5); c.lineTo(21, 21); c.stroke()
                break
            case "power":
                c.arc(12, 13, 7.5, -PI / 2 + 0.7, 1.5 * PI - 0.7); c.stroke()
                c.beginPath(); c.moveTo(12, 3); c.lineTo(12, 12); c.stroke()
                break
            case "chevron":
                c.moveTo(9, 5); c.lineTo(16, 12); c.lineTo(9, 19); c.stroke()
                break
            case "bluetooth":
                c.moveTo(7, 7); c.lineTo(17, 17); c.lineTo(12, 22); c.lineTo(12, 2)
                c.lineTo(17, 7); c.lineTo(7, 17); c.stroke()
                break
            }
        }
    }

    component Glass: Rectangle {
        property color neonEdge: "#00e5ff"
        radius: 22; clip: true
        border.width: 1.3; border.color: neonEdge
        gradient: Gradient {
            GradientStop { position: 0; color: "#781b124d" }
            GradientStop { position: 1; color: "#780b0724" }
        }
    }

    component IconBtn: Rectangle {
        property string iconKind: ""
        signal clicked()
        implicitWidth: 34; implicitHeight: 34; radius: 17
        color: ma.containsMouse ? "#4d2f9e" : "#59261647"
        border.color: ma.containsMouse ? "#00e5ff" : "#7c4dff"
        border.width: 1
        Ico { anchors.centerIn: parent; width: 18; height: 18; kind: parent.iconKind; tint: ma.containsMouse ? "#00e5ff" : "#e6dfff" }
        MouseArea {
            id: ma; anchors.fill: parent; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component PillBtn: Rectangle {
        property string label: ""
        property bool primary: false
        signal clicked()
        implicitWidth: lbl.implicitWidth + 32; implicitHeight: 30; radius: 15
        color: primary ? (ma2.containsMouse ? "#9e5cff" : "#7d3cff") : (ma2.containsMouse ? "#593b2575" : "#4d221440")
        border.color: primary ? "#00e5ff" : "#8c52ff"
        border.width: 1.1
        Text { id: lbl; anchors.centerIn: parent; text: parent.label; color: "#f6f2ff"; font.pixelSize: 13; font.bold: primary }
        MouseArea {
            id: ma2; anchors.fill: parent; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component PairedRow: Rectangle {
        id: row
        property var dev
        property string iconKind: "bluetooth"
        property int baseH: 56
        property bool expanded: false
        signal toggle()
        signal audio()
        signal forget()
        height: expanded ? baseH + 46 : baseH
        Behavior on height { NumberAnimation { duration: 140 } }
        clip: true; radius: 16
        color: dev && dev.connected ? "#592b1d66" : "#45181038"
        border.color: dev && dev.connected ? "#00e5ff" : "#66439e"
        border.width: dev && dev.connected ? 1.2 : 1

        RowLayout {
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 14 }
            height: row.baseH
            spacing: 12
            Ico { Layout.preferredWidth: 30; Layout.preferredHeight: 30; kind: row.iconKind; tint: row.dev && row.dev.connected ? "#00e5ff" : "#d8cfff" }
            Rectangle { width: 11; height: 11; radius: 5.5; color: row.dev.connected ? "#22e58b" : "#9c6bff" }
            ColumnLayout {
                spacing: 2
                Text { text: row.dev.name; color: "#f4f0ff"; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                Text {
                    color: row.dev.connected ? "#8ef6ff" : "#b4aadf"; font.pixelSize: 12
                    text: (row.dev.connected ? "Conectado" : "Emparejado") + (row.dev.battery >= 0 ? " • " + row.dev.battery + "%" : "")
                }
            }
            Item { Layout.fillWidth: true }
            IconBtn {
                iconKind: row.dev.connected ? "volume" : "play"
                onClicked: row.dev.connected ? row.audio() : row.toggle()
            }
            IconBtn { iconKind: "gear"; onClicked: row.expanded = !row.expanded }
        }
        RowLayout {
            visible: row.expanded
            x: 56; y: row.baseH - 4
            spacing: 10
            PillBtn { visible: row.dev.connected; label: "Desconectar"; onClicked: row.toggle() }
            PillBtn { label: "Olvidar dispositivo"; onClicked: row.forget() }
        }
    }

    component AvailRow: Rectangle {
        id: arow
        property var dev
        property string iconKind: "bluetooth"
        property int baseH: 52
        signal connectClicked()
        height: baseH; radius: 14
        color: "#45181038"
        border.color: "#66439e"; border.width: 1
        RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            spacing: 12
            Ico { Layout.preferredWidth: 28; Layout.preferredHeight: 28; kind: arow.iconKind; tint: "#d8cfff" }
            ColumnLayout {
                spacing: 2
                Text { text: arow.dev.name; color: "#f4f0ff"; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                Text { text: "Disponible"; color: "#b4aadf"; font.pixelSize: 12 }
            }
            Item { Layout.fillWidth: true }
            PillBtn { label: "Conectar"; primary: true; onClicked: arow.connectClicked() }
        }
    }

    // ---------- INTERFAZ ----------
    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        gradient: Gradient {
            GradientStop { position: 0; color: "#211059" }
            GradientStop { position: 1; color: "#09041c" }
        }
        border.color: root.cAccent
        border.width: 1.2
    }
    Image {
        anchors.fill: parent
        source: root.backgroundSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        onStatusChanged: if (status === Image.Error) console.log("BluetoothTab: no se pudo cargar", source)
    }
    Rectangle {
        anchors.fill: parent
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#4400e5ff" }
            GradientStop { position: 0.5; color: "#55120829" }
            GradientStop { position: 1.0; color: "#66b84dff" }
        }
        opacity: root.overlayOpacity
    }

    RowLayout {
        anchors { fill: parent; margins: 16 }
        spacing: 16

        // ----- Panel izquierdo -----
        Glass {
            neonEdge: root.cAccent
            Layout.preferredWidth: root.tall ? 360 : 330
            Layout.fillHeight: true

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 10

                GridLayout {
                    Layout.fillWidth: true
                    columns: root.tall ? 1 : 2
                    columnSpacing: 14; rowSpacing: 6

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: root.circleSize
                        Layout.preferredHeight: root.circleSize
                        Rectangle {
                            anchors.fill: parent; radius: width / 2; color: "#55180c42"
                            border.width: 2.5
                            border.color: root.powered ? root.cPurple : "#4a4078"
                        }
                        Canvas {
                            id: ring
                            anchors.fill: parent
                            visible: root.powered
                            onWidthChanged: requestPaint()
                            onPaint: {
                                var c = getContext("2d")
                                c.clearRect(0, 0, width, height)
                                var g = c.createLinearGradient(0, 0, width, height)
                                g.addColorStop(0, "#00e5ff"); g.addColorStop(1, "#b84dff")
                                c.strokeStyle = g
                                c.lineWidth = root.tall ? 6 : 5
                                c.lineCap = "round"
                                c.beginPath()
                                c.arc(width / 2, height / 2, width / 2 - 4, -Math.PI / 2, Math.PI)
                                c.stroke()
                            }
                            RotationAnimator on rotation {
                                running: root.scanning; from: 0; to: 360; duration: 1200; loops: Animation.Infinite
                            }
                        }
                        Ico {
                            anchors.centerIn: parent
                            width: parent.width * 0.58; height: width
                            kind: "bluetooth"
                            tint: root.powered ? "#00e5ff" : "#7870a8"
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: root.togglePower()
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            text: "Bluetooth"; color: root.cText; font.weight: Font.Bold
                            font.pixelSize: root.tall ? 28 : 24
                            Layout.alignment: root.tall ? Qt.AlignHCenter : Qt.AlignLeft
                        }
                        RowLayout {
                            spacing: 8
                            Layout.alignment: root.tall ? Qt.AlignHCenter : Qt.AlignLeft
                            Rectangle { width: 10; height: 10; radius: 5; color: root.powered ? root.cOk : "#9c6bff" }
                            Text {
                                text: root.powered ? "Activado" : "Desactivado"
                                color: root.powered ? root.cOk : root.cDim
                                font.pixelSize: root.tall ? 16 : 15
                            }
                        }
                        Text {
                            text: "Conecta tus dispositivos inalámbricos favoritos"
                            color: root.cDim; font.pixelSize: root.tall ? 13 : 12; wrapMode: Text.WordWrap
                            horizontalAlignment: root.tall ? Text.AlignHCenter : Qt.AlignLeft
                            Layout.fillWidth: true
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(root.tall ? 70 : 66, cardCol.implicitHeight + 24)
                    radius: 16; color: "#551c1048"; border.color: root.cPurple; border.width: 1.2
                    RowLayout {
                        anchors { fill: parent; margins: 12 }
                        spacing: 12
                        Ico {
                            Layout.preferredWidth: 30; Layout.preferredHeight: 30
                            kind: root.current ? root.kindFor(root.current.icon) : "headphones"
                            tint: root.current ? root.cAccent : "#d8cfff"
                        }
                        ColumnLayout {
                            id: cardCol
                            spacing: 0
                            Text { text: "Dispositivo actual:"; color: root.cDim; font.pixelSize: 11 }
                            Text {
                                text: root.current ? root.current.name : "Ninguno"
                                color: root.cText; font.pixelSize: 15; font.weight: Font.DemiBold
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                            Text {
                                text: root.current ? "Conectado" : "Sin conexión"
                                color: root.current ? root.cAccent : root.cDim; font.pixelSize: 12
                            }
                        }
                        Item { Layout.fillWidth: true }
                        ColumnLayout {
                            visible: !!root.current && root.current.battery >= 0
                            spacing: 3
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                width: 30; height: 14; radius: 3; color: "transparent"
                                border.width: 1.5; border.color: root.cOk
                                Rectangle {
                                    x: 2; y: 2; radius: 1; color: root.cOk
                                    height: parent.height - 4
                                    width: Math.max(0, (parent.width - 4) * (root.current ? root.current.battery : 0) / 100)
                                }
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.current ? root.current.battery + "%" : ""
                                color: root.cText; font.pixelSize: 14
                            }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: root.tall ? 1 : 2
                    columnSpacing: 10; rowSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 40
                        radius: 20; opacity: root.busy ? 0.6 : 1
                        border.color: root.cAccent; border.width: 1.1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#6d3bff" }
                            GradientStop { position: 1; color: "#b84dff" }
                        }
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 8
                            Ico { Layout.preferredWidth: 18; Layout.preferredHeight: 18; tint: "white"; kind: root.current ? "refresh" : "power" }
                            Text {
                                color: "white"; font.pixelSize: 15; font.weight: Font.DemiBold
                                text: root.current ? "Desconectar" : (root.powered ? "Apagar" : "Encender")
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: root.current ? root.disconnectFrom(root.current) : root.togglePower()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 40
                        radius: 20; color: "#551a0f42"; border.color: root.cPurple; border.width: 1.2
                        opacity: root.powered ? 1 : 0.5
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 8
                            Ico { Layout.preferredWidth: 18; Layout.preferredHeight: 18; kind: "search"; tint: root.cAccent }
                            Text {
                                color: root.cText; font.pixelSize: 14
                                text: root.scanning ? "Buscando…" : (root.tall ? "Buscar dispositivos" : "Buscar")
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: root.startScan()
                        }
                    }
                }

                Text {
                    text: root.statusMsg; color: root.cAccent; font.pixelSize: 12
                    Layout.alignment: Qt.AlignHCenter; visible: text !== ""
                }
            }
        }

        // ----- Panel derecho -----
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 14

            // Emparejados
            Glass {
                neonEdge: root.cPurple
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Ico { Layout.preferredWidth: 22; Layout.preferredHeight: 22; kind: "link"; tint: root.cCyan }
                        Text { text: "Dispositivos emparejados"; color: root.cText; font.pixelSize: 16; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        RowLayout {
                            spacing: 4
                            Text { text: "Gestionar"; color: root.cAccent; font.pixelSize: 14 }
                            Ico { Layout.preferredWidth: 14; Layout.preferredHeight: 14; kind: "chevron"; tint: root.cAccent }
                            TapHandler { onTapped: root.openSettings() }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true; spacing: 6
                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            contentItem: Rectangle { implicitWidth: 4; radius: 2; color: "#b84dff" }
                            background: Item {}
                        }
                        model: root.paired
                        delegate: PairedRow {
                            width: ListView.view.width
                            dev: modelData
                            iconKind: root.kindFor(modelData.icon)
                            baseH: root.tall ? 62 : 56
                            onToggle: modelData.connected ? root.disconnectFrom(modelData) : root.connectTo(modelData)
                            onAudio: root.useAsAudio()
                            onForget: root.forget(modelData)
                        }
                        Text {
                            anchors.centerIn: parent; visible: root.paired.length === 0
                            text: "No hay dispositivos emparejados"; color: root.cDim; font.pixelSize: 14
                        }
                    }
                }
            }

            // Disponibles
            Glass {
                neonEdge: root.cAccent
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Ico { Layout.preferredWidth: 22; Layout.preferredHeight: 22; kind: "broadcast"; tint: root.cCyan }
                        Text { text: "Dispositivos disponibles"; color: root.cText; font.pixelSize: 16; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        RowLayout {
                            spacing: 6
                            Ico { Layout.preferredWidth: 16; Layout.preferredHeight: 16; kind: "refresh"; tint: root.cAccent }
                            Text { text: "Actualizar"; color: root.cAccent; font.pixelSize: 14 }
                            TapHandler { onTapped: { root.refresh(); root.startScan() } }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true; spacing: 6
                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            contentItem: Rectangle { implicitWidth: 4; radius: 2; color: "#00e5ff" }
                            background: Item {}
                        }
                        model: root.powered ? root.available : []
                        delegate: AvailRow {
                            width: ListView.view.width
                            dev: modelData
                            iconKind: root.kindFor(modelData.icon)
                            baseH: root.tall ? 56 : 52
                            onConnectClicked: root.connectTo(modelData)
                        }
                        Text {
                            anchors.centerIn: parent; visible: parent.count === 0
                            text: root.powered ? "Pulsa «Buscar» para escanear" : "Activa el Bluetooth para buscar"
                            color: root.cDim; font.pixelSize: 14
                        }
                    }
                }
            }
        }
    }
}
