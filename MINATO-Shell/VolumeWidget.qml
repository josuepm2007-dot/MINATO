import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Item {
    id: root
    implicitWidth: 0
    implicitHeight: 200

    property real speakerVol: 0.95
    property real micVol: 1.0
    property real appVol: 1.0

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#302B4263"
        border.color: "#555C91C5"

        // Row centrado horizontal y verticalmente
        Row {
            anchors.centerIn: parent
            spacing: 15

            // Altavoces
            Column {
                spacing: 5
                Text { text: "🔊"; font.pixelSize: 16; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Speakers"; color: "#EAF3FF"; font.pixelSize: 10; anchors.horizontalCenter: parent.horizontalCenter }
                Item {
                    width: 20; height: 80; anchors.horizontalCenter: parent.horizontalCenter
                    Rectangle { width: 6; height: parent.height; radius: 3; color: "#39465F"; anchors.centerIn: parent }
                    Rectangle { width: 6; height: parent.height * root.speakerVol; radius: 3; color: "#55BFFF"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
                    Rectangle { width: 12; height: 12; radius: 6; color: "#EAF7FF"; border.color: "#55BFFF"; border.width: 2; x: (parent.width - width) / 2; y: (parent.height * (1 - root.speakerVol)) - (height / 2) }
                    MouseArea {
                        anchors.fill: parent
                        onPositionChanged: (mouse) => {
                            if (pressed) {
                                var newVol = 1.0 - (mouse.y / height)
                                newVol = Math.max(0.0, Math.min(1.0, newVol))
                                root.speakerVol = newVol
                                speakerProcess.command = ["bash", "-lc", "wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (newVol.toFixed(2))]
                                speakerProcess.running = true
                            }
                        }
                    }
                }
                Text { text: Math.round(root.speakerVol * 100) + "%"; color: "#83CFFF"; font.pixelSize: 10; anchors.horizontalCenter: parent.horizontalCenter }
            }

            // Micrófono
            Column {
                spacing: 5
                Text { text: "🎤"; font.pixelSize: 16; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Mic"; color: "#EAF3FF"; font.pixelSize: 10; anchors.horizontalCenter: parent.horizontalCenter }
                Item {
                    width: 20; height: 80; anchors.horizontalCenter: parent.horizontalCenter
                    Rectangle { width: 6; height: parent.height; radius: 3; color: "#39465F"; anchors.centerIn: parent }
                    Rectangle { width: 6; height: parent.height * root.micVol; radius: 3; color: "#55BFFF"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
                    Rectangle { width: 12; height: 12; radius: 6; color: "#EAF7FF"; border.color: "#55BFFF"; border.width: 2; x: (parent.width - width) / 2; y: (parent.height * (1 - root.micVol)) - (height / 2) }
                    MouseArea {
                        anchors.fill: parent
                        onPositionChanged: (mouse) => {
                            if (pressed) {
                                var newVol = 1.0 - (mouse.y / height)
                                newVol = Math.max(0.0, Math.min(1.0, newVol))
                                root.micVol = newVol
                                micProcess.command = ["bash", "-lc", "wpctl set-volume @DEFAULT_AUDIO_SOURCE@ " + (newVol.toFixed(2))]
                                micProcess.running = true
                            }
                        }
                    }
                }
                Text { text: Math.round(root.micVol * 100) + "%"; color: "#83CFFF"; font.pixelSize: 10; anchors.horizontalCenter: parent.horizontalCenter }
            }

            // Apps
            Column {
                spacing: 5
                Text { text: "🌐"; font.pixelSize: 16; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Apps"; color: "#EAF3FF"; font.pixelSize: 10; anchors.horizontalCenter: parent.horizontalCenter }
                Item {
                    width: 20; height: 80; anchors.horizontalCenter: parent.horizontalCenter
                    Rectangle { width: 6; height: parent.height; radius: 3; color: "#39465F"; anchors.centerIn: parent }
                    Rectangle { width: 6; height: parent.height * root.appVol; radius: 3; color: "#55BFFF"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
                    Rectangle { width: 12; height: 12; radius: 6; color: "#EAF7FF"; border.color: "#55BFFF"; border.width: 2; x: (parent.width - width) / 2; y: (parent.height * (1 - root.appVol)) - (height / 2) }
                    MouseArea {
                        anchors.fill: parent
                        onPositionChanged: (mouse) => {
                            if (pressed) {
                                var newVol = 1.0 - (mouse.y / height)
                                newVol = Math.max(0.0, Math.min(1.0, newVol))
                                root.appVol = newVol
                                appProcess.command = ["bash", "-lc", "wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (newVol.toFixed(2))]
                                appProcess.running = true
                            }
                        }
                    }
                }
                Text { text: Math.round(root.appVol * 100) + "%"; color: "#83CFFF"; font.pixelSize: 10; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }

    Process { id: speakerProcess; running: false }
    Process { id: micProcess; running: false }
    Process { id: appProcess; running: false }
}
