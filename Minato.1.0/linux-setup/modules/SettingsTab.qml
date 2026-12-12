import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../config"
import "../components"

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
    property bool dashboardPinned: true
    property string statusHint: ""

    signal dockAutoHideToggled(bool enabled)
    signal dashboardPinnedToggled(bool pinned)

    // Real systemd-inhibit lock while Modo Cafeína is active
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

    // Read real hardware & Kubuntu session states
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

    function cycleWallpaper() {
        actionRunner.command = [
            "sh", "-c",
            "WALL=$(find \"$HOME/Pictures\" /usr/share/wallpapers -type f \\( -iname '*.jpg' -o -iname '*.png' \\) 2>/dev/null | shuf -n 1); " +
            "[ -n \"$WALL\" ] && plasma-apply-wallpaperimage \"$WALL\" 2>/dev/null || true"
        ]
        actionRunner.running = true
        root.statusHint = "Fondo de escritorio actualizado"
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

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // Left Column: Energía + BOE 3550 + Hardware XTRATECH
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Card 1: Energía i3-1215U + Frecuencia BOE 3550
            GlassPanel {
                Layout.fillWidth: true
                implicitHeight: 158
                borderAccent: Theme.cyan

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Energía y Panel BOE"
                            color: Theme.textPrimary
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "i3-1215U · 57 Wh"
                            color: Theme.textMuted
                            font.pixelSize: 10
                        }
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
                            delegate: GlassPanel {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 48
                                cornerRadius: 9
                                borderAccent: root.energyProfile === modelData.key ? Theme.cyan : Theme.violet
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 1
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.label
                                        color: Theme.textPrimary
                                        font.pixelSize: 11
                                        font.bold: root.energyProfile === modelData.key
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.hint
                                        color: Theme.textMuted
                                        font.pixelSize: 9
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setEnergyProfile(modelData.key)
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Frecuencia 1080p (" + root.edpOutput + ")"
                                color: Theme.textPrimary
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                text: root.refreshRateHz === 60 ? "60 Hz · Fluidez estándar" : "48 Hz · Ahorro de batería"
                                color: Theme.textMuted
                                font.pixelSize: 10
                            }
                        }
                        Repeater {
                            model: [60, 48]
                            delegate: GlassPanel {
                                required property int modelData
                                width: 52
                                height: 26
                                cornerRadius: 8
                                borderAccent: root.refreshRateHz === modelData ? Theme.cyan : Theme.violet
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData + " Hz"
                                    color: Theme.textPrimary
                                    font.pixelSize: 10
                                    font.bold: root.refreshRateHz === modelData
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setRefreshRate(modelData)
                                }
                            }
                        }
                    }
                }
            }

            // Card 2: Hardware XTRATECH
            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.violet

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        text: "Hardware XTRATECH"
                        color: Theme.textPrimary
                        font.pixelSize: 13
                        font.bold: true
                    }

                    // Keyboard backlight (auto-detected)
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Luz de teclado"
                            color: Theme.textSecondary
                            font.pixelSize: 11
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.hasKbdBacklight ? (root.kbdLevel === 0 ? "Off" : (root.kbdLevel === 1 ? "50%" : "100%")) : "Tecla Fn"
                            color: Theme.cyan
                            font.pixelSize: 11
                            font.bold: true
                        }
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
                            delegate: GlassPanel {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 28
                                cornerRadius: 8
                                borderAccent: root.kbdLevel === modelData.lvl ? Theme.cyan : Theme.violet
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: Theme.textPrimary
                                    font.pixelSize: 11
                                    font.bold: root.kbdLevel === modelData.lvl
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setKbdBacklight(modelData.lvl)
                                }
                            }
                        }
                    }

                    // Touchpad toggle
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Touchpad integrado"
                                color: Theme.textPrimary
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                text: root.touchpadEnabled ? "Activo en KWin Wayland" : "Desactivado"
                                color: Theme.textMuted
                                font.pixelSize: 10
                            }
                        }
                        GlassPanel {
                            width: 72
                            height: 26
                            cornerRadius: 13
                            borderAccent: root.touchpadEnabled ? Theme.cyan : Theme.danger
                            Text {
                                anchors.centerIn: parent
                                text: root.touchpadEnabled ? "Activo" : "Off"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleTouchpad()
                            }
                        }
                    }

                    // Tap-to-Click toggle
                    RowLayout {
                        Layout.fillWidth: true
                        opacity: root.touchpadEnabled ? 1.0 : 0.45
                        Text {
                            Layout.fillWidth: true
                            text: "Tocar para hacer clic (Tap)"
                            color: Theme.textPrimary
                            font.pixelSize: 11
                        }
                        GlassPanel {
                            width: 72
                            height: 26
                            cornerRadius: 13
                            borderAccent: root.touchpadTap ? Theme.violet : Theme.textMuted
                            Text {
                                anchors.centerIn: parent
                                text: root.touchpadTap ? "Sí" : "No"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleTouchpadTap()
                            }
                        }
                    }

                    // Modo Cafeína
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Modo Cafeína"
                                color: Theme.textPrimary
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                text: root.caffeineOn ? "Evitando suspensión (systemd-inhibit)" : "Suspensión automática normal"
                                color: Theme.textMuted
                                font.pixelSize: 10
                            }
                        }
                        GlassPanel {
                            width: 72
                            height: 26
                            cornerRadius: 13
                            borderAccent: root.caffeineOn ? Theme.emerald : Theme.violet
                            Text {
                                anchors.centerIn: parent
                                text: root.caffeineOn ? "Activo" : "Off"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.caffeineOn = !root.caffeineOn
                            }
                        }
                    }
                }
            }
        }

        // Right Column: Personalización MINATO + Mantenimiento Kubuntu
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Card 3: Apariencia y Shell MINATO
            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: Theme.magenta

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Personalización MINATO"
                            color: Theme.textPrimary
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        GlassPanel {
                            width: 82
                            height: 28
                            cornerRadius: 8
                            borderAccent: root.darkMode ? Theme.violet : Theme.cyan
                            Text {
                                anchors.centerIn: parent
                                text: root.darkMode ? "Oscuro" : "Claro"
                                color: Theme.textPrimary
                                font.pixelSize: 11
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleTheme()
                            }
                        }
                    }

                    // Quick wallpaper switcher
                    GlassPanel {
                        Layout.fillWidth: true
                        height: 44
                        cornerRadius: 10
                        borderAccent: Theme.cyan
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            Text {
                                Layout.fillWidth: true
                                text: "Cambiar fondo de pantalla"
                                color: Theme.textPrimary
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                text: "Rotar"
                                color: Theme.cyan
                                font.pixelSize: 11
                                font.bold: true
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cycleWallpaper()
                        }
                    }

                    // Auto-ocultar Dock
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Auto-ocultar Dock"
                                color: Theme.textPrimary
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                text: "Mostrar Dock solo al bajar el puntero"
                                color: Theme.textMuted
                                font.pixelSize: 10
                            }
                        }
                        GlassPanel {
                            width: 72
                            height: 26
                            cornerRadius: 13
                            borderAccent: root.dockAutoHide ? Theme.cyan : Theme.violet
                            Text {
                                anchors.centerIn: parent
                                text: root.dockAutoHide ? "Sí" : "No"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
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

                    // Mantener panel fijo
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Mantener panel fijo"
                                color: Theme.textPrimary
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                text: "No cerrar al mover el puntero fuera"
                                color: Theme.textMuted
                                font.pixelSize: 10
                            }
                        }
                        GlassPanel {
                            width: 72
                            height: 26
                            cornerRadius: 13
                            borderAccent: root.dashboardPinned ? Theme.magenta : Theme.violet
                            Text {
                                anchors.centerIn: parent
                                text: root.dashboardPinned ? "Fijo" : "Auto"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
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

                    Item { Layout.fillHeight: true }
                }
            }

            // Card 4: Mantenimiento Kubuntu (59.5 GB SSD)
            GlassPanel {
                Layout.fillWidth: true
                implicitHeight: 132
                borderAccent: Theme.cyan

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Mantenimiento Kubuntu"
                            color: Theme.textPrimary
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.freeDiskLabel
                            color: Theme.emerald
                            font.pixelSize: 11
                            font.bold: true
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        GlassPanel {
                            Layout.fillWidth: true
                            height: 36
                            cornerRadius: 9
                            borderAccent: Theme.cyan
                            Text {
                                anchors.centerIn: parent
                                text: "Suspender"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.suspendLaptop()
                            }
                        }

                        GlassPanel {
                            Layout.fillWidth: true
                            height: 36
                            cornerRadius: 9
                            borderAccent: Theme.violet
                            Text {
                                anchors.centerIn: parent
                                text: "Recargar"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.reloadShell()
                            }
                        }

                        GlassPanel {
                            Layout.fillWidth: true
                            height: 36
                            cornerRadius: 9
                            borderAccent: Theme.magenta
                            Text {
                                anchors.centerIn: parent
                                text: "Limpiar"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.cleanUserCache()
                            }
                        }

                        GlassPanel {
                            Layout.fillWidth: true
                            height: 36
                            cornerRadius: 9
                            borderAccent: Theme.emerald
                            Text {
                                anchors.centerIn: parent
                                text: "Info PC"
                                color: Theme.textPrimary
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.launchApp("kinfocenter")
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
                        Text {
                            anchors.centerIn: parent
                            text: "Configuración completa de KDE"
                            color: "#FFFFFF"
                            font.pixelSize: 12
                            font.bold: true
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
