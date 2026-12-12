import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "config"
import "components"

Item {
    id: root

    // Tailored for XTRATECH XT-N15I312-GR (i3-1215U · BOE 3550 60/48Hz · Kubuntu Plasma 6 Wayland)
    property string energyProfile: "balanced"
    property int refreshRateHz: 60
    property string edpOutput: "eDP-1"
    property string freeDiskLabel: "32 GB libres"
    property int kbdLevel: 1 // 0 = Off, 1 = 50%, 2 = 100%
    property bool hasKbdBacklight: false
    property bool touchpadEnabled: true
    property bool touchpadTap: true
    property string touchpadPath: ""
    property bool caffeineOn: false
    property bool darkMode: true
    property bool dockAutoHide: false
    property bool dashboardPinned: false
    property string selectedWall: "fondo.jpg"
    property string statusHint: ""

    signal dockAutoHideToggled(bool enabled)
    signal dashboardPinnedToggled(bool pinned)

    Process {
        id: caffeineInhibitor
        command: [
            "systemd-inhibit",
            "--what=idle:sleep:handle-lid-switch",
            "--who=MINATO-Shell",
            "--why=Modo Cafeína activo",
            "sleep",
            "infinity"
        ]
        running: root.caffeineOn
    }

    Process {
        id: actionRunner
        running: false
        onExited: stateReader.running = true
    }

    Process {
        id: detachedLauncher
        running: false
    }

    Process {
        id: stateReader
        command: [
            "sh", "-c",
            "PWR=$(powerprofilesctl get 2>/dev/null || echo balanced); " +
            "KS=$(kscreen-doctor -o 2>/dev/null | sed 's/\\x1b\\[[0-9;]*m//g'); " +
            "EDP=$(echo \"$KS\" | grep -oE 'eDP-[0-9]+' | head -n1); [ -z \"$EDP\" ] && EDP='eDP-1'; " +
            "HZ=60; echo \"$KS\" | grep -qE '1920x1080@48[^*]*\\*' && HZ=48; " +
            "FREE=$(df -BG --output=avail / 2>/dev/null | tail -n1 | tr -dc '0-9'); [ -z \"$FREE\" ] && FREE='32'; " +
            "KBD=$(brightnessctl -d '*kbd_backlight*' -m 2>/dev/null | head -n1 | cut -d, -f4 | tr -d '%'); " +
            "if [ -n \"$KBD\" ]; then KBDSUP=1; else KBD=0; KBDSUP=0; fi; " +
            "TPATH=$(for p in $(qdbus6 org.kde.KWin 2>/dev/null | grep '/org/kde/KWin/InputDevice/event'); do " +
            "  ISTP=$(qdbus6 org.kde.KWin \"$p\" org.kde.KWin.InputDevice.touchpad 2>/dev/null); " +
            "  if [ \"$ISTP\" = \"true\" ]; then echo \"$p\"; break; fi; " +
            "done); " +
            "if [ -n \"$TPATH\" ]; then " +
            "  TPEN=$(qdbus6 org.kde.KWin \"$TPATH\" org.kde.KWin.InputDevice.enabled 2>/dev/null || echo true); " +
            "  TPTAP=$(qdbus6 org.kde.KWin \"$TPATH\" org.kde.KWin.InputDevice.tapToClick 2>/dev/null || echo true); " +
            "else TPEN=true; TPTAP=true; fi; " +
            "SCHEME=$(kreadconfig6 --file kdeglobals --group General --key ColorScheme 2>/dev/null); " +
            "DARK=1; echo \"$SCHEME\" | grep -qi 'light' && DARK=0; " +
            "echo \"$PWR|$EDP|$HZ|$FREE|$KBDSUP|$KBD|$TPATH|$TPEN|$TPTAP|$DARK\""
        ]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.trim().split("|")
                if (p.length < 10) return
                if (p[0]) root.energyProfile = p[0]
                if (p[1]) root.edpOutput = p[1]
                root.refreshRateHz = (parseInt(p[2]) === 48) ? 48 : 60
                root.freeDiskLabel = (p[3] || "32") + " GB libres"
                root.hasKbdBacklight = (p[4] === "1")
                var kbdPct = parseInt(p[5]) || 0
                root.kbdLevel = kbdPct === 0 ? 0 : (kbdPct <= 60 ? 1 : 2)
                root.touchpadPath = p[6] || ""
                root.touchpadEnabled = (p[7] !== "false")
                root.touchpadTap = (p[8] !== "false")
                root.darkMode = (p[9] !== "0")
            }
        }
    }

    Timer {
        interval: 4000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: stateReader.running = true
    }

    function setEnergyProfile(profile) {
        root.energyProfile = profile
        actionRunner.command = ["powerprofilesctl", "set", profile]
        actionRunner.running = true
    }

    function setRefreshRate(hz) {
        root.refreshRateHz = hz
        var outName = root.edpOutput || "eDP-1"
        actionRunner.command = [
            "sh", "-c",
            "kscreen-doctor output." + outName + ".mode.1920x1080@" + hz + " 2>/dev/null || true"
        ]
        actionRunner.running = true
        root.statusHint = "Panel BOE ajustado a " + hz + " Hz"
    }

    function setKbdBacklight(level) {
        if (!root.hasKbdBacklight) {
            root.statusHint = "Tu XTRATECH controla la luz con tecla Fn"
            return
        }
        root.kbdLevel = level
        var pct = level === 0 ? "0" : (level === 1 ? "50%" : "100%")
        actionRunner.command = ["sh", "-c", "brightnessctl -d '*kbd_backlight*' set " + pct + " 2>/dev/null || true"]
        actionRunner.running = true
    }

    function toggleTouchpad() {
        var next = !root.touchpadEnabled
        root.touchpadEnabled = next
        if (root.touchpadPath) {
            actionRunner.command = [
                "qdbus6", "org.kde.KWin", root.touchpadPath,
                "org.freedesktop.DBus.Properties.Set", "org.kde.KWin.InputDevice", "enabled",
                next ? "true" : "false"
            ]
            actionRunner.running = true
        }
    }

    function toggleTouchpadTap() {
        if (!root.touchpadEnabled) return
        var next = !root.touchpadTap
        root.touchpadTap = next
        if (root.touchpadPath) {
            actionRunner.command = [
                "qdbus6", "org.kde.KWin", root.touchpadPath,
                "org.freedesktop.DBus.Properties.Set", "org.kde.KWin.InputDevice", "tapToClick",
                next ? "true" : "false"
            ]
            actionRunner.running = true
        }
    }

    function toggleTheme() {
        var nextDark = !root.darkMode
        root.darkMode = nextDark
        var scheme = nextDark ? "BreezeDark" : "BreezeLight"
        actionRunner.command = ["sh", "-c", "plasma-apply-colorscheme " + scheme + " 2>/dev/null || true"]
        actionRunner.running = true
    }

    function applyWallpaperFile(fileName) {
        root.selectedWall = fileName
        actionRunner.command = [
            "sh", "-c",
            "WALL=\"$HOME/Desktop/MINATO/MINATO-Shell/" + fileName + "\"; " +
            "[ -f \"$WALL\" ] && plasma-apply-wallpaperimage \"$WALL\" 2>/dev/null || true"
        ]
        actionRunner.running = true
        root.statusHint = "Fondo aplicado: " + fileName
    }

    function cleanUserCache() {
        actionRunner.command = [
            "sh", "-c",
            "rm -rf \"$HOME/.cache/thumbnails\"/* \"$HOME/.local/share/Trash/files\"/* \"$HOME/.local/share/Trash/info\"/* 2>/dev/null || true"
        ]
        actionRunner.running = true
        root.statusHint = "Miniaturas y papelera limpiadas"
    }

    function suspendLaptop() {
        detachedLauncher.command = ["systemctl", "suspend"]
        detachedLauncher.running = true
    }

    function reloadShell() {
        detachedLauncher.command = ["systemctl", "--user", "restart", "minato-shell.service"]
        detachedLauncher.running = true
    }

    function launchApp(cmd) {
        detachedLauncher.command = ["sh", "-c", cmd + " >/dev/null 2>&1 &"]
        detachedLauncher.running = true
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0822"
        border.width: 1
        border.color: Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.65)

        Image {
            anchors.fill: parent
            source: "fondo.jpg"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.34
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.05, 0.03, 0.14, 0.56)
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 11
            spacing: 10

            // Left Column: Energía + Hardware XTRATECH
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                // Card 1: Energía y Panel BOE
                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 158
                    cornerRadius: 18
                    surfaceOpacity: 0.72
                    borderAccent: Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("preferences-system-power-management"); implicitSize: 16 }
                            Text { text: "Energía y Panel BOE"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: "i3-1215U · 57 Wh"; color: Theme.textMuted; font.pixelSize: 10 }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: [
                                    { key: "performance", label: "Rendimiento", hint: "Máximo i3" },
                                    { key: "balanced", label: "Equilibrado", hint: "Diario" },
                                    { key: "power-saver", label: "Ahorro", hint: "Batería" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    height: 46
                                    radius: 10
                                    color: root.energyProfile === modelData.key ? Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.28) : Qt.rgba(1, 1, 1, 0.06)
                                    border.width: 1
                                    border.color: root.energyProfile === modelData.key ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.4)
                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 1
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hint; color: root.energyProfile === modelData.key ? Theme.cyan : Theme.textMuted; font.pixelSize: 9 }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setEnergyProfile(modelData.key) }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            IconImage { source: Quickshell.iconPath("video-display"); implicitSize: 16 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text { text: "Frecuencia 1080p (" + root.edpOutput + ")"; color: Theme.textPrimary; font.pixelSize: 11.5; font.bold: true }
                                Text { text: root.refreshRateHz === 60 ? "60 Hz · Fluidez estándar" : "48 Hz · Ahorro batería"; color: Theme.textMuted; font.pixelSize: 9.5 }
                            }
                            Repeater {
                                model: [60, 48]
                                delegate: Rectangle {
                                    required property int modelData
                                    width: 50; height: 26; radius: 8
                                    color: root.refreshRateHz === modelData ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.22) : Theme.bgElevated
                                    border.width: 1
                                    border.color: root.refreshRateHz === modelData ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.45)
                                    Text { anchors.centerIn: parent; text: modelData + " Hz"; color: Theme.textPrimary; font.pixelSize: 10.5; font.bold: true }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setRefreshRate(modelData) }
                                }
                            }
                        }
                    }
                }

                // Card 2: Hardware XTRATECH
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.72
                    borderAccent: Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("input-keyboard"); implicitSize: 16 }
                            Text { text: "Hardware XTRATECH"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: root.hasKbdBacklight ? "LED detectado" : "Tecla Fn"; color: Theme.cyan; font.pixelSize: 10 }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            opacity: root.hasKbdBacklight ? 1.0 : 0.45
                            Repeater {
                                model: [
                                    { lvl: 0, label: "Apagado" },
                                    { lvl: 1, label: "50%" },
                                    { lvl: 2, label: "100%" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    height: 28; radius: 8
                                    color: root.kbdLevel === modelData.lvl ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.22) : Theme.bgElevated
                                    border.width: 1
                                    border.color: root.kbdLevel === modelData.lvl ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.45)
                                    Text { anchors.centerIn: parent; text: modelData.label; color: Theme.textPrimary; font.pixelSize: 11; font.bold: root.kbdLevel === modelData.lvl }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setKbdBacklight(modelData.lvl) }
                                }
                            }
                        }

                        // Touchpad Pill Toggle
                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("input-touchpad"); implicitSize: 18 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text { text: "Touchpad integrado"; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                                Text { text: root.touchpadEnabled ? "Activo en KWin Wayland" : "Desactivado"; color: Theme.textMuted; font.pixelSize: 10 }
                            }
                            Rectangle {
                                width: 40; height: 22; radius: 11
                                color: root.touchpadEnabled ? "#B84DFF" : "#2B244A"
                                border.width: 1; border.color: root.touchpadEnabled ? "#00E5FF" : "#554D7A"
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.touchpadEnabled ? 20 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 140 } }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleTouchpad() }
                            }
                        }

                        // Tap-to-Click Pill Toggle
                        RowLayout {
                            Layout.fillWidth: true
                            opacity: root.touchpadEnabled ? 1.0 : 0.45
                            IconImage { source: Quickshell.iconPath("input-mouse"); implicitSize: 18 }
                            Text { Layout.fillWidth: true; text: "Tocar para hacer clic (Tap)"; color: Theme.textPrimary; font.pixelSize: 11.5 }
                            Rectangle {
                                width: 40; height: 22; radius: 11
                                color: (root.touchpadEnabled && root.touchpadTap) ? "#B84DFF" : "#2B244A"
                                border.width: 1; border.color: (root.touchpadEnabled && root.touchpadTap) ? "#00E5FF" : "#554D7A"
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: (root.touchpadEnabled && root.touchpadTap) ? 20 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 140 } }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleTouchpadTap() }
                            }
                        }

                        // Modo Cafeína Pill Toggle
                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("caffeine"); implicitSize: 18 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text { text: "Modo Cafeína"; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                                Text { text: root.caffeineOn ? "Evitando suspensión (systemd-inhibit)" : "Suspensión automática normal"; color: root.caffeineOn ? Theme.emerald : Theme.textMuted; font.pixelSize: 10 }
                            }
                            Rectangle {
                                width: 40; height: 22; radius: 11
                                color: root.caffeineOn ? "#B84DFF" : "#2B244A"
                                border.width: 1; border.color: root.caffeineOn ? "#00E5FF" : "#554D7A"
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.caffeineOn ? 20 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 140 } }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.caffeineOn = !root.caffeineOn }
                            }
                        }
                    }
                }
            }

            // Right Column: Personalización MINATO + Mantenimiento Kubuntu
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                // Card 3: Apariencia + Miniaturas de Fondo
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.72
                    borderAccent: Theme.magenta

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("preferences-desktop-theme"); implicitSize: 16 }
                            Text { text: "Personalización MINATO"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                width: 78; height: 26; radius: 8
                                color: Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.25)
                                border.width: 1; border.color: root.darkMode ? Theme.violet : Theme.cyan
                                Text { anchors.centerIn: parent; text: root.darkMode ? "Oscuro" : "Claro"; color: Theme.textPrimary; font.pixelSize: 11; font.bold: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleTheme() }
                            }
                        }

                        // Visual 3x2 Wallpaper Grid using local MINATO-Shell assets
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            rowSpacing: 6
                            columnSpacing: 6

                            Repeater {
                                model: [
                                    { file: "fondo.jpg", name: "Nocturno" },
                                    { file: "brillo_fondo.jpg", name: "Aurora" },
                                    { file: "musica.png", name: "Neon" },
                                    { file: "brillo.png", name: "Solar" },
                                    { file: "wifi.png", name: "Ondas" },
                                    { file: "blutu.png", name: "Pulso" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    height: 44
                                    radius: 9
                                    clip: true
                                    border.width: root.selectedWall === modelData.file ? 2 : 1
                                    border.color: root.selectedWall === modelData.file ? Theme.cyan : Qt.rgba(1, 1, 1, 0.2)

                                    Image {
                                        anchors.fill: parent
                                        source: modelData.file
                                        fillMode: Image.PreserveAspectCrop
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "transparent" }
                                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
                                        }
                                    }
                                    Text {
                                        anchors.bottom: parent.bottom
                                        anchors.left: parent.left
                                        anchors.margins: 5
                                        text: modelData.name
                                        color: "#FFFFFF"
                                        font.pixelSize: 9.5
                                        font.bold: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.applyWallpaperFile(modelData.file)
                                    }
                                }
                            }
                        }

                        // Auto-ocultar Dock Pill Toggle
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text { text: "Auto-ocultar Dock"; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                                Text { text: "Mostrar Dock solo al bajar puntero"; color: Theme.textMuted; font.pixelSize: 9.5 }
                            }
                            Rectangle {
                                width: 40; height: 22; radius: 11
                                color: root.dockAutoHide ? "#B84DFF" : "#2B244A"
                                border.width: 1; border.color: root.dockAutoHide ? "#00E5FF" : "#554D7A"
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.dockAutoHide ? 20 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.dockAutoHide = !root.dockAutoHide
                                        root.dockAutoHideToggled(root.dockAutoHide)
                                    }
                                }
                            }
                        }

                        // Mantener panel fijo Pill Toggle
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text { text: "Mantener panel fijo"; color: Theme.textPrimary; font.pixelSize: 12; font.bold: true }
                                Text { text: "No cerrar al mover el puntero fuera"; color: Theme.textMuted; font.pixelSize: 9.5 }
                            }
                            Rectangle {
                                width: 40; height: 22; radius: 11
                                color: root.dashboardPinned ? "#B84DFF" : "#2B244A"
                                border.width: 1; border.color: root.dashboardPinned ? "#00E5FF" : "#554D7A"
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.dashboardPinned ? 20 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.dashboardPinned = !root.dashboardPinned
                                        root.dashboardPinnedToggled(root.dashboardPinned)
                                    }
                                }
                            }
                        }

                        Text {
                            visible: root.statusHint.length > 0
                            text: root.statusHint
                            color: Theme.cyan
                            font.pixelSize: 10
                        }
                    }
                }

                // Card 4: Mantenimiento Kubuntu
                GlassPanel {
                    Layout.fillWidth: true
                    implicitHeight: 132
                    cornerRadius: 18
                    surfaceOpacity: 0.72
                    borderAccent: Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("preferences-system"); implicitSize: 16 }
                            Text { text: "Mantenimiento Kubuntu"; color: Theme.textPrimary; font.pixelSize: 13; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: root.freeDiskLabel; color: Theme.emerald; font.pixelSize: 11; font.bold: true }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: [
                                    { key: "suspend", label: "Suspender", icon: "system-suspend", col: Theme.cyan },
                                    { key: "reload", label: "Recargar", icon: "view-refresh", col: Theme.violet },
                                    { key: "clean", label: "Limpiar", icon: "edit-clear", col: Theme.magenta },
                                    { key: "info", label: "Info PC", icon: "hwinfo", col: Theme.emerald }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    height: 38
                                    radius: 10
                                    color: Qt.rgba(1, 1, 1, 0.06)
                                    border.width: 1
                                    border.color: Qt.rgba(modelData.col.r, modelData.col.g, modelData.col.b, 0.65)
                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 1
                                        IconImage { anchors.horizontalCenter: parent.horizontalCenter; source: Quickshell.iconPath(modelData.icon); implicitSize: 14 }
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; color: Theme.textPrimary; font.pixelSize: 9.5; font.bold: true }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (modelData.key === "suspend") root.suspendLaptop()
                                            else if (modelData.key === "reload") root.reloadShell()
                                            else if (modelData.key === "clean") root.cleanUserCache()
                                            else root.launchApp("kinfocenter")
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 10
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: Theme.violet }
                                GradientStop { position: 1.0; color: Theme.cyan }
                            }
                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                IconImage { source: Quickshell.iconPath("preferences-system"); implicitSize: 15; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Configuración completa de KDE"; color: "#FFFFFF"; font.pixelSize: 12; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.launchApp("systemsettings")
                            }
                        }
                    }
                }
            }
        }
    }
}
