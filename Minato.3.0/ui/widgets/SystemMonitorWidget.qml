import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Item {
    id: root

    property real cpuUsage: 0
    property real ramUsage: 0
    property real temp: 0

    Process {
        id: cpuProcess
        command: ["bash", "-lc", "top -bn1 | grep 'Cpu(s)' | awk '{print $2 + $4}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var val = parseFloat(text.trim())
                if (!isNaN(val)) root.cpuUsage = val / 100.0
            }
        }
    }
    Process {
        id: ramProcess
        command: ["bash", "-lc", "free | grep Mem | awk '{print $3/$2 * 100.0}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var val = parseFloat(text.trim())
                if (!isNaN(val)) root.ramUsage = val / 100.0
            }
        }
    }
    Process {
        id: tempProcess
        command: ["bash", "-lc", "sensors | grep 'Package id 0' | awk '{print $4}' | tr -d '+°C'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var val = parseFloat(text.trim())
                if (!isNaN(val)) root.temp = val
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            cpuProcess.running = true
            ramProcess.running = true
            tempProcess.running = true
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#302B4263"
        border.color: "#555C91C5"

        Column {
            anchors.centerIn: parent
            spacing: 20

            Column {
                spacing: 2
                Text { text: "CPU"; color: "#EAF3FF"; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: Math.round(root.cpuUsage * 100) + "%"; color: "#83CFFF"; font.pixelSize: 14; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                Rectangle {
                    width: 60; height: 4; radius: 2; color: "#39465F"; anchors.horizontalCenter: parent.horizontalCenter
                    Rectangle { width: parent.width * root.cpuUsage; height: parent.height; radius: 2; color: "#55BFFF" }
                }
            }

            Column {
                spacing: 2
                Text { text: "RAM"; color: "#EAF3FF"; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: Math.round(root.ramUsage * 100) + "%"; color: "#83CFFF"; font.pixelSize: 14; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                Rectangle {
                    width: 60; height: 4; radius: 2; color: "#39465F"; anchors.horizontalCenter: parent.horizontalCenter
                    Rectangle { width: parent.width * root.ramUsage; height: parent.height; radius: 2; color: "#55BFFF" }
                }
            }

            Column {
                spacing: 2
                Text { text: "TEMP"; color: "#EAF3FF"; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: Math.round(root.temp) + "°C"; color: "#83CFFF"; font.pixelSize: 14; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                Rectangle {
                    width: 60; height: 4; radius: 2; color: "#39465F"; anchors.horizontalCenter: parent.horizontalCenter
                    Rectangle { width: parent.width * (root.temp / 100.0); height: parent.height; radius: 2; color: "#55BFFF" }
                }
            }
        }
    }
}
