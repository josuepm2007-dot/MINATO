import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Item {
    id: root
    implicitHeight: 40

    property bool menuOpen: false

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: "#302B4263"
        border.color: "#555C91C5"

        // Texto de marca a la derecha (fijo)
        Text {
            text: "MINATO • CONTROL CENTER"
            color: "#7188A8"
            font.pixelSize: 10
            font.letterSpacing: 1
            anchors.right: parent.right
            anchors.rightMargin: 15
            anchors.verticalCenter: parent.verticalCenter
        }

        // Botones CENTRADOS
        Row {
            anchors.centerIn: parent
            spacing: 40

            // Reposo
            Item {
                width: 90
                height: 30
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { text: "🌙"; font.pixelSize: 16; color: "#A96FFF"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Reposo"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: suspendProcess.running = true
                }
            }

            // Reiniciar
            Item {
                width: 90
                height: 30
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { text: "⟳"; font.pixelSize: 16; color: "#55BFFF"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Reiniciar"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: rebootProcess.running = true
                }
            }

            // Apagar
            Item {
                width: 90
                height: 30
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { text: "⏻"; font.pixelSize: 16; color: "#55FF88"; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 1 }
                    Text { text: "Apagar"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: poweroffProcess.running = true
                }
            }

            // Menú Sesión
            Item {
                width: 90
                height: 30
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { text: "➜"; font.pixelSize: 16; color: "#A96FFF"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Sesión"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "▾"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.menuOpen = !root.menuOpen
                }

                // Menú desplegable
                Rectangle {
                    visible: root.menuOpen
                    width: 160
                    height: 110
                    radius: 12
                    color: "#EE0A0F1A"
                    border.color: "#665D8FE8"
                    anchors.bottom: parent.top
                    anchors.bottomMargin: 10
                    anchors.horizontalCenter: parent.horizontalCenter

                    Column {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4

                        // Bloquear
                        Item {
                            width: parent.width
                            height: 30
                            Row {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: "🔒"; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Bloquear"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.menuOpen = false
                                    lockProcess.running = true
                                }
                            }
                        }

                        // Cerrar sesión
                        Item {
                            width: parent.width
                            height: 30
                            Row {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: "➜"; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Cerrar sesión"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.menuOpen = false
                                    logoutProcess.running = true
                                }
                            }
                        }

                        // Cambiar usuario
                        Item {
                            width: parent.width
                            height: 30
                            Row {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: "👤"; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Cambiar usuario"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.menuOpen = false
                                    switchUserProcess.running = true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Procesos
    Process { id: suspendProcess; command: ["bash", "-lc", "systemctl suspend"]; running: false }
    Process { id: rebootProcess; command: ["bash", "-lc", "systemctl reboot"]; running: false }
    Process { id: poweroffProcess; command: ["bash", "-lc", "systemctl poweroff"]; running: false }
    Process { id: lockProcess; command: ["bash", "-lc", "loginctl lock-session"]; running: false }
    Process { id: logoutProcess; command: ["bash", "-lc", "sudo systemctl restart sddm"]; running: false }
    Process { id: switchUserProcess; command: ["bash", "-lc", "dm-tool switch-to-greeter"]; running: false }
}
