import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Item {
    id: root
    implicitWidth: 200
    implicitHeight: 100

    property string trackTitle: "No Media"
    property string trackArtist: ""
    property bool isPlaying: false

    // Proceso para buscar el reproductor prioritario (Spotify primero, luego el resto)
    Process {
        id: playerSelector
        command: ["bash", "-lc", "playerctl -l | grep -i spotify || playerctl -l | head -n 1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var player = text.trim()
                if (player !== "") {
                    // Actualizar título, artista y estado usando ESE reproductor
                    titleProcess.command = ["bash", "-lc", "playerctl -p '" + player + "' metadata --format '{{title}}' 2>/dev/null || echo 'No Media'"]
                    artistProcess.command = ["bash", "-lc", "playerctl -p '" + player + "' metadata --format '{{artist}}' 2>/dev/null || echo ''"]
                    statusProcess.command = ["bash", "-lc", "playerctl -p '" + player + "' status 2>/dev/null || echo 'Stopped'"]
                    
                    titleProcess.running = true
                    artistProcess.running = true
                    statusProcess.running = true
                } else {
                    root.trackTitle = "No Media"
                    root.trackArtist = ""
                    root.isPlaying = false
                }
            }
        }
    }

    Process {
        id: titleProcess
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.trackTitle = text.trim()
        }
    }

    Process {
        id: artistProcess
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.trackArtist = text.trim()
        }
    }

    Process {
        id: statusProcess
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.isPlaying = (text.trim() === "Playing")
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: playerSelector.running = true
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#302B4263"
        border.color: "#555C91C5"

        Column {
            anchors.centerIn: parent
            spacing: 6

            Text {
                text: root.trackTitle
                color: root.trackTitle !== "No Media" ? "#EAF3FF" : "#7188A8"
                font.pixelSize: 13
                font.bold: true
                anchors.horizontalCenter: parent.horizontalCenter
                elide: Text.ElideRight
                width: 170
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                text: root.trackArtist
                color: root.trackTitle !== "No Media" ? "#83CFFF" : "#555C91C5"
                font.pixelSize: 11
                anchors.horizontalCenter: parent.horizontalCenter
                elide: Text.ElideRight
                width: 170
                horizontalAlignment: Text.AlignHCenter
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 20
                topPadding: 5

                Text {
                    text: "⏮"
                    color: "#EAF3FF"
                    font.pixelSize: 16
                    MouseArea { anchors.fill: parent; onClicked: { prevProcess.running = true } }
                }
                Text {
                    text: root.isPlaying ? "⏸" : "▶"
                    color: "#69C8FF"
                    font.pixelSize: 18
                    MouseArea { anchors.fill: parent; onClicked: { toggleProcess.running = true } }
                }
                Text {
                    text: "⏭"
                    color: "#EAF3FF"
                    font.pixelSize: 16
                    MouseArea { anchors.fill: parent; onClicked: { nextProcess.running = true } }
                }
            }
        }
    }

    // Procesos de control (usan el mismo selector)
    Process { id: prevProcess; command: ["bash", "-lc", "playerctl previous 2>/dev/null || true"]; running: false }
    Process { id: toggleProcess; command: ["bash", "-lc", "playerctl play-pause 2>/dev/null || true"]; running: false }
    Process { id: nextProcess; command: ["bash", "-lc", "playerctl next 2>/dev/null || true"]; running: false }
}
