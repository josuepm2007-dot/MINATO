import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    readonly property color cBg: "#0E0820"
    readonly property color cCard: "#A6140A29"
    readonly property color cEdge: "#6A48B8"
    readonly property color cText: "#FFFFFF"
    readonly property color cSub: "#C4BAEB"
    readonly property color cAccent: "#00E5FF"
    readonly property color cPurple: "#B84DFF"
    readonly property color cGreen: "#2EE66B"

    property var bgCandidates: ["musica.png", "musica.jpg", "musica.jpeg", "musica.webp", "musica.img"]
    property int bgIdx: 0

    property string trackTitle: "Sin reproducción"
    property string trackArtist: "Artista"
    property string trackArtUrl: ""
    property bool isPlaying: false
    property bool connected: false
    property real position: 0
    property real length: 1
    property real volume: 0.78
    property bool shuffleOn: false
    property string loopMode: "None"
    property bool modesSupported: false
    property var visualizerData: []
    property var recent: []
    property string lastKey: ""
    readonly property int barCount: 56
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0

    readonly property var modeButtons: modesSupported
        ? [ { icon: "⇄", act: "shuffle", active: shuffleOn },
            { icon: "↻", act: "loopPlaylist", active: loopMode === "Playlist" },
            { icon: "↻¹", act: "loopTrack", active: loopMode === "Track" } ]
        : [ { icon: "−10 s", act: "back", active: false },
            { icon: "↺ Inicio", act: "restart", active: false },
            { icon: "+10 s", act: "fwd", active: false } ]

    readonly property string saveScript:
        'f="$HOME/.cache/minato-music-history.tsv"; mkdir -p "$HOME/.cache"; ' +
        'printf "%s\\t%s\\t%s\\n" "$1" "$2" "$3" >> "$f"; ' +
        'tail -n 40 "$f" > "$f.tmp" && mv "$f.tmp" "$f"'

    readonly property string openScript:
        'busctl --user call org.mpris.MediaPlayer2.spotify /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2 Raise >/dev/null 2>&1 || ' +
        '{ nohup sh -c "spotify || flatpak run com.spotify.Client" >/dev/null 2>&1 & }; ' +
        'hyprctl dispatch focuswindow "class:^(spotify|Spotify)$" >/dev/null 2>&1 || true'

    Process {
        id: metaProc
        command: ["bash", "-lc", "playerctl metadata --format '{{status}}@@{{title}}@@{{artist}}@@{{mpris:artUrl}}@@{{mpris:length}}@@{{mpris:trackid}}' 2>/dev/null"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.applyMeta(text) }
    }
    Process {
        id: posProc
        command: ["bash", "-lc", "playerctl position 2>/dev/null || echo 0"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.position = parseFloat(text.trim()) || 0 }
    }
    Process {
        id: volProc
        command: ["bash", "-lc", "playerctl volume 2>/dev/null || echo 0.78"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseFloat(text.trim())
                if (!volArea.pressed && !isNaN(v)) root.volume = Math.max(0, Math.min(1, v))
            }
        }
    }
    Process {
        id: modeProc
        command: ["bash", "-lc", "echo \"$(playerctl shuffle 2>/dev/null)@@$(playerctl loop 2>/dev/null)\""]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var p = text.trim().split("@@")
                root.modesSupported = (p[0] === "On" || p[0] === "Off")
                if (root.modesSupported) {
                    root.shuffleOn = (p[0] === "On")
                    root.loopMode = p[1] || "None"
                }
            }
        }
    }
    Process {
        command: ["bash", "-lc", "tail -n 12 \"$HOME/.cache/minato-music-history.tsv\" 2>/dev/null"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.loadRecent(text) }
    }

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            metaProc.running = true
            posProc.running = true
            volProc.running = true
            modeProc.running = true
        }
    }

    Timer {
        interval: 90; running: true; repeat: true
        onTriggered: {
            var d = []
            for (var i = 0; i < root.barCount; i++)
                d.push(root.isPlaying ? Math.random() : 0.05)
            root.visualizerData = d
        }
    }

    function applyMeta(raw) {
        var r = raw.trim()
        if (r === "") {
            connected = false
            isPlaying = false
            trackTitle = "Sin reproducción"
            trackArtist = "Artista"
            trackArtUrl = ""
            return
        }
        var p = r.split("@@")
        if (p.length >= 4) {
            connected = true
            isPlaying = p[0] === "Playing"
            trackTitle = p[1] || "Sin título"
            trackArtist = p[2] || "Artista"
            trackArtUrl = p[3] || ""
            if (p[4]) length = Math.max(1, parseFloat(p[4]) / 1000000)
            var isAd = (p[5] || "").indexOf("/com/spotify/ad/") >= 0
            if (!isAd && p[1]) pushRecent(p[1], p[2] || "", p[3] || "")
        }
    }

    function pushRecent(title, artist, art) {
        var key = title + "|" + artist
        if (key === lastKey) {
            if (recent.length > 0 && recent[0].art === "" && art !== "") {
                var fix = recent.slice()
                fix[0] = { title: title, artist: artist, art: art }
                recent = fix
            }
            return
        }
        lastKey = key
        var h = [ { title: title, artist: artist, art: art } ]
        for (var i = 0; i < recent.length; i++)
            if (recent[i].title + "|" + recent[i].artist !== key) h.push(recent[i])
        recent = h.slice(0, 8)
        Quickshell.execDetached(["bash", "-lc", saveScript, "_", title, artist, art])
    }

    function loadRecent(raw) {
        var lines = raw.trim().split("\n")
        var h = recent.slice()
        for (var i = lines.length - 1; i >= 0; i--) {
            var f = lines[i].split("\t")
            if (f.length < 2 || !f[0]) continue
            var key = f[0] + "|" + f[1]
            var exists = false
            for (var j = 0; j < h.length; j++)
                if (h[j].title + "|" + h[j].artist === key) { exists = true; break }
            if (!exists) h.push({ title: f[0], artist: f[1], art: f[2] || "" })
        }
        recent = h.slice(0, 8)
    }

    function control(action) {
        Quickshell.execDetached(["bash", "-lc", "playerctl " + action + " 2>/dev/null || true"])
    }

    function doMode(act) {
        if (act === "shuffle") {
            shuffleOn = !shuffleOn
            control("shuffle Toggle")
        } else if (act === "loopPlaylist") {
            loopMode = (loopMode === "Playlist") ? "None" : "Playlist"
            control("loop " + loopMode)
        } else if (act === "loopTrack") {
            loopMode = (loopMode === "Track") ? "None" : "Track"
            control("loop " + loopMode)
        } else if (act === "loopCycle") {
            loopMode = loopMode === "None" ? "Playlist" : (loopMode === "Playlist" ? "Track" : "None")
            control("loop " + loopMode)
        } else if (act === "back") {
            control("position 10-")
        } else if (act === "fwd") {
            control("position 10+")
        } else if (act === "restart") {
            position = 0
            control("position 0")
        }
    }

    function openSpotify() {
        Quickshell.execDetached(["bash", "-lc", openScript])
    }

    function fmt(s) {
        var t = Math.max(0, Math.floor(s))
        return ("0" + Math.floor(t / 60)).slice(-2) + ":" + ("0" + (t % 60)).slice(-2)
    }

    // FONDO NEÓN
    Rectangle {
        anchors.fill: parent
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#221048" }
            GradientStop { position: 1.0; color: root.cBg }
        }
        border.color: root.cAccent
        border.width: 1.2
    }

    Image {
        id: bgImg
        anchors.fill: parent
        visible: false
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        source: Qt.resolvedUrl(root.bgCandidates[root.bgIdx])
        onStatusChanged: {
            if (status === Image.Error && root.bgIdx < root.bgCandidates.length - 1)
                root.bgIdx++
        }
    }
    Rectangle {
        id: bgMask
        anchors.fill: parent
        radius: 16
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: bgImg
        visible: bgImg.status === Image.Ready
        maskEnabled: true
        maskSource: bgMask
        brightness: -0.08
        saturation: 0.22
    }
    Rectangle {
        anchors.fill: parent
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#6600E5FF" }
            GradientStop { position: 0.5; color: "#4D120826" }
            GradientStop { position: 1.0; color: "#80B84DFF" }
        }
        opacity: 0.35
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            Layout.preferredHeight: 0
            spacing: 14

            // ---- Carátula principal ----
            Item {
                Layout.fillHeight: true
                Layout.preferredWidth: height
                Layout.maximumWidth: root.width * 0.31

                Rectangle {
                    anchors.fill: parent
                    radius: 22
                    color: root.cCard
                    border.color: root.cAccent
                    border.width: 1.5
                }

                Image {
                    id: albumArt
                    anchors.fill: parent
                    source: root.trackArtUrl
                    fillMode: Image.PreserveAspectCrop
                    visible: root.trackArtUrl !== ""
                    asynchronous: true
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskSource: albumArtMask
                        maskEnabled: true
                    }
                }
                Rectangle {
                    id: albumArtMask
                    anchors.fill: parent
                    radius: 22
                    visible: false
                    layer.enabled: true
                }

                Text {
                    anchors.centerIn: parent
                    text: "🎵"
                    font.pixelSize: 52
                    visible: root.trackArtUrl === ""
                }
            }

            // ---- Centro (con clip para no invadir la lista derecha) ----
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 160
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.rightMargin: 4
                    spacing: 4

                    RowLayout {
                        spacing: 8
                        Rectangle {
                            width: 18; height: 18; radius: 9; color: root.cGreen
                            Text { anchors.centerIn: parent; text: "♪"; color: "#0A0A0A"; font.pixelSize: 11; font.bold: true }
                        }
                        Text {
                            text: "Spotify · " + (root.isPlaying ? "Reproduciendo" : "En pausa")
                            color: root.cAccent
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.trackTitle
                        color: root.cText
                        font.pixelSize: 23
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.trackArtist
                        color: root.cSub
                        font.pixelSize: 15
                        elide: Text.ElideRight
                    }

                    Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }

                    Item {
                        id: viz
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        readonly property real gap: 3
                        readonly property real barW: Math.max(2, (width - gap * (root.barCount - 1)) / root.barCount)
                        Repeater {
                            model: root.barCount
                            Rectangle {
                                readonly property real env: 0.12 + 0.88 * Math.exp(-Math.pow((index - root.barCount / 2) / (root.barCount * 0.26), 2))
                                x: index * (viz.barW + viz.gap)
                                width: viz.barW
                                height: Math.max(3, env * (root.visualizerData[index] !== undefined ? root.visualizerData[index] : 0.05) * viz.height)
                                y: viz.height - height
                                radius: width / 2
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: root.cAccent }
                                    GradientStop { position: 0.55; color: root.cPurple }
                                    GradientStop { position: 1.0; color: "#5B2BD9" }
                                }
                                Behavior on height { NumberAnimation { duration: 90 } }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 5; radius: 2.5; color: "#2E204A" }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * root.progress
                            height: 5; radius: 2.5
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: root.cAccent }
                                GradientStop { position: 1.0; color: root.cPurple }
                            }
                        }
                        Rectangle {
                            x: Math.max(0, Math.min(parent.width - width, parent.width * root.progress - width / 2))
                            anchors.verticalCenter: parent.verticalCenter
                            width: 13; height: 13; radius: 6.5
                            color: "#FFFFFF"
                            border.color: root.cAccent
                            border.width: 2
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: (m) => {
                                var s = Math.max(0, Math.min(1, m.x / width)) * root.length
                                root.position = s
                                root.control("position " + s.toFixed(1))
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 13
                        Text { text: root.fmt(root.position); color: root.cSub; font.pixelSize: 11; anchors.left: parent.left }
                        Text { text: root.fmt(root.length); color: root.cSub; font.pixelSize: 11; anchors.right: parent.right }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 14

                        Item {
                            width: 34; height: 34
                            Text {
                                anchors.centerIn: parent
                                text: root.modesSupported ? "⇄" : "−10"
                                font.pixelSize: root.modesSupported ? 20 : 13
                                font.bold: true
                                color: (root.modesSupported && root.shuffleOn) ? root.cAccent : (leftMa.containsMouse ? root.cText : root.cSub)
                            }
                            MouseArea {
                                id: leftMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.doMode(root.modesSupported ? "shuffle" : "back")
                            }
                        }

                        Rectangle {
                            width: 38; height: 38; radius: 19
                            color: prevMa.containsMouse ? "#2A1D4A" : "#1A1130"
                            border.color: root.cAccent
                            border.width: 1
                            Text { anchors.centerIn: parent; text: "⏮"; color: root.cText; font.pixelSize: 16 }
                            MouseArea { id: prevMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.control("previous") }
                        }

                        Rectangle {
                            width: 52; height: 52; radius: 26
                            color: playMa.containsMouse ? "#2A1D5A" : "#1D1240"
                            border.color: root.cPurple
                            border.width: 3
                            Row {
                                anchors.centerIn: parent
                                spacing: 5
                                visible: root.isPlaying
                                Rectangle { width: 6; height: 18; radius: 2; color: "#FFFFFF" }
                                Rectangle { width: 6; height: 18; radius: 2; color: "#FFFFFF" }
                            }
                            Text {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: 2
                                visible: !root.isPlaying
                                text: "▶"
                                color: "#FFFFFF"
                                font.pixelSize: 20
                            }
                            MouseArea { id: playMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.control("play-pause") }
                        }

                        Rectangle {
                            width: 38; height: 38; radius: 19
                            color: nextMa.containsMouse ? "#2A1D4A" : "#1A1130"
                            border.color: root.cAccent
                            border.width: 1
                            Text { anchors.centerIn: parent; text: "⏭"; color: root.cText; font.pixelSize: 16 }
                            MouseArea { id: nextMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.control("next") }
                        }

                        Item {
                            width: 34; height: 34
                            Text {
                                anchors.centerIn: parent
                                text: root.modesSupported ? (root.loopMode === "Track" ? "↻¹" : "↻") : "+10"
                                font.pixelSize: root.modesSupported ? 20 : 13
                                font.bold: true
                                color: (root.modesSupported && root.loopMode !== "None") ? root.cAccent : (rightMa.containsMouse ? root.cText : root.cSub)
                            }
                            MouseArea {
                                id: rightMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.doMode(root.modesSupported ? "loopCycle" : "fwd")
                            }
                        }
                    }
                }
            }

            // ---- Lista de reproducción ----
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: root.width * 0.32
                Layout.minimumWidth: 210
                Layout.maximumWidth: root.width * 0.35
                radius: 16
                color: root.cCard
                border.color: root.cPurple
                border.width: 1.4
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    RowLayout {
                        Layout.bottomMargin: 2
                        spacing: 10
                        Text { text: "☰"; color: root.cAccent; font.pixelSize: 17 }
                        Text { text: "Lista de reproducción"; color: root.cText; font.pixelSize: 14; font.bold: true }
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        model: root.recent
                        boundsBehavior: Flickable.StopAtBounds
                        flickDeceleration: 4000
                        maximumFlickVelocity: 6000

                        WheelHandler {
                            onWheel: (event) => {
                                if (event.angleDelta.y > 0) {
                                    contentY = Math.max(0, contentY - 80)
                                } else {
                                    contentY = Math.min(contentHeight - height, contentY + 80)
                                }
                            }
                        }

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: 44
                            radius: 8
                            color: (index === 0 && root.connected) ? "#CC2A1B52" : (itemMa.containsMouse ? "#8022163F" : "transparent")
                            border.color: (index === 0 && root.connected) ? root.cAccent : "transparent"
                            border.width: (index === 0 && root.connected) ? 1.2 : 0

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 4
                                spacing: 8

                                Rectangle {
                                    Layout.preferredHeight: parent.height - 8
                                    Layout.preferredWidth: parent.height - 8
                                    radius: height / 2
                                    color: "#2B2150"
                                    border.color: (index === 0 && root.connected) ? root.cAccent : root.cEdge
                                    border.width: 1
                                    clip: true
                                    Image {
                                        anchors.fill: parent
                                        source: modelData.art
                                        fillMode: Image.PreserveAspectCrop
                                        visible: modelData.art !== ""
                                        asynchronous: true
                                    }
                                    Text { anchors.centerIn: parent; text: "🎵"; font.pixelSize: 12; visible: modelData.art === "" }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.title
                                        color: root.cText
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.artist
                                        color: root.cSub
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }

                                Item {
                                    visible: index === 0 && root.connected
                                    Layout.preferredWidth: 24
                                    Layout.fillHeight: true
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 2
                                        Repeater {
                                            model: 3
                                            Rectangle {
                                                width: 4; radius: 1
                                                anchors.bottom: parent.bottom
                                                color: root.cAccent
                                                height: root.isPlaying ? 6 + (root.visualizerData[index * 7] || 0.3) * 10 : 6
                                                Behavior on height { NumberAnimation { duration: 90 } }
                                            }
                                        }
                                    }
                                }
                            }
                            MouseArea { id: itemMa; anchors.fill: parent; hoverEnabled: true }
                        }
                    }
                }
            }
        }

        // FILA INFERIOR (3 cajas alineadas)
        RowLayout {
            Layout.fillWidth: true
            Layout.minimumHeight: 82
            Layout.preferredHeight: 82
            Layout.maximumHeight: 82
            spacing: 12

            // Volumen
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 5
                Layout.fillHeight: true
                radius: 14
                color: root.cCard
                border.color: root.cAccent
                border.width: 1.3
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "🔊"; font.pixelSize: 14; color: root.cAccent }
                        Text { text: "Volumen"; color: root.cText; font.pixelSize: 13; font.bold: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        Text { text: "🔉"; font.pixelSize: 13; color: root.cSub }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 8; radius: 4; color: "#2E204A" }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width * root.volume; height: 8; radius: 4
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: root.cAccent }
                                    GradientStop { position: 1.0; color: root.cPurple }
                                }
                            }
                            Rectangle {
                                x: Math.max(0, Math.min(parent.width - width, parent.width * root.volume - width / 2))
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16; height: 16; radius: 8
                                color: "#FFFFFF"
                                border.color: root.cAccent
                                border.width: 2
                            }
                            MouseArea {
                                id: volArea
                                anchors.fill: parent
                                function setFromX(x) { root.volume = Math.max(0, Math.min(1, x / width)) }
                                onPressed: (m) => setFromX(m.x)
                                onPositionChanged: (m) => { if (pressed) setFromX(m.x) }
                                onReleased: root.control("volume " + root.volume.toFixed(2))
                            }
                        }

                        Text {
                            text: Math.round(root.volume * 100) + "%"
                            color: root.cAccent
                            font.pixelSize: 13
                            font.bold: true
                            Layout.preferredWidth: 38
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }

            // Modo de reproducción
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 4
                Layout.fillHeight: true
                radius: 14
                color: root.cCard
                border.color: root.cPurple
                border.width: 1.3
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: root.modesSupported ? "↻" : "⏩"; font.pixelSize: 14; color: root.cPurple }
                        Text {
                            text: root.modesSupported ? "Modo de reproducción" : "Controles rápidos"
                            color: root.cText
                            font.pixelSize: 12
                            font.bold: true
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        Repeater {
                            model: root.modeButtons
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 9
                                color: modelData.active ? "#6A3BFF" : (modeMa.containsMouse ? "#33224F" : "#22163F")
                                border.color: modelData.active ? root.cAccent : root.cEdge
                                border.width: modelData.active ? 1.3 : 1
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    color: root.cText
                                    font.pixelSize: modelData.icon.length > 3 ? 12 : 16
                                    font.bold: true
                                }
                                MouseArea {
                                    id: modeMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.doMode(modelData.act)
                                }
                            }
                        }
                    }
                }
            }

            // En dispositivos
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 5
                Layout.fillHeight: true
                radius: 14
                color: root.cCard
                border.color: root.cAccent
                border.width: 1.3
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "💻"; font.pixelSize: 14; color: root.cAccent }
                        Text { text: "En dispositivos"; color: root.cText; font.pixelSize: 12; font.bold: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text { text: "Spotify"; color: root.cText; font.pixelSize: 14; font.bold: true; elide: Text.ElideRight }
                            Text {
                                text: root.connected ? "Conectado" : "Desconectado"
                                color: root.connected ? root.cGreen : root.cSub
                                font.pixelSize: 11
                            }
                        }

                        Rectangle {
                            width: 96
                            height: 30
                            radius: 9
                            color: appMa.containsMouse ? "#3A2A6A" : "#2E204A"
                            border.color: root.cAccent
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Abrir app ↗"
                                color: root.cText
                                font.pixelSize: 11
                            }

                            MouseArea {
                                id: appMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.openSpotify()
                            }
                        }
                    }
                }
            }
        }
    }
}
