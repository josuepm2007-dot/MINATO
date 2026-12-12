import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    readonly property color cCard: "#80120E26"
    readonly property color cEdge: "#5B6A5BFF"
    readonly property color cText: "#F4F2FF"
    readonly property color cSub: "#B8C4FF"
    readonly property color cDim: "#8F88B8"
    readonly property color cAccent: "#00E5FF"
    readonly property color cBlue: "#5FB8FF"
    readonly property color cPink: "#E94FC9"
    readonly property color cViolet: "#B84DFF"
    readonly property color cOff: "#2E2A4D"

    property int volume: 50
    property bool muted: false
    property bool wifiOn: true
    property bool btOn: false
    property bool dndOn: false
    property bool darkMode: true
    property string energyProfile: "balanced"

    function setVolume(pct) {
        var v = Math.max(0, Math.min(100, Math.round(pct)))
        volume = v
        if (v > 0 && muted) { muted = false; muteSet.command = ["wpctl","set-mute","@DEFAULT_AUDIO_SINK@","0"]; muteSet.running = true }
        volSet.command = ["wpctl","set-volume","@DEFAULT_AUDIO_SINK@", (v/100).toFixed(2)]
        volSet.running = true
    }
    function toggleMute() {
        muted = !muted
        muteSet.command = ["wpctl","set-mute","@DEFAULT_AUDIO_SINK@", muted ? "1" : "0"]
        muteSet.running = true
    }
    function toggleWifi() {
        wifiOn = !wifiOn
        Quickshell.execDetached(["nmcli","radio","wifi", wifiOn ? "on" : "off"])
    }
    function toggleBt() {
        btOn = !btOn
        Quickshell.execDetached(["bluetoothctl","power", btOn ? "on" : "off"])
    }
    function toggleDnd() {
        dndOn = !dndOn
        Quickshell.execDetached(["bash","-c",
            "kwriteconfig6 --file kwinrc --group Notifications --key DoNotDisturb " + (dndOn ? "true" : "false")])
    }
    function toggleTheme() {
        darkMode = !darkMode
        Quickshell.execDetached(["plasma-apply-colorscheme", darkMode ? "BreezeDark" : "BreezeLight"])
    }
    function setEnergy(p) {
        energyProfile = p
        Quickshell.execDetached(["powerprofilesctl","set", p])
    }
    function openKdeSettings() {
        Quickshell.execDetached(["systemsettings"])
    }

    Component.onCompleted: stateRead.running = true

    Process {
        id: stateRead
        command: ["bash","-c",
            "echo vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{print int($2*100)}'); " +
            "echo mute=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | grep -c MUTED); " +
            "echo wifi=$(nmcli -t radio wifi 2>/dev/null); " +
            "echo bt=$(bluetoothctl show 2>/dev/null | grep -c 'Powered: yes'); " +
            "echo dnd=$(kreadconfig6 --file kwinrc --group Notifications --key DoNotDisturb 2>/dev/null); " +
            "echo energy=$(powerprofilesctl get 2>/dev/null)"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var v = /vol=(\d+)/.exec(text);    if (v) root.volume = parseInt(v[1])
                var m = /mute=(\d+)/.exec(text);   if (m) root.muted = parseInt(m[1]) > 0
                var w = /wifi=(\w+)/.exec(text);   if (w) root.wifiOn = w[1] === "enabled"
                var b = /bt=(\d+)/.exec(text);     if (b) root.btOn = parseInt(b[1]) > 0
                var d = /dnd=(\w+)/.exec(text);    if (d) root.dndOn = d[1] === "true"
                var e = /energy=([\w-]+)/.exec(text); if (e) root.energyProfile = e[1]
            }
        }
    }

    Process { id: volSet }
    Process { id: muteSet }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        // ---------- COLUMNA IZQUIERDA ----------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // Audio
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 148
                radius: 18
                color: root.cCard
                border.color: root.cEdge
                border.width: 1.1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "🔊"; font.pixelSize: 16; color: root.cAccent }
                        Text { text: "Audio"; color: root.cText; font.pixelSize: 14; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Text { text: root.muted ? "Mudo" : root.volume + "%"; color: root.cSub; font.pixelSize: 12; font.bold: true }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: root.cOff }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * (root.volume / 100)
                            height: 6; radius: 3
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: root.cAccent }
                                GradientStop { position: 1.0; color: root.cPink }
                            }
                        }
                        Rectangle {
                            x: Math.max(0, Math.min(parent.width - 14, parent.width * root.volume / 100 - 7))
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14; height: 14; radius: 7; color: root.cText
                            border.color: root.cAccent; border.width: 2
                        }
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -6
                            onPressed: (mouse) => root.setVolume((mouse.x / width) * 100)
                            onPositionChanged: (mouse) => { if (pressed) root.setVolume((mouse.x / width) * 100) }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: 10
                        color: root.muted ? "#33E94FC9" : "#1AFFFFFF"
                        border.color: root.muted ? root.cPink : root.cEdge
                        border.width: 1
                        Row {
                            anchors.centerIn: parent; spacing: 8
                            Text { text: root.muted ? "🔇" : "🔈"; font.pixelSize: 14 }
                            Text { text: root.muted ? "Activar sonido" : "Silenciar"; color: root.muted ? root.cPink : root.cText; font.pixelSize: 12; font.bold: true }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleMute() }
                    }
                }
            }

            // Conectividad
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 18
                color: root.cCard
                border.color: root.cEdge
                border.width: 1.1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "📶"; font.pixelSize: 16; color: root.cBlue }
                        Text { text: "Conectividad"; color: root.cText; font.pixelSize: 14; font.bold: true }
                        Item { Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 9
                            color: "#3300E5FF"
                            border.color: root.wifiOn ? root.cAccent : "transparent"; border.width: 1
                            Text { anchors.centerIn: parent; text: "ᯤ"; color: root.cAccent; font.pixelSize: 16; font.bold: true }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { text: "Wi-Fi"; color: root.cText; font.pixelSize: 13; font.bold: true }
                            Text { text: root.wifiOn ? "Activado" : "Desactivado"; color: root.wifiOn ? root.cSub : root.cDim; font.pixelSize: 11 }
                        }
                        Rectangle {
                            Layout.preferredWidth: 44; Layout.preferredHeight: 22; radius: 11
                            color: root.wifiOn ? root.cViolet : root.cOff
                            border.color: root.wifiOn ? root.cAccent : "#554D7A"; border.width: 1
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Rectangle {
                                y: 2; x: root.wifiOn ? parent.width - 22 : 2
                                width: 18; height: 18; radius: 9; color: "#FFFFFF"
                                Behavior on x { NumberAnimation { duration: 150 } }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleWifi() }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 9
                            color: "#335FB8FF"
                            border.color: root.btOn ? root.cBlue : "transparent"; border.width: 1
                            Text { anchors.centerIn: parent; text: "ᛒ"; color: root.cBlue; font.pixelSize: 16; font.bold: true }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { text: "Bluetooth"; color: root.cText; font.pixelSize: 13; font.bold: true }
                            Text { text: root.btOn ? "Activado" : "Desactivado"; color: root.btOn ? root.cSub : root.cDim; font.pixelSize: 11 }
                        }
                        Rectangle {
                            Layout.preferredWidth: 44; Layout.preferredHeight: 22; radius: 11
                            color: root.btOn ? root.cViolet : root.cOff
                            border.color: root.btOn ? root.cAccent : "#554D7A"; border.width: 1
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Rectangle {
                                y: 2; x: root.btOn ? parent.width - 22 : 2
                                width: 18; height: 18; radius: 9; color: "#FFFFFF"
                                Behavior on x { NumberAnimation { duration: 150 } }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleBt() }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // ---------- COLUMNA DERECHA ----------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // Apariencia
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 148
                radius: 18
                color: root.cCard
                border.color: root.cEdge
                border.width: 1.1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "🎨"; font.pixelSize: 16; color: root.cPink }
                        Text { text: "Apariencia"; color: root.cText; font.pixelSize: 14; font.bold: true }
                        Item { Layout.fillWidth: true }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: 10
                        color: "#1AFFFFFF"
                        border.color: root.darkMode ? root.cViolet : root.cAccent
                        border.width: 1
                        RowLayout {
                            anchors.fill: parent; anchors.margins: 10
                            Text { text: root.darkMode ? "🌙" : "☀"; font.pixelSize: 16 }
                            Text { text: root.darkMode ? "Tema oscuro" : "Tema claro"; color: root.cText; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
                            Text { text: "Cambiar"; color: root.cAccent; font.pixelSize: 11 }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleTheme() }
                    }

                    Text { text: "Perfil de energía"; color: root.cSub; font.pixelSize: 11; font.bold: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { key: "performance", label: "Rend.",  icon: "⚡" },
                                { key: "balanced",    label: "Equil.", icon: "⚖" },
                                { key: "power-saver", label: "Ahorro", icon: "🍃" }
                            ]
                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                radius: 8
                                color: root.energyProfile === modelData.key ? "#33B84DFF" : "#1AFFFFFF"
                                border.color: root.energyProfile === modelData.key ? root.cViolet : root.cEdge
                                border.width: 1
                                Column {
                                    anchors.centerIn: parent; spacing: 1
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; font.pixelSize: 12 }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; color: root.cText; font.pixelSize: 9 }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setEnergy(modelData.key) }
                            }
                        }
                    }
                }
            }

            // Sistema
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 18
                color: root.cCard
                border.color: root.cEdge
                border.width: 1.1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "⚙"; font.pixelSize: 16; color: root.cAccent }
                        Text { text: "Sistema"; color: root.cText; font.pixelSize: 14; font.bold: true }
                        Item { Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 9
                            color: "#33E94FC9"
                            border.color: root.dndOn ? root.cPink : "transparent"; border.width: 1
                            Text { anchors.centerIn: parent; text: "☾"; color: root.cPink; font.pixelSize: 16; font.bold: true }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { text: "No molestar"; color: root.cText; font.pixelSize: 13; font.bold: true }
                            Text { text: root.dndOn ? "Activado" : "Desactivado"; color: root.dndOn ? root.cSub : root.cDim; font.pixelSize: 11 }
                        }
                        Rectangle {
                            Layout.preferredWidth: 44; Layout.preferredHeight: 22; radius: 11
                            color: root.dndOn ? root.cViolet : root.cOff
                            border.color: root.dndOn ? root.cAccent : "#554D7A"; border.width: 1
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Rectangle {
                                y: 2; x: root.dndOn ? parent.width - 22 : 2
                                width: 18; height: 18; radius: 9; color: "#FFFFFF"
                                Behavior on x { NumberAnimation { duration: 150 } }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleDnd() }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        radius: 10
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: root.cViolet }
                            GradientStop { position: 1.0; color: root.cAccent }
                        }
                        Row {
                            anchors.centerIn: parent; spacing: 8
                            Text { text: "⚙"; color: "#FFFFFF"; font.pixelSize: 14 }
                            Text { text: "Abrir configuración completa"; color: "#FFFFFF"; font.pixelSize: 12; font.bold: true }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.openKdeSettings() }
                    }
                }
            }
        }
    }
}
