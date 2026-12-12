import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "config"
import "components"

Item {
    id: root

    property string activePlayer: "spotify"
    property var availablePlayers: ["spotify", "firefox", "elisa"]
    property string trackTitle: "Sin reproducción"
    property string trackArtist: "MINATO MPRIS"
    property string trackAlbum: ""
    property bool isPlaying: false
    property real positionSec: 0
    property real durationSec: 180
    property int systemVolume: 68
    property int appVolume: 85
    property string audioSink: "speakers"
    property string eqPreset: "flat"
    property string visualizerMode: "bars"
    property bool lyricsOnCover: false
    property string currentLyric: "Escuchando flujo MPRIS..."
    property int sleepRemainingSec: 0
    property bool isFavorite: false

    Process {
        id: mediaRunner
        running: false
    }

    Process {
        id: mprisPoller
        command: [
            "sh", "-c",
            "P='" + root.activePlayer + "'; " +
            "playerctl -p \"$P\" metadata --format '{{status}}|{{title}}|{{artist}}|{{album}}|{{position}}|{{mpris:length}}' 2>/dev/null"
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.trim().split("|")
                if (parts.length >= 4) {
                    root.isPlaying = (parts[0] === "Playing")
                    if (parts[1] && parts[1].length > 0) root.trackTitle = parts[1]
                    if (parts[2] && parts[2].length > 0) root.trackArtist = parts[2]
                    if (parts[3]) root.trackAlbum = parts[3]
                    if (parts[4]) root.positionSec = Math.round(parseInt(parts[4]) / 1000000)
                    if (parts[5] && parseInt(parts[5]) > 0) root.durationSec = Math.round(parseInt(parts[5]) / 1000000)
                }
            }
        }
    }

    Process {
        id: lyricsReader
        command: [
            "sh", "-c",
            "SCRIPT=\"$HOME/Desktop/MINATO/MINATO-Shell/get-lyrics.sh\"; " +
            "[ ! -x \"$SCRIPT\" ] && SCRIPT=\"$HOME/Desktop/MINATO/MINATO-Shell/scripts/get-lyrics.sh\"; " +
            "if [ -x \"$SCRIPT\" ]; then \"$SCRIPT\" \"" + root.trackArtist + "\" \"" + root.trackTitle + "\" | head -n 1; fi"
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                if (line.trim().length > 0) root.currentLyric = line.trim()
            }
        }
    }

    Timer {
        interval: 1500
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            mprisPoller.running = true
            if (root.lyricsOnCover && root.trackTitle !== "Sin reproducción") {
                lyricsReader.running = true
            }
        }
    }

    Timer {
        interval: 1000
        running: root.sleepRemainingSec > 0
        repeat: true
        onTriggered: {
            if (root.sleepRemainingSec > 1) {
                root.sleepRemainingSec -= 1
            } else {
                root.sleepRemainingSec = 0
                root.runMpris("pause")
                mediaRunner.command = ["notify-send", "MINATO Música", "Temporizador finalizado: reproducción pausada."]
                mediaRunner.running = true
            }
        }
    }

    function fmtTime(sec) {
        var s = Math.max(0, Math.floor(sec))
        var m = Math.floor(s / 60)
        var r = s % 60
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r
    }

    function runMpris(action) {
        mediaRunner.command = ["playerctl", "-p", root.activePlayer, action]
        mediaRunner.running = true
        mprisPoller.running = true
    }

    function setSystemVol(pct) {
        root.systemVolume = Math.max(0, Math.min(100, Math.round(pct)))
        mediaRunner.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (root.systemVolume / 100).toFixed(2)]
        mediaRunner.running = true
    }

    function setPlayerVol(pct) {
        root.appVolume = Math.max(0, Math.min(100, Math.round(pct)))
        mediaRunner.command = ["playerctl", "-p", root.activePlayer, "volume", (root.appVolume / 100).toFixed(2)]
        mediaRunner.running = true
    }

    function switchSink(target) {
        root.audioSink = target
        var pattern = target === "bluetooth" ? "bluez" : (target === "hdmi" ? "hdmi" : "analog")
        mediaRunner.command = [
            "sh", "-c",
            "SINK=$(pactl list short sinks 2>/dev/null | grep -i '" + pattern + "' | head -n1 | awk '{print $2}'); " +
            "if [ -n \"$SINK\" ]; then pactl set-default-sink \"$SINK\"; fi"
        ]
        mediaRunner.running = true
    }

    Process {
        id: appLauncher
        running: false
    }

    function openActiveApp() {
        var cmd = ""
        if (root.activePlayer === "spotify") {
            cmd = "if command -v spotify >/dev/null 2>&1; then nohup spotify >/dev/null 2>&1 & " +
                  "elif command -v flatpak >/dev/null 2>&1 && flatpak info com.spotify.Client >/dev/null 2>&1; then nohup flatpak run com.spotify.Client >/dev/null 2>&1 & " +
                  "else xdg-open https://open.spotify.com >/dev/null 2>&1 & fi"
        } else if (root.activePlayer === "firefox") {
            cmd = "nohup firefox >/dev/null 2>&1 &"
        } else {
            cmd = "nohup elisa >/dev/null 2>&1 &"
        }
        appLauncher.command = ["sh", "-c", cmd]
        appLauncher.running = true
    }

    function applyEqPreset(presetName) {
        root.eqPreset = presetName
        mediaRunner.command = [
            "sh", "-c",
            "if command -v easyeffects >/dev/null 2>&1; then easyeffects -l 'minato-" + presetName + "' >/dev/null 2>&1 || true; fi"
        ]
        mediaRunner.running = true
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0822"
        border.width: 1
        border.color: Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.72)

        Image {
            anchors.fill: parent
            source: "musica.png"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.34
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.05, 0.03, 0.14, 0.56)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

        // Top Bar: MPRIS Source + Visualizer Toggle + Sleep Timer
        GlassPanel {
            Layout.fillWidth: true
            height: 40
            cornerRadius: 12
            borderAccent: Theme.cyan

            RowLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 6

                Repeater {
                    model: root.availablePlayers
                    delegate: Rectangle {
                        required property string modelData
                        width: 72
                        height: 26
                        radius: 8
                        color: root.activePlayer === modelData ? Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.38) : "transparent"
                        border.width: root.activePlayer === modelData ? 1 : 0
                        border.color: Theme.cyan

                        Text {
                            anchors.centerIn: parent
                            text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                            color: root.activePlayer === modelData ? Theme.textPrimary : Theme.textMuted
                            font.pixelSize: 11
                            font.bold: root.activePlayer === modelData
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.activePlayer = modelData
                                mprisPoller.running = true
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Visualizer mode toggle
                Rectangle {
                    width: 114
                    height: 26
                    radius: 8
                    color: Qt.rgba(Theme.bgDeep.r, Theme.bgDeep.g, Theme.bgDeep.b, 0.7)
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 2
                        spacing: 2
                        Repeater {
                            model: [
                                { id: "bars", label: "Barras" },
                                { id: "wave", label: "Onda" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 6
                                color: root.visualizerMode === modelData.id ? Theme.bgElevated : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: root.visualizerMode === modelData.id ? Theme.cyan : Theme.textMuted
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.visualizerMode = modelData.id
                                }
                            }
                        }
                    }
                }

                // Sleep timer buttons
                Row {
                    spacing: 4
                    Repeater {
                        model: root.sleepRemainingSec > 0 ? [0] : [15, 30, 60]
                        delegate: Rectangle {
                            required property int modelData
                            width: root.sleepRemainingSec > 0 ? 64 : 36
                            height: 26
                            radius: 8
                            color: root.sleepRemainingSec > 0 ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.2) : Qt.rgba(1, 1, 1, 0.06)
                            border.width: root.sleepRemainingSec > 0 ? 1 : 0
                            border.color: Theme.cyan
                            Text {
                                anchors.centerIn: parent
                                text: root.sleepRemainingSec > 0 ? root.fmtTime(root.sleepRemainingSec) + " ×" : modelData + "m"
                                color: root.sleepRemainingSec > 0 ? Theme.cyan : Theme.textSecondary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.sleepRemainingSec = (modelData === 0 ? 0 : modelData * 60)
                            }
                        }
                    }
                }
            }
        }

        // Main Player + Cover/Karaoke + EQ Presets
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Cover + Karaoke overlay
            GlassPanel {
                Layout.preferredWidth: 190
                Layout.fillHeight: true
                borderAccent: Theme.cyan

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Rectangle {
                            width: 68; height: 24; radius: 7
                            color: root.lyricsOnCover ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.25) : Qt.rgba(0, 0, 0, 0.4)
                            border.width: 1
                            border.color: root.lyricsOnCover ? Theme.cyan : Theme.violet
                            Text {
                                anchors.centerIn: parent
                                text: "Karaoke"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.lyricsOnCover = !root.lyricsOnCover
                            }
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 26; height: 24; radius: 7
                            color: Qt.rgba(0, 0, 0, 0.4)
                            Text {
                                anchors.centerIn: parent
                                text: root.isFavorite ? "♥" : "♡"
                                color: root.isFavorite ? Theme.magenta : Theme.textSecondary
                                font.pixelSize: 13
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.isFavorite = !root.isFavorite
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            text: root.lyricsOnCover ? root.currentLyric : (root.trackAlbum.length > 0 ? root.trackAlbum : "MINATO Audio")
                            color: root.lyricsOnCover ? Theme.cyan : Theme.textPrimary
                            font.pixelSize: root.lyricsOnCover ? 13 : 12
                            font.bold: true
                        }
                    }
                }
            }

            // Track Metadata & Transport + EQ Preset Bar
            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.violet

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.trackTitle
                        color: Theme.textPrimary
                        font.pixelSize: 18
                        font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.trackArtist + " · " + root.fmtTime(root.positionSec) + " / " + root.fmtTime(root.durationSec)
                        color: Theme.textSecondary
                        font.pixelSize: 12
                    }

                    // Transport Controls
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 14
                        Repeater {
                            model: [
                                { cmd: "previous", label: "⏮", size: 34 },
                                { cmd: "play-pause", label: root.isPlaying ? "⏸" : "▶", size: 46 },
                                { cmd: "next", label: "⏭", size: 34 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: modelData.size
                                height: modelData.size
                                radius: modelData.size / 2
                                color: Theme.bgElevated
                                border.width: 2
                                border.color: modelData.cmd === "play-pause" ? Theme.violet : Theme.cyan
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: Theme.textPrimary
                                    font.pixelSize: 15
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runMpris(modelData.cmd)
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // EQ Preset Quick Bar (integrates with EasyEffects when available)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { id: "flat", label: "EQ Plano" },
                                { id: "bass", label: "Graves+" },
                                { id: "vocal", label: "Vocal" },
                                { id: "night", label: "Nocturno" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 28
                                radius: 8
                                color: root.eqPreset === modelData.id ? Theme.violet : Theme.bgElevated
                                border.width: 1
                                border.color: root.eqPreset === modelData.id ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.5)
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: Theme.textPrimary
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyEqPreset(modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Bottom Dual Mixer & PipeWire Sink Selector
        RowLayout {
            Layout.fillWidth: true
            height: 70
            spacing: 10

            // Dual Mixer Card
            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.cyan

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 12

                    Column {
                        spacing: 2
                        Text { text: "Sistema: " + root.systemVolume + "%"; color: Theme.cyan; font.pixelSize: 11; font.bold: true }
                        Row {
                            spacing: 4
                            Rectangle {
                                width: 28; height: 22; radius: 6; color: Theme.bgElevated
                                Text { anchors.centerIn: parent; text: "-"; color: Theme.textPrimary; font.bold: true }
                                MouseArea { anchors.fill: parent; onClicked: root.setSystemVol(root.systemVolume - 5) }
                            }
                            Rectangle {
                                width: 28; height: 22; radius: 6; color: Theme.bgElevated
                                Text { anchors.centerIn: parent; text: "+"; color: Theme.textPrimary; font.bold: true }
                                MouseArea { anchors.fill: parent; onClicked: root.setSystemVol(root.systemVolume + 5) }
                            }
                        }
                    }

                    Column {
                        spacing: 2
                        Text { text: root.activePlayer + ": " + root.appVolume + "%"; color: Theme.violet; font.pixelSize: 11; font.bold: true }
                        Row {
                            spacing: 4
                            Rectangle {
                                width: 28; height: 22; radius: 6; color: Theme.bgElevated
                                Text { anchors.centerIn: parent; text: "-"; color: Theme.textPrimary; font.bold: true }
                                MouseArea { anchors.fill: parent; onClicked: root.setPlayerVol(root.appVolume - 5) }
                            }
                            Rectangle {
                                width: 28; height: 22; radius: 6; color: Theme.bgElevated
                                Text { anchors.centerIn: parent; text: "+"; color: Theme.textPrimary; font.bold: true }
                                MouseArea { anchors.fill: parent; onClicked: root.setPlayerVol(root.appVolume + 5) }
                            }
                        }
                    }
                }
            }

            // Audio Output Sink Switcher + Real App Launcher
            GlassPanel {
                Layout.preferredWidth: 320
                Layout.fillHeight: true
                borderAccent: Theme.violet

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6
                    Repeater {
                        model: [
                            { id: "speakers", label: "PC" },
                            { id: "bluetooth", label: "BT" },
                            { id: "hdmi", label: "HDMI" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 8
                            color: root.audioSink === modelData.id ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.25) : Theme.bgElevated
                            border.width: 1
                            border.color: root.audioSink === modelData.id ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.4)
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.switchSink(modelData.id)
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 74
                        Layout.fillHeight: true
                        radius: 8
                        color: Qt.rgba(Theme.emerald.r, Theme.emerald.g, Theme.emerald.b, 0.18)
                        border.width: 1
                        border.color: Theme.emerald
                        Text {
                            anchors.centerIn: parent
                            text: "Abrir ↗"
                            color: Theme.textPrimary
                            font.pixelSize: 11
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openActiveApp()
                        }
                    }
                }
            }
        }
    }
    }
}
