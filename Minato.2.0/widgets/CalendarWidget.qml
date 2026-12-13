import QtQuick
import QtQuick.Controls
import Quickshell

Item {
    id: root

    property date currentDate: new Date()
    property int currentMonth: currentDate.getMonth()
    property int currentYear: currentDate.getFullYear()
    property int currentDay: currentDate.getDate()

    readonly property var monthNames: ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]
    readonly property var dayNames: ["Lu", "Ma", "Mi", "Ju", "Vi", "Sá", "Do"]

    function getFirstDayOfMonth(year, month) {
        var day = new Date(year, month, 1).getDay()
        return day === 0 ? 6 : day - 1
    }

    function getDaysInMonth(year, month) {
        return new Date(year, month + 1, 0).getDate()
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#302B4263"
        border.color: "#555C91C5"

        // La columna LLENA la caja, pero con márgenes para que no se pegue a los bordes
        Column {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            // Cabecera (Centrada)
            Item {
                width: parent.width
                height: 24
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        text: "‹"
                        color: "#69C8FF"
                        font.pixelSize: 18
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (root.currentMonth === 0) { root.currentMonth = 11; root.currentYear-- }
                                else root.currentMonth--
                            }
                        }
                    }
                    Text {
                        text: root.monthNames[root.currentMonth] + " " + root.currentYear
                        color: "#EAF3FF"
                        font.pixelSize: 14
                        font.bold: true
                    }
                    Text {
                        text: "›"
                        color: "#69C8FF"
                        font.pixelSize: 18
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (root.currentMonth === 11) { root.currentMonth = 0; root.currentYear++ }
                                else root.currentMonth++
                            }
                        }
                    }
                }
            }

            // Días de la semana (Ocupan todo el ancho)
            Row {
                width: parent.width
                spacing: 0
                Repeater {
                    model: root.dayNames
                    Text {
                        width: parent.width / 7
                        text: modelData
                        color: "#7188A8"
                        font.pixelSize: 10
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            // Cuadrícula (Ocupa todo el ancho)
            Grid {
                width: parent.width
                columns: 7
                spacing: 2

                Repeater {
                    model: root.getFirstDayOfMonth(root.currentYear, root.currentMonth)
                    Item { width: parent.width / 7; height: 32 }
                }

                Repeater {
                    model: root.getDaysInMonth(root.currentYear, root.currentMonth)
                    Item {
                        width: parent.width / 7
                        height: 32
                        Text {
                            anchors.centerIn: parent
                            text: index + 1
                            color: (index + 1) === root.currentDay && root.currentMonth === new Date().getMonth() && root.currentYear === new Date().getFullYear() ? "#55FF88" : "#EAF3FF"
                            font.pixelSize: 12
                            font.bold: (index + 1) === root.currentDay
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: 24; height: 24; radius: 12
                            color: "transparent"
                            border.width: (index + 1) === root.currentDay ? 1 : 0
                            border.color: "#55FF88"
                        }
                    }
                }
            }
        }
    }
}
