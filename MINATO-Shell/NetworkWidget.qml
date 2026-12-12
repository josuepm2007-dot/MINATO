import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Item {
    id: root
    implicitWidth: 300
    implicitHeight: 300

    property var networks: []

    Process {
        id: scanProcess
        // Filtra para quitar líneas vacías y ordena por señal
        command: ["bash", "-lc", "nmcli -t -f SSID,SIGNAL device wifi list | awk -F: '!seen[$1]++ && $1 != \"\" {print $1 \":\" $2}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split('\n')
                var list = []
                for (var i = 0; i < lines.length; i++) {
                    var parts = lines[i].split(':')
                    if (parts[0] && parts[0] !== "--") {
                        list.push({ ssid: parts[0], signal: parts[1] })
                    }
                }
                root.networks = list
            }
        }
    }

    Column {
        anchors.fill: parent
        spacing: 10

        Text { text: "Redes"; color: "#EAF3FF"; font.pixelSize: 14; font.bold: true }

        ListView {
            width: parent.width
            height: parent.height - 30
            model: root.networks
            delegate: Rectangle {
                width: parent.width
                height: 40
                radius: 8
                color: "#302B4263"
                border.color: "#555C91C5"

                Row {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10
                    Text { text: "📶"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: modelData.ssid; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    Item { width: parent.width - 100; height: 1 }
                    Text { text: modelData.signal + "%"; color: "#83CFFF"; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        connectProcess.command = ["bash", "-lc", "nmcli device wifi connect '" + modelData.ssid + "'"]
                        connectProcess.running = true
                    }
                }
            }
        }
    }

    Process { id: connectProcess; running: false }
}
