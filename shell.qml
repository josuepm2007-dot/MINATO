//@ pragma IconTheme Sours-Full-Color
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import Quickshell.Widgets

ShellRoot {
    id: root

    property string hora: Qt.formatDateTime(new Date(), "ddd d MMM  •  HH:mm")
    property string wifi: "Comprobando..."
    property string volumen: "--"
    property string bateria: "--"
    property string menuActual: "MINATO"
    property string popupAbierto: ""

    function alternarPopup(nombre) {
        popupAbierto = popupAbierto === nombre ? "" : nombre
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: root.popupAbierto = ""
    }

    function abrirAplicacion(comando) {
        Quickshell.execDetached(comando)
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.hora = Qt.formatDateTime(new Date(), "ddd d MMM  •  HH:mm")
    }

    Process {
        id: wifiProc
        command: ["sh", "-c", "nmcli -t -f ACTIVE,SSID dev wifi | awk -F: '$1==\"yes\" {print $2; exit}'"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.wifi = this.text.trim() || "Sin conexión"
        }
    }

    Process {
        id: audioProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                let t = this.text.trim()
                let m = t.match(/Volume: ([0-9.]+)/)
                root.volumen = m ? Math.round(Number(m[1]) * 100) + "%" : "--"
                if (t.includes("[MUTED]"))
                    root.volumen = "Silencio"
            }
        }
    }


    Process {
        id: batteryProc
        command: ["cat", "/sys/class/power_supply/BAT0/capacity"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.bateria = text.trim() + "%"
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: {
            if (!wifiProc.running) wifiProc.running = true
            if (!audioProc.running) audioProc.running = true
            if (!batteryProc.running) batteryProc.running = true
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: topPanel
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: 62
            color: "transparent"

            Rectangle {
                id: glass

                anchors {
                    fill: parent
                    leftMargin: 12
                    rightMargin: 12
                    topMargin: 8
                    bottomMargin: 8
                }

                radius: 18
                color: "#D90B1424"
                border.width: 1
                border.color: "#7000BFFF"

                Rectangle {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    height: 1
                    color: "#55FFFFFF"
                }

                // MENÚ IZQUIERDO
                Row {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: 20
                    }
                    spacing: 19

                    Repeater {
                        model: ["◉ MINATO", "Archivo", "Editar", "Ventana"]

                        delegate: Text {
                            required property string modelData
                            text: modelData
                            color: modelData === "◉ MINATO" ? "#00BFFF" : "#E8F1FF"
                            font.pixelSize: 13
                            font.bold: modelData === "◉ MINATO"
                            anchors.verticalCenter: parent.verticalCenter

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.menuActual = parent.text.replace("◉ ", "")
                                    root.alternarPopup("menu")
                                }
                            }
                        }
                    }
                }

                // NOMBRE CENTRAL
                Text {
                    anchors.centerIn: parent
                    text: "M I N A T O"
                    color: "#80FFFFFF"
                    font.pixelSize: 11
                    font.letterSpacing: 3
                }

                // INDICADORES DEL SISTEMA
                Row {
                    anchors {
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        rightMargin: 20
                    }
                    spacing: 13

                    IconImage {
                        source: Quickshell.iconPath("system-search", "edit-find")
                        implicitSize: 19
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.abrirAplicacion(["krunner"])
                        }
                    }

                    IconImage {
                        source: Quickshell.iconPath("network-wireless", "network-wired")
                        implicitSize: 19
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.alternarPopup("centro")
                        }
                    }

                    Text {
                        text: "🔊 " + root.volumen
                        color: "#E8F1FF"
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.abrirAplicacion(["systemsettings", "kcm_pulseaudio"])
                        }
                    }

                    Text {
                        text: "▰ " + root.bateria
                        color: "#E8F1FF"
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    IconImage {
                        source: Quickshell.iconPath("notifications", "preferences-desktop-notification")
                        implicitSize: 18
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.abrirAplicacion(["systemsettings", "kcm_notifications"])
                        }
                    }

                    Text {
                        text: root.hora
                        color: "white"
                        font.pixelSize: 12
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.calendarioAbierto = !root.calendarioAbierto
                                root.popupAbierto = ""
                                root.popupAbierto = ""
                            }
                        }
                    }
                }
            }

            // MENÚ DESPLEGABLE
            PopupWindow {
                id: menuPopup
                anchor.window: topPanel
                anchor.rect.x: 18
                anchor.rect.y: 62
                width: 230
                height: 225
                visible: root.popupAbierto === "menu"
                color: "transparent"
                grabFocus: true

                Rectangle {
                    anchors.fill: parent
                    radius: 13
                    color: "#F00B1426"
                    border.color: "#8500BFFF"
                    border.width: 1

                    Column {
                        anchors.fill: parent
                        anchors.margins: 15
                        spacing: 12

                        Text {
                            text: root.menuActual
                            color: "#00BFFF"
                            font.pixelSize: 15
                            font.bold: true
                        }

                        Repeater {
                            model: root.menuActual === "MINATO"
                                ? ["Inicio de aplicaciones", "Configuración", "Terminal", "Cerrar menú"]
                                : root.menuActual === "Archivo"
                                ? ["Archivos", "Nueva terminal", "Carpeta personal", "Cerrar menú"]
                                : root.menuActual === "Editar"
                                ? ["Buscar", "Portapapeles", "Configuración", "Cerrar menú"]
                                : ["Multitarea", "Configuración", "Terminal", "Cerrar menú"]

                            delegate: Text {
                                required property string modelData
                                text: "›  " + modelData
                                color: "#E8F1FF"
                                font.pixelSize: 12

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (modelData === "Cerrar menú") {
                                            root.popupAbierto = ""
                                        } else if (modelData === "Archivos" || modelData === "Carpeta personal") {
                                            root.abrirAplicacion(["dolphin"])
                                        } else if (modelData === "Terminal" || modelData === "Nueva terminal") {
                                            root.abrirAplicacion(["konsole"])
                                        } else if (modelData === "Buscar" || modelData === "Inicio de aplicaciones") {
                                            root.abrirAplicacion(["krunner"])
                                        } else {
                                            root.abrirAplicacion(["systemsettings"])
                                        }
                                        root.popupAbierto = ""
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // CENTRO DE INFORMACIÓN
            PopupWindow {
                id: infoPopup
                anchor.window: topPanel
                anchor.rect.x: Math.max(10, topPanel.width - 280)
                anchor.rect.y: 62
                width: 260
                height: 190
                visible: root.popupAbierto === "centro"
                color: "transparent"
                grabFocus: true

                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: "#F00B1426"
                    border.color: "#8500BFFF"
                    border.width: 1

                    Column {
                        anchors.fill: parent
                        anchors.margins: 17
                        spacing: 13

                        Text {
                            text: "MINATO CONTROL CENTER"
                            color: "#00BFFF"
                            font.bold: true
                            font.pixelSize: 13
                        }

                        Text {
                            text: "Wi-Fi: " + root.wifi
                            color: "white"
                            font.pixelSize: 12
                        }

                        Text {
                            text: "Volumen: " + root.volumen
                            color: "white"
                            font.pixelSize: 12
                        }

                        Text {
                            text: "Batería: " + root.bateria
                            color: "white"
                            font.pixelSize: 12
                        }

                        Text {
                            text: "Abrir configuración del sistema  ›"
                            color: "#00BFFF"
                            font.pixelSize: 12

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.abrirAplicacion(["systemsettings"])
                                    root.popupAbierto = ""
                                }
                            }
                        }
                    }
                }
            }

            // CALENDARIO
            PopupWindow {
                id: calendarPopup
                anchor.window: topPanel
                anchor.rect.x: Math.max(10, topPanel.width - 280)
                anchor.rect.y: 62
                width: 250
                height: 125
                visible: root.popupAbierto === "calendario"
                color: "transparent"
                grabFocus: true

                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: "#F00B1426"
                    border.color: "#8500BFFF"
                    border.width: 1

                    Column {
                        anchors.centerIn: parent
                        spacing: 12

                        Text {
                            text: Qt.formatDate(new Date(), "dddd")
                            color: "#00BFFF"
                            font.pixelSize: 14
                            anchors.horizontalCenter: parent.horizontalCenter
                        }

                        Text {
                            text: Qt.formatDate(new Date(), "d 'de' MMMM 'de' yyyy")
                            color: "white"
                            font.pixelSize: 15
                            anchors.horizontalCenter: parent.horizontalCenter
                        }

                        Text {
                            text: "MINATO  •  CALENDAR"
                            color: "#80FFFFFF"
                            font.pixelSize: 10
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                }
            }

            BackgroundEffect.blurRegion: Region {
                item: glass
            }
        }
    }
}
