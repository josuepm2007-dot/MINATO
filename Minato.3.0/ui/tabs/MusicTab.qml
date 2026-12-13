import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../theme"
import "../components"

Item {
    id: root

    property string activePlayer: "auto"
    property string detectedPlayer: ""
    property var availablePlayers: ["auto", "spotify", "firefox", "elisa"]
    property string trackTitle: "Sin reproducción"
    property string trackArtist: "MINATO MPRIS"
    property string trackAlbum: ""
    property string coverUrl: ""
    property string localCoverUrl: ""
    property string lastCoverKey: ""
    property string lastFetchedTrackKey: ""
    property bool isPlaying: false
    property real positionSec: 0
    property real durationSec: 180
    property int systemVolume: 68
    property int appVolume: 85
    property string audioSink: "speakers"
    property string eqPreset: "flat"
    property var eqBands: [0, 0, 0, 0, 0]
    property string visualizerMode: "bars"
    property string rightPane: "list"
    property bool lyricsOnCover: false
    property bool lyricsLoading: false
    property var parsedLyrics: [] // [{ timeSec: real, text: string }]
    property var trackHistory: [] // [{ title, artist, album, cover, player }]
    property var likedKeys: []
    property int sleepRemainingSec: 0
    readonly property bool isFavorite: root.isKeyLiked(root.trackArtist + "||" + root.trackTitle)
    property bool shuffleOn: false
    property string loopMode: "None"
    property real animPhase: 0
    property double lastInputMs: 0

    readonly property var eqLabels: ["60Hz", "230Hz", "910Hz", "3.6k", "14k"]

    function isKeyLiked(key) {
        return root.likedKeys.indexOf(key) >= 0
    }

    function toggleLikeKey(key) {
        if (!key || root.trackTitle === "Sin reproducción") return
        var copy = root.likedKeys.slice()
        var idx = copy.indexOf(key)
        if (idx >= 0) copy.splice(idx, 1)
        else copy.push(key)
        root.likedKeys = copy
    }

    function isSpotifyAd(title, artist) {
        var lowT = (title || "").toLowerCase()
        var lowA = (artist || "").toLowerCase()
        return lowT.indexOf("sin anuncios") >= 0 || lowT === "advertisement" || (lowT === "spotify" && (lowA === "spotify" || lowA === ""))
    }

    readonly property int activeLyricIdx: {
        if (!root.parsedLyrics || root.parsedLyrics.length === 0) return -1
        var best = 0
        var hasTimed = false
        for (var i = 0; i < root.parsedLyrics.length; i++) {
            var t = root.parsedLyrics[i].timeSec
            if (t >= 0) {
                hasTimed = true
                if (root.positionSec >= t) best = i
            }
        }
        if (!hasTimed) {
            var frac = root.durationSec > 0 ? Math.min(0.99, root.positionSec / root.durationSec) : 0
            return Math.min(root.parsedLyrics.length - 1, Math.floor(frac * root.parsedLyrics.length))
        }
        return best
    }

    function markInput() {
        root.lastInputMs = Date.now()
    }

    function playerFlag() {
        if (root.activePlayer !== "auto") return "-p " + root.activePlayer
        if (root.detectedPlayer && root.detectedPlayer.length > 0) return "-p " + root.detectedPlayer
        return ""
    }

    function playerDotColor(id) {
        if (id === "spotify") return "#2EE66B"
        if (id === "firefox") return "#FF8A3D"
        if (id === "elisa") return "#00E5FF"
        return "#B84DFF"
    }

    function presetBands(id) {
        if (id === "bass") return [5, 4, 0, -1, 1]
        if (id === "vocal") return [-2, 1, 4, 3, 1]
        if (id === "night") return [2, 1, -1, -2, -3]
        return [0, 0, 0, 0, 0]
    }

    function fetchLyricsForCurrentTrack() {
        if (root.trackTitle === "Sin reproducción" || root.trackTitle.length === 0) {
            root.parsedLyrics = []
            return
        }
        if (lyricsFetcher.running) lyricsFetcher.running = false
        root.lyricsLoading = true
        root.parsedLyrics = []
        lyricsFetcher.command = [
            "python3", "-c",
            "import json, re, sys, unicodedata, urllib.parse, urllib.request\n" +
            "artist, title = sys.argv[1], sys.argv[2]\n" +
            "def strip_accents(s):\n" +
            "    return ''.join(c for c in unicodedata.normalize('NFKD', s) if not unicodedata.combining(c))\n" +
            "clean_t = re.sub(r'\\s*[\\(\\[].*?[\\)\\]]', '', title).strip()\n" +
            "clean_t = re.sub(r'\\s+-\\s+(?:remaster|live|acoustic|version|edit|radio).*$', '', clean_t, flags=re.I).strip()\n" +
            "clean_t = re.sub(r'\\s+(?:ft\\.?|feat\\.?)\\s+.*$', '', clean_t, flags=re.I).strip() or title\n" +
            "clean_a = re.split(r'[,·&/]|\\bfeat\\.?\\b|\\bft\\.?\\b', artist, flags=re.I)[0].strip()\n" +
            "def fetch_json(url):\n" +
            "    req = urllib.request.Request(url, headers={'User-Agent': 'MINATO-Shell/1.0'})\n" +
            "    with urllib.request.urlopen(req, timeout=6) as r:\n" +
            "        return json.loads(r.read().decode('utf-8'))\n" +
            "synced, plain = '', ''\n" +
            "for a_q, t_q in [(clean_a, clean_t), (strip_accents(clean_a), strip_accents(clean_t))]:\n" +
            "    if synced or plain: break\n" +
            "    try:\n" +
            "        d = fetch_json('https://lrclib.net/api/get?' + urllib.parse.urlencode({'artist_name': a_q, 'track_name': t_q}))\n" +
            "        synced = d.get('syncedLyrics') or ''\n" +
            "        plain = d.get('plainLyrics') or ''\n" +
            "    except Exception:\n" +
            "        pass\n" +
            "if not synced:\n" +
            "    for q in [f'{clean_a} {clean_t}', f'{strip_accents(clean_a)} {strip_accents(clean_t)}', clean_t]:\n" +
            "        try:\n" +
            "            res = fetch_json('https://lrclib.net/api/search?' + urllib.parse.urlencode({'q': q}))\n" +
            "            if isinstance(res, list) and res:\n" +
            "                for item in res:\n" +
            "                    if item.get('syncedLyrics'): synced = item['syncedLyrics']; break\n" +
            "                if not synced and not plain:\n" +
            "                    for item in res:\n" +
            "                        if item.get('plainLyrics'): plain = item['plainLyrics']; break\n" +
            "                if synced or plain: break\n" +
            "        except Exception:\n" +
            "            pass\n" +
            "if not synced and not plain:\n" +
            "    try:\n" +
            "        d = fetch_json('https://api.lyrics.ovh/v1/' + urllib.parse.quote(clean_a) + '/' + urllib.parse.quote(clean_t))\n" +
            "        plain = d.get('lyrics') or ''\n" +
            "    except Exception:\n" +
            "        pass\n" +
            "if synced:\n" +
            "    entries = []\n" +
            "    for line in synced.splitlines():\n" +
            "        tags = re.findall(r'\\[(\\d+):(\\d+(?:\\.\\d+)?)\\]', line)\n" +
            "        txt = re.sub(r'(?:\\[\\d+:\\d+(?:\\.\\d+)?\\])+', '', line).strip()\n" +
            "        if tags and txt:\n" +
            "            for m_str, s_str in tags:\n" +
            "                entries.append((int(m_str)*60 + float(s_str), txt))\n" +
            "    entries.sort(key=lambda x: x[0])\n" +
            "    for sec, txt in entries:\n" +
            "        print(f'{sec:.2f}|{txt}')\n" +
            "elif plain:\n" +
            "    for line in plain.splitlines():\n" +
            "        t = line.strip()\n" +
            "        if t: print(f'-1|{t}')\n",
            root.trackArtist,
            root.trackTitle
        ]
        lyricsFetcher.running = true
    }

    function fetchCoverForCurrentTrack(artUrl, artist, title) {
        if (coverFetcher.running) coverFetcher.running = false
        coverFetcher.command = [
            "python3", "-c",
            "import hashlib, json, os, re, shutil, sys, urllib.parse, urllib.request\n" +
            "art, artist, title = sys.argv[1].strip(), sys.argv[2].strip(), sys.argv[3].strip()\n" +
            "os.makedirs('/tmp/minato-covers', exist_ok=True)\n" +
            "key = hashlib.md5(f'{art}|{artist}|{title}'.encode('utf-8')).hexdigest()\n" +
            "dst = f'/tmp/minato-covers/{key}.jpg'\n" +
            "if os.path.exists(dst) and os.path.getsize(dst) > 512:\n" +
            "    print(f'{artist}||{title}||file://{dst}'); sys.exit(0)\n" +
            "if art.startswith('file://'):\n" +
            "    p = urllib.parse.unquote(art[7:])\n" +
            "    if os.path.exists(p) and os.path.getsize(p) > 256:\n" +
            "        shutil.copyfile(p, dst); print(f'{artist}||{title}||file://{dst}'); sys.exit(0)\n" +
            "if art.startswith('http://') or art.startswith('https://'):\n" +
            "    try:\n" +
            "        req = urllib.request.Request(art, headers={'User-Agent': 'Mozilla/5.0'})\n" +
            "        with urllib.request.urlopen(req, timeout=6) as r:\n" +
            "            data = r.read()\n" +
            "            if len(data) > 512:\n" +
            "                open(dst, 'wb').write(data); print(f'{artist}||{title}||file://{dst}'); sys.exit(0)\n" +
            "    except Exception:\n" +
            "        pass\n" +
            "clean_t = re.sub(r'\\s*[\\(\\[].*?[\\)\\]]', '', title).strip()\n" +
            "clean_t = re.sub(r'\\s+(?:ft\\.?|feat\\.?)\\s+.*$', '', clean_t, flags=re.I).strip() or title\n" +
            "clean_a = re.split(r'[,·&/]|\\bfeat\\.?\\b|\\bft\\.?\\b', artist, flags=re.I)[0].strip()\n" +
            "if clean_a == 'MINATO MPRIS': clean_a = ''\n" +
            "for q in [f'{clean_a} {clean_t}'.strip(), clean_t]:\n" +
            "    try:\n" +
            "        req = urllib.request.Request('https://api.deezer.com/search?limit=3&q=' + urllib.parse.quote(q), headers={'User-Agent': 'Mozilla/5.0'})\n" +
            "        with urllib.request.urlopen(req, timeout=6) as r:\n" +
            "            items = json.loads(r.read().decode('utf-8')).get('data') or []\n" +
            "            for it in items:\n" +
            "                img_url = (it.get('album') or {}).get('cover_big') or (it.get('album') or {}).get('cover_medium')\n" +
            "                if img_url:\n" +
            "                    with urllib.request.urlopen(urllib.request.Request(img_url, headers={'User-Agent': 'Mozilla/5.0'}), timeout=6) as ir:\n" +
            "                        data = ir.read()\n" +
            "                        if len(data) > 512:\n" +
            "                            open(dst, 'wb').write(data); print(f'{artist}||{title}||file://{dst}'); sys.exit(0)\n" +
            "    except Exception:\n" +
            "        pass\n",
            artUrl, artist, title
        ]
        coverFetcher.running = true
    }

    Process {
        id: coverFetcher
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var raw = text.trim()
                if (raw.length === 0) return
                var parts = raw.split("||")
                if (parts.length < 3) {
                    root.localCoverUrl = raw
                    return
                }
                var cArtist = parts[0]
                var cTitle = parts[1]
                var cPath = parts.slice(2).join("||")
                if (cArtist === root.trackArtist && cTitle === root.trackTitle) {
                    root.localCoverUrl = cPath
                }
                var hist = root.trackHistory.slice()
                var changed = false
                for (var i = 0; i < hist.length; i++) {
                    if (hist[i].title === cTitle && hist[i].artist === cArtist && hist[i].cover !== cPath) {
                        hist[i] = {
                            title: hist[i].title,
                            artist: hist[i].artist,
                            album: hist[i].album,
                            cover: cPath
                        }
                        changed = true
                    }
                }
                if (changed) root.trackHistory = hist
            }
        }
    }

    Process {
        id: mprisPoller
        command: [
            "sh", "-c",
            "export LC_ALL=C; " +
            "P='" + root.activePlayer + "'; " +
            "ACTIVE_P=\"$P\"; " +
            "if [ \"$P\" = \"auto\" ]; then " +
            "  ACTIVE_P=''; " +
            "  for PL in $(playerctl -l 2>/dev/null); do " +
            "    ST=$(playerctl -p \"$PL\" status 2>/dev/null); " +
            "    if [ \"$ST\" = \"Playing\" ]; then ACTIVE_P=\"$PL\"; break; fi; " +
            "    [ -z \"$ACTIVE_P\" ] && ACTIVE_P=\"$PL\"; " +
            "  done; " +
            "fi; " +
            "PF=''; [ -n \"$ACTIVE_P\" ] && PF=\"-p $ACTIVE_P\"; " +
            "STAT=$(playerctl $PF status 2>/dev/null || echo Stopped); " +
            "TITLE=$(playerctl $PF metadata title 2>/dev/null | tr '|\\n' '  '); " +
            "ART=$(playerctl $PF metadata artist 2>/dev/null | tr '|\\n' '  '); " +
            "ALB=$(playerctl $PF metadata album 2>/dev/null | tr '|\\n' '  '); " +
            "POS=$(playerctl $PF position 2>/dev/null | awk '{printf \"%d\", $1}'); [ -z \"$POS\" ] && POS=0; " +
            "LEN=$(playerctl $PF metadata mpris:length 2>/dev/null | awk '{printf \"%d\", $1/1000000}'); [ -z \"$LEN\" ] || [ \"$LEN\" -le 0 ] && LEN=180; " +
            "VOL=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{printf \"%d\", $2*100}'); [ -z \"$VOL\" ] && VOL=68; " +
            "PVOL=$(playerctl $PF volume 2>/dev/null | awk '{printf \"%d\", $1*100}'); [ -z \"$PVOL\" ] && PVOL=85; " +
            "COVER=$(playerctl $PF metadata mpris:artUrl 2>/dev/null | tr '|\\n' '  '); " +
            "SHUF=$(playerctl $PF shuffle 2>/dev/null || echo Off); " +
            "LOOP=$(playerctl $PF loop 2>/dev/null || echo None); " +
            "echo \"$STAT|$TITLE|$ART|$ALB|$POS|$LEN|$VOL|$PVOL|$COVER|$SHUF|$LOOP|$ACTIVE_P\""
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.trim().split("|")
                if (parts.length < 8) return
                var fresh = (Date.now() - root.lastInputMs) > 1600
                if (fresh) {
                    root.isPlaying = (parts[0] === "Playing")
                    root.positionSec = parseInt(parts[4]) || 0
                    root.systemVolume = Math.max(0, Math.min(100, parseInt(parts[6]) || 68))
                    root.appVolume = Math.max(0, Math.min(100, parseInt(parts[7]) || 85))
                    if (parts.length >= 10) root.shuffleOn = (parts[9] === "On")
                    if (parts.length >= 11 && parts[10]) root.loopMode = parts[10]
                }
                var newTitle = (parts[1] && parts[1].trim().length > 0) ? parts[1].trim() : "Sin reproducción"
                var newArtist = (parts[2] && parts[2].trim().length > 0) ? parts[2].trim() : "MINATO MPRIS"
                root.trackTitle = newTitle
                root.trackArtist = newArtist
                root.trackAlbum = (parts[3] || "").trim()
                root.durationSec = Math.max(1, parseInt(parts[5]) || 180)
                if (parts.length >= 9) root.coverUrl = (parts[8] || "").trim()
                if (parts.length >= 12) root.detectedPlayer = (parts[11] || "").trim()

                var coverKey = newArtist + "||" + newTitle + "||" + root.coverUrl
                var isSameTrack = (root.lastFetchedTrackKey === (newArtist + "||" + newTitle))
                if (newTitle === "Sin reproducción" || root.isSpotifyAd(newTitle, newArtist)) {
                    if (newTitle === "Sin reproducción") {
                        root.localCoverUrl = ""
                        root.lastCoverKey = ""
                    }
                } else {
                    if (!isSameTrack) root.localCoverUrl = ""
                    if (coverKey !== root.lastCoverKey) {
                        root.lastCoverKey = coverKey
                        root.fetchCoverForCurrentTrack(root.coverUrl, newArtist, newTitle)
                    }
                }

                var key = newArtist + "||" + newTitle
                if (newTitle !== "Sin reproducción" && !root.isSpotifyAd(newTitle, newArtist) && key !== root.lastFetchedTrackKey) {
                    root.lastFetchedTrackKey = key
                    var hist = root.trackHistory.slice()
                    var exists = false
                    for (var h = 0; h < hist.length; h++) {
                        if (hist[h].title === newTitle && hist[h].artist === newArtist) { exists = true; break }
                    }
                    if (!exists) {
                        hist.unshift({ title: newTitle, artist: newArtist, album: root.trackAlbum, cover: root.coverUrl || "" })
                        if (hist.length > 8) hist.pop()
                        root.trackHistory = hist
                    }
                    root.fetchLyricsForCurrentTrack()
                }
            }
        }
    }

    Process {
        id: lyricsFetcher
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                root.lyricsLoading = false
                var raw = text.trim()
                if (!raw) {
                    root.parsedLyrics = []
                    return
                }
                var out = []
                var lines = raw.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var idx = lines[i].indexOf("|")
                    if (idx < 0) continue
                    var t = parseFloat(lines[i].slice(0, idx))
                    var txt = lines[i].slice(idx + 1).trim()
                    if (txt.length > 0) out.push({ timeSec: isNaN(t) ? -1 : t, text: txt })
                }
                root.parsedLyrics = out
            }
        }
        onExited: root.lyricsLoading = false
    }

    Timer {
        interval: 1200
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!mprisPoller.running) mprisPoller.running = true
        }
    }

    Timer {
        interval: 75
        running: root.visible && root.isPlaying
        repeat: true
        onTriggered: {
            root.animPhase = (root.animPhase + 0.24) % 62.8
            vizCanvas.requestPaint()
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
                Quickshell.execDetached(["notify-send", "MINATO Música", "Temporizador finalizado: reproducción pausada."])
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
        root.markInput()
        if (action === "play-pause") root.isPlaying = !root.isPlaying
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; playerctl " + root.playerFlag() + " " + action + " 2>/dev/null || true"])
    }

    function toggleShuffle() {
        root.markInput()
        root.shuffleOn = !root.shuffleOn
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; playerctl " + root.playerFlag() + " shuffle " + (root.shuffleOn ? "On" : "Off") + " 2>/dev/null || true"])
    }

    function setLoop(mode) {
        root.markInput()
        root.loopMode = (root.loopMode === mode) ? "None" : mode
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; playerctl " + root.playerFlag() + " loop " + root.loopMode + " 2>/dev/null || true"])
    }

    function cycleLoop() {
        var next = root.loopMode === "None" ? "Playlist" : (root.loopMode === "Playlist" ? "Track" : "None")
        root.markInput()
        root.loopMode = next
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; playerctl " + root.playerFlag() + " loop " + next + " 2>/dev/null || true"])
    }

    function seekTo(sec) {
        root.markInput()
        var s = Math.max(0, Math.min(root.durationSec, Math.floor(sec)))
        root.positionSec = s
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; playerctl " + root.playerFlag() + " position " + s + " 2>/dev/null || true"])
    }

    function setSystemVol(pct) {
        root.markInput()
        root.systemVolume = Math.max(0, Math.min(100, Math.round(pct)))
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (root.systemVolume / 100).toFixed(2)])
    }

    function setPlayerVol(pct) {
        root.markInput()
        root.appVolume = Math.max(0, Math.min(100, Math.round(pct)))
        Quickshell.execDetached(["sh", "-c", "export LC_ALL=C; playerctl " + root.playerFlag() + " volume " + (root.appVolume / 100).toFixed(2) + " 2>/dev/null || true"])
    }

    function switchSink(target) {
        root.audioSink = target
        var pattern = target === "bluetooth" ? "bluez" : (target === "hdmi" ? "hdmi" : "analog")
        Quickshell.execDetached([
            "sh", "-c",
            "export LC_ALL=C; SINK=$(pactl list short sinks 2>/dev/null | grep -i '" + pattern + "' | head -n1 | awk '{print $2}'); " +
            "if [ -n \"$SINK\" ]; then pactl set-default-sink \"$SINK\"; fi"
        ])
    }

    function openActiveApp() {
        var cmd = ""
        if (root.activePlayer === "spotify" || root.activePlayer === "auto") {
            cmd = "if command -v spotify >/dev/null 2>&1; then nohup spotify >/dev/null 2>&1 & " +
                  "elif command -v flatpak >/dev/null 2>&1 && flatpak info com.spotify.Client >/dev/null 2>&1; then nohup flatpak run com.spotify.Client >/dev/null 2>&1 & " +
                  "else xdg-open https://open.spotify.com >/dev/null 2>&1 & fi"
        } else if (root.activePlayer === "firefox") {
            cmd = "nohup firefox >/dev/null 2>&1 &"
        } else {
            cmd = "nohup elisa >/dev/null 2>&1 &"
        }
        Quickshell.execDetached(["sh", "-c", cmd])
    }

    function applyEqPreset(presetName) {
        root.eqPreset = presetName
        root.eqBands = root.presetBands(presetName)
        Quickshell.execDetached([
            "sh", "-c",
            "if command -v easyeffects >/dev/null 2>&1; then easyeffects -l 'minato-" + presetName + "' >/dev/null 2>&1 || true; fi"
        ])
    }

    function setEqBand(idx, gain) {
        var copy = root.eqBands.slice()
        copy[idx] = Math.max(-6, Math.min(6, Math.round(gain)))
        root.eqPreset = "custom"
        root.eqBands = copy
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0820"
        border.width: 1.5
        border.color: Qt.rgba(0.0, 0.90, 1.0, 0.85)

        // Vivid Neon City Backdrop matching Web Preview
        Image {
            anchors.fill: parent
            source: "../../assets/backgrounds/musica.png"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.76
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0.0, 0.42, 0.56, 0.28) }
                GradientStop { position: 0.5; color: Qt.rgba(0.06, 0.02, 0.15, 0.50) }
                GradientStop { position: 1.0; color: Qt.rgba(0.32, 0.10, 0.48, 0.50) }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 9

            // 1. Compact Top Control Strip (fixed 36px)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.minimumHeight: 36
                Layout.preferredHeight: 36
                Layout.maximumHeight: 36
                radius: 12
                color: Qt.rgba(0.07, 0.04, 0.16, 0.90)
                border.width: 1.5
                border.color: Qt.rgba(0.0, 0.90, 1.0, 0.65)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 5

                    Text {
                        text: "FUENTE"
                        color: "#A79DD1"
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1
                    }

                    Repeater {
                        model: root.availablePlayers
                        delegate: Rectangle {
                            required property string modelData
                            Layout.preferredWidth: 70
                            Layout.preferredHeight: 24
                            implicitWidth: 70
                            implicitHeight: 24
                            radius: 7
                            color: root.activePlayer === modelData ? "#2A1B52" : Qt.rgba(0.07, 0.04, 0.15, 0.65)
                            border.width: 1
                            border.color: root.activePlayer === modelData ? Theme.cyan : "transparent"

                            Row {
                                anchors.centerIn: parent
                                spacing: 5
                                Rectangle {
                                    width: 7; height: 7; radius: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: root.playerDotColor(modelData)
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData === "auto" ? "Auto" : (modelData.charAt(0).toUpperCase() + modelData.slice(1))
                                    color: root.activePlayer === modelData ? "#FFFFFF" : "#A79DD1"
                                    font.pixelSize: 11
                                    font.bold: root.activePlayer === modelData
                                }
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

                    // Visualizer Switcher
                    Rectangle {
                        Layout.preferredWidth: 114
                        Layout.preferredHeight: 24
                        implicitWidth: 114
                        implicitHeight: 24
                        radius: 7
                        color: Qt.rgba(0.05, 0.02, 0.11, 0.85)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.10)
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
                                    radius: 5
                                    color: root.visualizerMode === modelData.id ? "#2A1B52" : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: root.visualizerMode === modelData.id ? Theme.cyan : "#A79DD1"
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.visualizerMode = modelData.id
                                            vizCanvas.requestPaint()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle { width: 1; height: 16; color: Qt.rgba(1, 1, 1, 0.16) }

                    // Sleep Timer
                    Row {
                        spacing: 3
                        Repeater {
                            model: root.sleepRemainingSec > 0 ? [0] : [15, 30, 60]
                            delegate: Rectangle {
                                required property int modelData
                                width: root.sleepRemainingSec > 0 ? 60 : 34
                                height: 24
                                radius: 7
                                color: root.sleepRemainingSec > 0 ? Qt.rgba(0, 0.9, 1, 0.18) : Qt.rgba(1, 1, 1, 0.06)
                                border.width: 1
                                border.color: root.sleepRemainingSec > 0 ? Theme.cyan : Qt.rgba(1, 1, 1, 0.12)
                                Text {
                                    anchors.centerIn: parent
                                    text: root.sleepRemainingSec > 0 ? root.fmtTime(root.sleepRemainingSec) + " ×" : modelData + "m"
                                    color: root.sleepRemainingSec > 0 ? Theme.cyan : "#C4BAEB"
                                    font.pixelSize: 10
                                    font.bold: root.sleepRemainingSec > 0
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

            // 2. Main Middle Area (3-column layout compacted cleanly, no vertical holes!)
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 220
                Layout.preferredHeight: 266
                spacing: 12

                // Column A (Left): Full-bleed Gradient / Cover Art Card with Live Karaoke
                Rectangle {
                    Layout.preferredWidth: 186
                    Layout.minimumWidth: 186
                    Layout.maximumWidth: 186
                    Layout.fillHeight: true
                    radius: 20
                    border.width: 1
                    border.color: Theme.cyan
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#00B4D8" }
                        GradientStop { position: 0.5; color: "#5E35B1" }
                        GradientStop { position: 1.0; color: "#B84DFF" }
                    }

                    // Rounded inner cover art (cache=false + local file fallback for 100% reliability)
                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 19
                        color: "transparent"
                        visible: coverArtImg.status === Image.Ready && !root.lyricsOnCover
                        Image {
                            id: coverArtImg
                            anchors.fill: parent
                            source: root.localCoverUrl.length > 0 ? root.localCoverUrl : root.coverUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                        }
                    }

                    // Soft dark vignette for floating buttons legibility
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 19
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(0.03, 0.01, 0.08, 0.40) }
                            GradientStop { position: 0.5; color: Qt.rgba(0.03, 0.01, 0.08, 0.14) }
                            GradientStop { position: 1.0; color: Qt.rgba(0.03, 0.01, 0.08, 0.58) }
                        }
                    }

                    // Disc emblem when cover is missing or still loading
                    Column {
                        anchors.centerIn: parent
                        visible: coverArtImg.status !== Image.Ready && !root.lyricsOnCover
                        spacing: 8
                        Canvas {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 54; height: 54
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                ctx.strokeStyle = "#FFFFFF"
                                ctx.lineWidth = 3
                                ctx.beginPath(); ctx.arc(27, 27, 21, 0, Math.PI * 2); ctx.stroke()
                                ctx.lineWidth = 2
                                ctx.beginPath(); ctx.arc(27, 27, 11, -Math.PI * 0.8, -Math.PI * 0.2); ctx.stroke()
                                ctx.beginPath(); ctx.arc(27, 27, 11, Math.PI * 0.2, Math.PI * 0.8); ctx.stroke()
                                ctx.fillStyle = "#FFFFFF"
                                ctx.beginPath(); ctx.arc(27, 27, 5, 0, Math.PI * 2); ctx.fill()
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 162
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            text: (root.trackAlbum.length > 0 ? root.trackAlbum : "MPRIS AUDIO").toUpperCase()
                            color: "#FFFFFF"
                            font.pixelSize: 10
                            font.letterSpacing: 1
                            font.bold: true
                        }
                    }

                    // Synced 3-Line Karaoke Overlay (Prev · Active Glow · Next)
                    Rectangle {
                        anchors.fill: parent
                        visible: root.lyricsOnCover
                        color: Qt.rgba(0.04, 0.02, 0.10, 0.84)
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 12
                        visible: root.lyricsOnCover
                        spacing: 8

                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            visible: root.parsedLyrics.length > 0 && root.activeLyricIdx > 0
                            text: (root.parsedLyrics.length > 0 && root.activeLyricIdx > 0) ? root.parsedLyrics[root.activeLyricIdx - 1].text : ""
                            color: Qt.rgba(1, 1, 1, 0.48)
                            font.pixelSize: 10
                        }

                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            text: root.lyricsLoading
                                ? "Buscando letra…"
                                : (root.parsedLyrics.length > 0 && root.activeLyricIdx >= 0
                                    ? root.parsedLyrics[root.activeLyricIdx].text
                                    : "Letra no disponible para esta pista")
                            color: "#FFFFFF"
                            font.pixelSize: 13
                            font.bold: true
                        }

                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            visible: root.parsedLyrics.length > 0 && root.activeLyricIdx >= 0 && root.activeLyricIdx + 1 < root.parsedLyrics.length
                            text: (root.parsedLyrics.length > 0 && root.activeLyricIdx + 1 < root.parsedLyrics.length) ? root.parsedLyrics[root.activeLyricIdx + 1].text : ""
                            color: Qt.rgba(0, 0.90, 1.0, 0.78)
                            font.pixelSize: 10
                        }
                    }

                    // Floating top-left Karaoke + top-right Heart pills inside cover
                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 9
                        width: 68; height: 24; radius: 7
                        color: root.lyricsOnCover ? Qt.rgba(0, 0.9, 1, 0.28) : Qt.rgba(0, 0, 0, 0.45)
                        border.width: 1
                        border.color: root.lyricsOnCover ? Theme.cyan : Qt.rgba(1, 1, 1, 0.25)
                        Text { anchors.centerIn: parent; text: "Karaoke"; color: "#FFFFFF"; font.pixelSize: 10; font.bold: true }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.lyricsOnCover = !root.lyricsOnCover
                                if (root.lyricsOnCover && root.parsedLyrics.length === 0 && !root.lyricsLoading) {
                                    root.fetchLyricsForCurrentTrack()
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 9
                        width: 26; height: 24; radius: 7
                        color: root.isFavorite ? Qt.rgba(1, 0.30, 0.55, 0.30) : Qt.rgba(0, 0, 0, 0.45)
                        border.width: 1
                        border.color: root.isFavorite ? "#FF6DA6" : Qt.rgba(1, 1, 1, 0.25)
                        Text { anchors.centerIn: parent; text: root.isFavorite ? "♥" : "♡"; color: root.isFavorite ? "#FF6DA6" : "#FFFFFF"; font.pixelSize: 12 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleLikeKey(root.trackArtist + "||" + root.trackTitle) }
                    }
                }

                // Column B (Center): Balanced Open Track Info + Visualizer + Scrubber + Transport
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    Item { Layout.fillHeight: true; Layout.maximumHeight: 8 }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Rectangle {
                                width: 14; height: 14; radius: 7
                                color: root.playerDotColor(root.detectedPlayer.indexOf("spotify") >= 0 ? "spotify" : (root.detectedPlayer.indexOf("firefox") >= 0 ? "firefox" : (root.detectedPlayer.indexOf("elisa") >= 0 ? "elisa" : root.activePlayer)))
                                Text { anchors.centerIn: parent; text: "♪"; color: "#090612"; font.pixelSize: 9; font.bold: true }
                            }
                            Text {
                                text: {
                                    var src = root.activePlayer === "auto"
                                        ? (root.detectedPlayer.length > 0 ? root.detectedPlayer.split(".")[0] : "Auto")
                                        : root.activePlayer
                                    return (src.charAt(0).toUpperCase() + src.slice(1)) + " · " + (root.isPlaying ? "Reproduciendo" : "En pausa")
                                }
                                color: Theme.cyan
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                visible: root.eqPreset !== "flat"
                                width: 72; height: 18; radius: 5
                                color: Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.25)
                                border.width: 1; border.color: Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.55)
                                Text { anchors.centerIn: parent; text: "EQ " + root.eqPreset; color: "#E8C8FF"; font.pixelSize: 9; font.bold: true }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: root.trackTitle
                            color: "#FFFFFF"
                            font.pixelSize: 20
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: (root.trackAlbum && root.trackAlbum !== root.trackTitle) ? (root.trackArtist + " · " + root.trackAlbum) : root.trackArtist
                            color: "#C4BAEB"
                            font.pixelSize: 12
                        }
                    }

                    // Sleek 36-Bar Neon Visualizer Canvas (matching Web Preview)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 56
                        implicitHeight: 56
                        radius: 12
                        color: Qt.rgba(0.06, 0.03, 0.14, 0.85)
                        border.width: 1.5
                        border.color: Qt.rgba(0, 0.9, 1, 0.55)

                        Canvas {
                            id: vizCanvas
                            anchors.fill: parent
                            anchors.margins: 7
                            Component.onCompleted: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                if (root.visualizerMode === "bars") {
                                    var bars = 36
                                    var gap = 3
                                    var bw = Math.max(2, (width - gap * (bars - 1)) / bars)
                                    for (var i = 0; i < bars; i++) {
                                        var amp = root.isPlaying
                                            ? (0.18 + 0.74 * Math.abs(Math.sin(root.animPhase + i * 0.42) * Math.cos(root.animPhase * 0.65 + i * 0.21)))
                                            : 0.08
                                        var bh = Math.max(3, amp * (height - 5))
                                        var gx = i * (bw + gap)
                                        var gy = height - bh
                                        var grad = ctx.createLinearGradient(0, height, 0, 0)
                                        grad.addColorStop(0, "#5B2BD9")
                                        grad.addColorStop(0.55, "#B84DFF")
                                        grad.addColorStop(1, "#00E5FF")
                                         ctx.fillStyle = grad
                                         var r = Math.min(2, bw / 2, bh / 2)
                                         ctx.beginPath()
                                         ctx.moveTo(gx, gy + bh)
                                         ctx.lineTo(gx, gy + r)
                                         ctx.quadraticCurveTo(gx, gy, gx + r, gy)
                                         ctx.lineTo(gx + bw - r, gy)
                                         ctx.quadraticCurveTo(gx + bw, gy, gx + bw, gy + r)
                                         ctx.lineTo(gx + bw, gy + bh)
                                         ctx.closePath()
                                         ctx.fill()
                                         ctx.fillStyle = root.isPlaying ? "#9CF6FF" : "rgba(156,246,255,0.35)"
                                         ctx.fillRect(gx, Math.max(0, gy - 3), bw, 2)
                                     }
                                 } else {
                                    var midY = height / 2
                                    ctx.strokeStyle = "rgba(255,255,255,0.12)"
                                    ctx.lineWidth = 1
                                    ctx.beginPath()
                                    ctx.moveTo(0, midY); ctx.lineTo(width, midY)
                                    ctx.stroke()

                                    ctx.beginPath()
                                    var steps = 38
                                    for (var j = 0; j <= steps; j++) {
                                        var px = (j / steps) * width
                                        var py = midY - (root.isPlaying ? Math.sin(root.animPhase + j * 0.35) * (height * 0.30) : Math.sin(j * 0.35) * 3)
                                        if (j === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py)
                                    }
                                    ctx.strokeStyle = "rgba(184,77,255,0.55)"
                                    ctx.lineWidth = 2
                                    ctx.stroke()

                                    ctx.beginPath()
                                    for (var k = 0; k <= steps; k++) {
                                        var kx = (k / steps) * width
                                        var ky = midY + (root.isPlaying ? Math.sin(root.animPhase + k * 0.38) * (height * 0.40) : Math.sin(k * 0.38) * 4)
                                        if (k === 0) ctx.moveTo(kx, ky); else ctx.lineTo(kx, ky)
                                    }
                                    ctx.strokeStyle = "#00E5FF"
                                    ctx.lineWidth = 2.4
                                    ctx.stroke()
                                }
                            }
                        }
                    }

                    // Seek Bar
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 16
                            implicitHeight: 16
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width; height: 5; radius: 3
                                color: "#2E204A"
                                Rectangle {
                                    width: Math.max(5, parent.width * Math.min(1, root.positionSec / Math.max(1, root.durationSec)))
                                    height: parent.height; radius: 3
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: "#00E5FF" }
                                        GradientStop { position: 1.0; color: "#B84DFF" }
                                    }
                                }
                            }
                            Rectangle {
                                width: 12; height: 12; radius: 6
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - 12, parent.width * Math.min(1, root.positionSec / Math.max(1, root.durationSec)) - 6))
                                color: "#FFFFFF"
                                border.width: 2; border.color: "#00E5FF"
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: (m) => root.seekTo((m.x / width) * root.durationSec)
                                onPositionChanged: (m) => { if (pressed) root.seekTo((m.x / width) * root.durationSec) }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: root.fmtTime(root.positionSec); color: "#C4BAEB"; font.pixelSize: 10 }
                            Item { Layout.fillWidth: true }
                            Text { text: root.fmtTime(root.durationSec); color: "#C4BAEB"; font.pixelSize: 10 }
                        }
                    }

                    Item { Layout.fillHeight: true; Layout.maximumHeight: 12 }

                    // 5 Vector Transport Controls
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 14

                        Rectangle {
                            width: 30; height: 30; radius: 15
                            color: "transparent"
                            Canvas {
                                anchors.centerIn: parent
                                width: 15; height: 15
                                property bool active: root.shuffleOn
                                onActiveChanged: requestPaint()
                                Component.onCompleted: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.strokeStyle = active ? "#00E5FF" : "#C4BAEB"
                                    ctx.lineWidth = 1.6
                                    ctx.lineCap = "round"
                                    ctx.lineJoin = "round"
                                    ctx.beginPath()
                                    ctx.moveTo(1.5, 4); ctx.lineTo(5.5, 4); ctx.lineTo(9.5, 11); ctx.lineTo(13.5, 11)
                                    ctx.moveTo(1.5, 11); ctx.lineTo(5.5, 11); ctx.lineTo(9.5, 4); ctx.lineTo(13.5, 4)
                                    ctx.moveTo(11.5, 2); ctx.lineTo(13.5, 4); ctx.lineTo(11.5, 6)
                                    ctx.moveTo(11.5, 9); ctx.lineTo(13.5, 11); ctx.lineTo(11.5, 13)
                                    ctx.stroke()
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleShuffle() }
                        }

                        Rectangle {
                            width: 36; height: 36; radius: 18
                            color: "#1A1130"
                            border.width: 1; border.color: Theme.cyan
                            Canvas {
                                anchors.centerIn: parent
                                width: 14; height: 14
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.fillStyle = "#FFFFFF"
                                    ctx.fillRect(1, 2, 2.5, 10)
                                    ctx.beginPath()
                                    ctx.moveTo(13, 2); ctx.lineTo(5, 7); ctx.lineTo(13, 12); ctx.closePath()
                                    ctx.fill()
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runMpris("previous") }
                        }

                        Rectangle {
                            width: 48; height: 48; radius: 24
                            color: "#1D1240"
                            border.width: 2; border.color: Theme.violet
                            Canvas {
                                id: playPauseCanvas
                                anchors.centerIn: parent
                                width: 18; height: 18
                                property bool playing: root.isPlaying
                                onPlayingChanged: requestPaint()
                                Component.onCompleted: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.fillStyle = "#FFFFFF"
                                    if (playing) {
                                        ctx.fillRect(3, 2, 4, 14)
                                        ctx.fillRect(11, 2, 4, 14)
                                    } else {
                                        ctx.beginPath()
                                        ctx.moveTo(4, 2); ctx.lineTo(16, 9); ctx.lineTo(4, 16); ctx.closePath()
                                        ctx.fill()
                                    }
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runMpris("play-pause") }
                        }

                        Rectangle {
                            width: 36; height: 36; radius: 18
                            color: "#1A1130"
                            border.width: 1; border.color: Theme.cyan
                            Canvas {
                                anchors.centerIn: parent
                                width: 14; height: 14
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.fillStyle = "#FFFFFF"
                                    ctx.beginPath()
                                    ctx.moveTo(1, 2); ctx.lineTo(9, 7); ctx.lineTo(1, 12); ctx.closePath()
                                    ctx.fill()
                                    ctx.fillRect(10.5, 2, 2.5, 10)
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.runMpris("next") }
                        }

                        Rectangle {
                            width: 30; height: 30; radius: 15
                            color: "transparent"
                            Canvas {
                                anchors.centerIn: parent
                                width: 15; height: 15
                                property string mode: root.loopMode
                                onModeChanged: requestPaint()
                                Component.onCompleted: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.strokeStyle = mode !== "None" ? "#00E5FF" : "#C4BAEB"
                                    ctx.lineWidth = 1.6
                                    ctx.lineCap = "round"
                                    ctx.lineJoin = "round"
                                    ctx.beginPath()
                                    ctx.moveTo(11, 2); ctx.lineTo(13, 4); ctx.lineTo(11, 6)
                                    ctx.moveTo(2, 6); ctx.lineTo(2, 4); ctx.lineTo(13, 4)
                                    ctx.moveTo(4, 13); ctx.lineTo(2, 11); ctx.lineTo(4, 9)
                                    ctx.moveTo(13, 9); ctx.lineTo(13, 11); ctx.lineTo(2, 11)
                                    ctx.stroke()
                                }
                            }
                            Text {
                                visible: root.loopMode === "Track"
                                anchors.centerIn: parent
                                text: "1"
                                color: "#00E5FF"
                                font.pixelSize: 8
                                font.bold: true
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleLoop() }
                        }
                    }
                }

                // Column C (Right): 3-Tab Lista | Letras | EQ Panel matching Web Preview
                GlassPanel {
                    Layout.preferredWidth: 254
                    Layout.minimumWidth: 254
                    Layout.maximumWidth: 254
                    Layout.fillHeight: true
                    cornerRadius: 16
                    surfaceOpacity: 0.88
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        // 3-Tab Switcher: Lista | Letras | EQ
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            implicitHeight: 28
                            radius: 8
                            color: Qt.rgba(0.05, 0.02, 0.11, 0.85)
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 2
                                spacing: 2
                                Repeater {
                                    model: [
                                        { id: "list", label: "Lista" },
                                        { id: "lyrics", label: "Letras" },
                                        { id: "eq", label: "EQ" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: 6
                                        color: root.rightPane === modelData.id ? "#2A1B52" : "transparent"
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            color: root.rightPane === modelData.id ? Theme.cyan : "#A79DD1"
                                            font.pixelSize: 10
                                            font.bold: true
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.rightPane = modelData.id
                                        }
                                    }
                                }
                            }
                        }

                        // Lista (Recent MPRIS session tracks with clickable Heart ♥)
                        ListView {
                            visible: root.rightPane === "list"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 5
                            model: root.trackHistory.length > 0 ? root.trackHistory : [{ title: root.trackTitle, artist: root.trackArtist, album: "", cover: root.localCoverUrl.length > 0 ? root.localCoverUrl : root.coverUrl }]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property string itemKey: modelData.artist + "||" + modelData.title
                                readonly property bool isCur: modelData.title === root.trackTitle && modelData.artist === root.trackArtist
                                readonly property string thumbSource: (isCur && root.localCoverUrl.length > 0) ? root.localCoverUrl : (modelData.cover ? modelData.cover : (isCur ? root.coverUrl : ""))
                                readonly property bool liked: root.likedKeys.indexOf(itemKey) >= 0
                                width: ListView.view.width
                                height: 42
                                radius: 9
                                color: isCur ? Qt.rgba(0.16, 0.11, 0.32, 0.85) : "transparent"
                                border.width: isCur ? 1 : 0
                                border.color: Theme.cyan
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 7
                                    anchors.rightMargin: 7
                                    spacing: 8
                                    Rectangle {
                                        width: 28; height: 28; radius: 14
                                        border.width: 1; border.color: isCur ? Theme.cyan : "#6A48B8"
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "#7C3AED" }
                                            GradientStop { position: 1.0; color: "#00E5FF" }
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            visible: rowThumbImg.status !== Image.Ready
                                            text: "♪"
                                            color: "#FFFFFF"
                                            font.pixelSize: 12
                                            font.bold: true
                                        }
                                        ClippingRectangle {
                                            anchors.fill: parent
                                            anchors.margins: 1
                                            radius: 13
                                            color: "transparent"
                                            visible: rowThumbImg.status === Image.Ready
                                            Image {
                                                id: rowThumbImg
                                                anchors.fill: parent
                                                source: thumbSource
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: false
                                            }
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.title; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.artist; color: "#C4BAEB"; font.pixelSize: 10 }
                                    }
                                    Rectangle {
                                        width: 24; height: 24; radius: 12
                                        color: "transparent"
                                        Text {
                                            anchors.centerIn: parent
                                            text: liked ? "♥" : "♡"
                                            color: liked ? "#FF6DA6" : "#8F85B8"
                                            font.pixelSize: 13
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.toggleLikeKey(itemKey)
                                        }
                                    }
                                }
                            }
                        }

                        // Letras (Real synced LRCLIB lyrics with click-to-seek!)
                        ListView {
                            id: lyricsListView
                            visible: root.rightPane === "lyrics"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 4
                            currentIndex: root.activeLyricIdx
                            highlightFollowsCurrentItem: true
                            model: root.lyricsLoading
                                ? [{ timeSec: -1, text: "Buscando letra sincronizada…" }]
                                : (root.parsedLyrics.length > 0
                                    ? root.parsedLyrics
                                    : [{ timeSec: -1, text: "Sin letra encontrada para esta pista" }])
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool isCur: root.parsedLyrics.length > 0 && index === root.activeLyricIdx
                                width: ListView.view.width
                                height: lyricTxt.implicitHeight + 10
                                radius: 7
                                color: isCur ? Qt.rgba(0, 0.90, 1.0, 0.16) : "transparent"
                                border.width: isCur ? 1 : 0
                                border.color: Qt.rgba(0, 0.90, 1.0, 0.50)

                                Text {
                                    id: lyricTxt
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 7
                                    anchors.rightMargin: 7
                                    wrapMode: Text.WordWrap
                                    text: (modelData.timeSec >= 0 ? (root.fmtTime(modelData.timeSec) + "  ") : "") + modelData.text
                                    color: isCur ? "#FFFFFF" : "#A79DD1"
                                    font.pixelSize: 11
                                    font.bold: isCur
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: modelData.timeSec >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        if (modelData.timeSec >= 0) root.seekTo(modelData.timeSec)
                                    }
                                }
                            }
                        }

                        // EQ View
                        ColumnLayout {
                            visible: root.rightPane === "eq"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Repeater {
                                    model: [
                                        { id: "flat", label: "Plano" },
                                        { id: "bass", label: "Graves+" },
                                        { id: "vocal", label: "Vocal" },
                                        { id: "night", label: "Noche" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 24
                                        implicitHeight: 24
                                        radius: 6
                                        color: root.eqPreset === modelData.id ? "#6A3BFF" : Qt.rgba(0.13, 0.09, 0.25, 0.85)
                                        border.width: 1
                                        border.color: root.eqPreset === modelData.id ? Theme.cyan : Qt.rgba(0.42, 0.28, 0.72, 0.55)
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            color: root.eqPreset === modelData.id ? "#FFFFFF" : "#C4BAEB"
                                            font.pixelSize: 9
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

                            // 5 Vertical Gradient EQ Bands (Full-width equal columns centered symmetrically)
                            Row {
                                id: eqBandRow
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 4
                                Repeater {
                                    model: 5
                                    delegate: Item {
                                        required property int index
                                        readonly property int gainVal: root.eqBands[index] || 0
                                        readonly property real fillFrac: (gainVal + 6) / 12.0
                                        width: Math.max(24, Math.floor((eqBandRow.width - eqBandRow.spacing * 4) / 5))
                                        height: eqBandRow.height

                                        ColumnLayout {
                                            anchors.fill: parent
                                            spacing: 4

                                            Text {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: (gainVal > 0 ? "+" : "") + gainVal
                                                color: Theme.cyan
                                                font.pixelSize: 9
                                                font.bold: true
                                            }

                                            Item {
                                                Layout.fillWidth: true
                                                Layout.fillHeight: true

                                                Rectangle {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    width: 7
                                                    height: parent.height
                                                    radius: 4
                                                    color: "#2E204A"

                                                    Rectangle {
                                                        anchors.bottom: parent.bottom
                                                        width: parent.width
                                                        height: Math.max(6, parent.height * fillFrac)
                                                        radius: 4
                                                        gradient: Gradient {
                                                            GradientStop { position: 0.0; color: "#00E5FF" }
                                                            GradientStop { position: 1.0; color: "#B84DFF" }
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onPressed: (m) => root.setEqBand(index, 6 - (m.y / height) * 12)
                                                    onPositionChanged: (m) => { if (pressed) root.setEqBand(index, 6 - (m.y / height) * 12) }
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: root.eqLabels[index]
                                                color: "#A79DD1"
                                                font.pixelSize: 9
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 3. Bottom Row: 3 Balanced Compact Cards (fixed 76px height matching Web Preview!)
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.minimumHeight: 76
                Layout.preferredHeight: 76
                Layout.maximumHeight: 76
                spacing: 10

                // Card 1: Dual Mixer
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 14
                    surfaceOpacity: 0.88
                    borderAccent: Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("audio-volume-high"); implicitSize: 13 }
                            Text { text: "Mezclador"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: "Sys " + root.systemVolume + "% · App " + root.appVolume + "%"; color: "#A79DD1"; font.pixelSize: 10 }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { Layout.preferredWidth: 50; text: "Sistema"; color: "#C4BAEB"; font.pixelSize: 10 }
                            Item {
                                Layout.fillWidth: true; Layout.preferredHeight: 14; implicitHeight: 14
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 5; radius: 3; color: "#2E204A"
                                    Rectangle {
                                        width: Math.max(5, parent.width * (root.systemVolume / 100))
                                        height: parent.height; radius: 3
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#00E5FF" }
                                            GradientStop { position: 1.0; color: "#B84DFF" }
                                        }
                                    }
                                }
                                Rectangle {
                                    width: 11; height: 11; radius: 6; anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - 11, parent.width * (root.systemVolume / 100) - 5))
                                    color: "#FFFFFF"; border.width: 2; border.color: "#00E5FF"
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => root.setSystemVol((m.x / width) * 100)
                                    onPositionChanged: (m) => { if (pressed) root.setSystemVol((m.x / width) * 100) }
                                }
                            }
                            Text { Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight; text: root.systemVolume + "%"; color: Theme.cyan; font.pixelSize: 10; font.bold: true }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { Layout.preferredWidth: 50; elide: Text.ElideRight; text: root.activePlayer === "auto" ? "App" : root.activePlayer; color: "#C4BAEB"; font.pixelSize: 10 }
                            Item {
                                Layout.fillWidth: true; Layout.preferredHeight: 14; implicitHeight: 14
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 5; radius: 3; color: "#2E204A"
                                    Rectangle {
                                        width: Math.max(5, parent.width * (root.appVolume / 100))
                                        height: parent.height; radius: 3
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#B84DFF" }
                                            GradientStop { position: 1.0; color: "#2EE66B" }
                                        }
                                    }
                                }
                                Rectangle {
                                    width: 11; height: 11; radius: 6; anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - 11, parent.width * (root.appVolume / 100) - 5))
                                    color: "#FFFFFF"; border.width: 2; border.color: "#B84DFF"
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => root.setPlayerVol((m.x / width) * 100)
                                    onPositionChanged: (m) => { if (pressed) root.setPlayerVol((m.x / width) * 100) }
                                }
                            }
                            Text { Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight; text: root.appVolume + "%"; color: Theme.violet; font.pixelSize: 10; font.bold: true }
                        }
                    }
                }

                // Card 2: Playback Modes
                GlassPanel {
                    Layout.preferredWidth: 238
                    Layout.minimumWidth: 238
                    Layout.fillHeight: true
                    cornerRadius: 14
                    surfaceOpacity: 0.88
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Modo de reproducción"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: "♥ " + root.likedKeys.length + "/" + Math.max(1, root.trackHistory.length); color: "#FF6DA6"; font.pixelSize: 10; font.bold: true }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 30; implicitHeight: 30; radius: 8
                                color: root.shuffleOn ? "#6A3BFF" : "#22163F"
                                border.width: 1; border.color: root.shuffleOn ? Theme.cyan : "#6A48B8"
                                Text { anchors.centerIn: parent; text: "Aleatorio"; color: "#FFFFFF"; font.pixelSize: 10; font.bold: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleShuffle() }
                            }
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 30; implicitHeight: 30; radius: 8
                                color: root.loopMode === "Playlist" ? "#6A3BFF" : "#22163F"
                                border.width: 1; border.color: root.loopMode === "Playlist" ? Theme.cyan : "#6A48B8"
                                Text { anchors.centerIn: parent; text: "Lista"; color: "#FFFFFF"; font.pixelSize: 10; font.bold: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setLoop("Playlist") }
                            }
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 30; implicitHeight: 30; radius: 8
                                color: root.loopMode === "Track" ? "#6A3BFF" : "#22163F"
                                border.width: 1; border.color: root.loopMode === "Track" ? Theme.cyan : "#6A48B8"
                                Text { anchors.centerIn: parent; text: "Pista"; color: "#FFFFFF"; font.pixelSize: 10; font.bold: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setLoop("Track") }
                            }
                        }
                    }
                }

                // Card 3: Audio Sink Output + Compact Abrir Chip
                GlassPanel {
                    Layout.preferredWidth: 238
                    Layout.minimumWidth: 238
                    Layout.fillHeight: true
                    cornerRadius: 14
                    surfaceOpacity: 0.88
                    borderAccent: Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("audio-speakers"); implicitSize: 13 }
                            Text {
                                text: root.audioSink === "bluetooth" ? "Bluetooth" : (root.audioSink === "hdmi" ? "Salida HDMI" : "Altavoces")
                                color: "#FFFFFF"
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 62; height: 20; radius: 6
                                color: "#2E204A"
                                border.width: 1; border.color: Qt.rgba(0, 0.9, 1, 0.55)
                                Text { anchors.centerIn: parent; text: "Abrir ↗"; color: "#FFFFFF"; font.pixelSize: 10 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.openActiveApp() }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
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
                                    Layout.preferredHeight: 30
                                    implicitHeight: 30
                                    radius: 8
                                    color: root.audioSink === modelData.id ? "#2A1B52" : "#22163F"
                                    border.width: 1
                                    border.color: root.audioSink === modelData.id ? Theme.cyan : Qt.rgba(0.42, 0.28, 0.72, 0.55)
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: root.audioSink === modelData.id ? "#FFFFFF" : "#C4BAEB"
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.switchSink(modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
