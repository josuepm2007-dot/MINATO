import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../tabs"

PanelWindow {
    id: root

    property bool panelVisible: false
    property bool panelPinned: false
    property bool dockAutoHide: false
    property int currentTab: 0
    property bool sessionMenuOpen: false
    property bool hoveringButton: false
    property bool hoveringPanel: false

    signal dockAutoHideToggled(bool enabled)
    signal panelPinnedToggled(bool pinned)

    Process {
        id: prefsReader
        command: [
            "sh", "-c",
            "D=0; [ -f \"$HOME/.config/minato-dock-autohide\" ] && D=1; " +
            "P=0; [ -f \"$HOME/.config/minato-panel-pinned\" ] && P=1; " +
            "echo \"$D|$P\""
        ]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.trim().split("|")
                if (parts.length >= 2) {
                    root.dockAutoHide = (parts[0] === "1")
                    root.panelPinned = (parts[1] === "1")
                }
            }
        }
    }

    anchors { top: true; left: true }
    margins { top: 3; left: (screen.width - implicitWidth) / 2 }

    implicitWidth: 880
    implicitHeight: 564
    color: "transparent"
    visible: panelVisible
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    function buttonEntered() {
        hoveringButton = true
        hideTimer.stop()
        panelVisible = true
    }

    function buttonExited() {
        hoveringButton = false
        scheduleHide()
    }

    function scheduleHide() {
        if (!panelPinned)
            hideTimer.restart()
    }

    Timer {
        id: hideTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (!root.hoveringButton && !root.hoveringPanel && !root.panelPinned)
                root.panelVisible = false
        }
    }

    onPanelVisibleChanged: {
        if (panelVisible)
            mainFocus.forceActiveFocus()
        else
            root.sessionMenuOpen = false
    }

    Rectangle {
        id: mainFocus
        anchors.fill: parent
        anchors.margins: 8
        radius: 22
        color: "#F00C1220"
        border.width: 1
        border.color: "#554AE8FF"

        Canvas {
            id: mainHudCanvas
            anchors.fill: parent
            z: 50
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                let ctx = getContext("2d")
                ctx.reset()
                let w = width, h = height, r = 22
                if (w <= 4 || h <= 4) return

                let grad = ctx.createLinearGradient(0, 0, w, h)
                grad.addColorStop(0.0, "#AA4AE8FF")
                grad.addColorStop(0.5, "#777D6BFF")
                grad.addColorStop(1.0, "#AAD84DFF")

                ctx.strokeStyle = grad
                ctx.lineWidth = 1.5
                ctx.beginPath()
                ctx.roundedRect(1, 1, w - 2, h - 2, r, r)
                ctx.stroke()
            }
        }

        focus: true

        HoverHandler {
            onHoveredChanged: {
                root.hoveringPanel = hovered
                if (hovered)
                    hideTimer.stop()
                else
                    root.scheduleHide()
            }
        }
        Keys.onEscapePressed: { if (root.sessionMenuOpen) root.sessionMenuOpen = false; else root.panelVisible = false }
        Keys.onLeftPressed: { if (root.currentTab > 0) root.currentTab-- }
        Keys.onRightPressed: { if (root.currentTab < 5) root.currentTab++ }

        MouseArea {
            anchors.fill: parent
            onClicked: { root.sessionMenuOpen = false; mainFocus.forceActiveFocus() }
            z: -1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            // --- BARRA SUPERIOR ---
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                radius: 16
                color: "#D80E0822"
                border.color: "#8800E5FF"
                border.width: 1.5

                Row {
                    id: tabsRow
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 6

                    Repeater {
                        model: [
                            { name: "Inicio",    icon: "go-home" },
                            { name: "Música",    icon: "audio-headphones" },
                            { name: "Brillo",    icon: "brightness-high" },
                            { name: "Wi-Fi",     icon: "network-wireless" },
                            { name: "Bluetooth", icon: "bluetooth-active" },
                            { name: "Ajustes",   icon: "preferences-system" }
                        ]
                        Rectangle {
                            width: (tabsRow.width - 30) / 6
                            height: tabsRow.height
                            radius: 10
                            color: root.currentTab === index ? "#AA281A52" : "transparent"
                            border.color: root.currentTab === index ? "#CC00E5FF" : "transparent"
                            border.width: 1.5

                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                IconImage {
                                    source: Quickshell.iconPath(modelData.icon)
                                    implicitSize: 17
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                                Text {
                                    text: modelData.name
                                    color: root.currentTab === index ? "#EAF3FF" : "#7F93B3"
                                    font.pixelSize: 10
                                    font.bold: root.currentTab === index
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    mainFocus.forceActiveFocus()
                                    root.currentTab = index
                                }
                            }
                        }
                    }
                }
            }

            // --- CONTENIDO (6 Pestañas MINATO 1.0) ---
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                OverviewTab   { anchors.fill: parent; visible: root.currentTab === 0 }
                MusicTab      { anchors.fill: parent; visible: root.currentTab === 1 }
                BrightnessTab { anchors.fill: parent; visible: root.currentTab === 2 }
                WifiTab       { anchors.fill: parent; visible: root.currentTab === 3 }
                BluetoothTab  { anchors.fill: parent; visible: root.currentTab === 4 }
                SettingsTab {
                    anchors.fill: parent
                    visible: root.currentTab === 5
                    dockAutoHide: root.dockAutoHide
                    dashboardPinned: root.panelPinned
                    onDockAutoHideToggled: (enabled) => {
                        root.dockAutoHide = enabled
                        root.dockAutoHideToggled(enabled)
                    }
                    onDashboardPinnedToggled: (pinned) => {
                        root.panelPinned = pinned
                        root.panelPinnedToggled(pinned)
                        if (!pinned && !root.hoveringPanel && !root.hoveringButton)
                            root.scheduleHide()
                    }
                }
            }

            // --- BARRA INFERIOR ---
            Rectangle {
                id: bottomSessionBar
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                z: 40
                radius: 16
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#E6151A2B" }
                    GradientStop { position: 1.0; color: "#EE0D111E" }
                }
                border.color: "#776E7AFF"
                border.width: 1

                Canvas {
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        let ctx = getContext("2d")
                        ctx.reset()
                        let w = width, h = height, r = 16
                        if (w <= 4 || h <= 4) return
                        let grad = ctx.createLinearGradient(0, 0, w, 0)
                        grad.addColorStop(0.0, "#884AE8FF")
                        grad.addColorStop(0.5, "#667A6BFF")
                        grad.addColorStop(1.0, "#99D84DFF")
                        ctx.strokeStyle = grad
                        ctx.lineWidth = 1.2
                        ctx.beginPath()
                        ctx.roundedRect(1, 1, w - 2, h - 2, r, r)
                        ctx.stroke()
                    }
                }

                // Usuario a la izquierda
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7

                    IconImage {
                        source: Quickshell.iconPath("user-identity")
                        implicitSize: 16
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: Quickshell.env("USER") || "Usuario"
                        color: "#DCE8FF"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // Controles centrales: Reposo, Reiniciar, Apagar, Sesión ▾
                Row {
                    id: sessionActionsRow
                    anchors.centerIn: parent
                    spacing: 14

                    // Reposo
                    Rectangle {
                        height: 32
                        width: suspendRow.implicitWidth + 18
                        radius: 11
                        color: suspendMa.containsMouse ? "#28B84DFF" : "transparent"
                        border.width: suspendMa.containsMouse ? 1 : 0
                        border.color: "#88B84DFF"

                        Row {
                            id: suspendRow
                            anchors.centerIn: parent
                            spacing: 7

                            Canvas {
                                width: 18; height: 18
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint: {
                                    let ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.strokeStyle = "#C166FF"
                                    ctx.lineWidth = 1.8
                                    ctx.lineCap = "round"
                                    ctx.lineJoin = "round"
                                    ctx.beginPath()
                                    ctx.arc(9.5, 9.5, 6.2, 0.35 * Math.PI, 1.68 * Math.PI, false)
                                    ctx.arc(12.2, 7.2, 4.7, 1.48 * Math.PI, 0.45 * Math.PI, true)
                                    ctx.closePath()
                                    ctx.stroke()
                                }
                            }

                            Text {
                                text: "Reposo"
                                color: "#EAF3FF"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: suspendMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.sessionMenuOpen = false
                                root.panelVisible = false
                                Quickshell.execDetached(["systemctl", "suspend"])
                            }
                        }
                    }

                    // Reiniciar
                    Rectangle {
                        height: 32
                        width: rebootRow.implicitWidth + 18
                        radius: 11
                        color: rebootMa.containsMouse ? "#283FE8FF" : "transparent"
                        border.width: rebootMa.containsMouse ? 1 : 0
                        border.color: "#883FE8FF"

                        Row {
                            id: rebootRow
                            anchors.centerIn: parent
                            spacing: 7

                            Canvas {
                                width: 18; height: 18
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint: {
                                    let ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.strokeStyle = "#3FE8FF"
                                    ctx.lineWidth = 1.9
                                    ctx.lineCap = "round"
                                    ctx.beginPath()
                                    ctx.arc(9, 9, 5.8, -0.35 * Math.PI, 1.38 * Math.PI, false)
                                    ctx.stroke()
                                    ctx.beginPath()
                                    ctx.moveTo(11.6, 2.2)
                                    ctx.lineTo(14.5, 5.2)
                                    ctx.lineTo(10.8, 6.2)
                                    ctx.stroke()
                                }
                            }

                            Text {
                                text: "Reiniciar"
                                color: "#EAF3FF"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: rebootMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.sessionMenuOpen = false
                                Quickshell.execDetached(["bash", "-c", "qdbus6 org.kde.Shutdown /Shutdown logoutAndReboot 2>/dev/null || systemctl reboot"])
                            }
                        }
                    }

                    // Apagar
                    Rectangle {
                        height: 32
                        width: powerRow.implicitWidth + 18
                        radius: 11
                        color: powerMa.containsMouse ? "#2639FF9C" : "transparent"
                        border.width: powerMa.containsMouse ? 1 : 0
                        border.color: "#8839FF9C"

                        Row {
                            id: powerRow
                            anchors.centerIn: parent
                            spacing: 7

                            Canvas {
                                width: 18; height: 18
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint: {
                                    let ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.strokeStyle = "#5CE85B"
                                    ctx.lineWidth = 1.9
                                    ctx.lineCap = "round"
                                    ctx.beginPath()
                                    ctx.arc(9, 9.6, 5.6, -0.32 * Math.PI, 1.32 * Math.PI, false)
                                    ctx.stroke()
                                    ctx.beginPath()
                                    ctx.moveTo(9, 2.8)
                                    ctx.lineTo(9, 8.6)
                                    ctx.stroke()
                                }
                            }

                            Text {
                                text: "Apagar"
                                color: "#EAF3FF"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: powerMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.sessionMenuOpen = false
                                Quickshell.execDetached(["bash", "-c", "qdbus6 org.kde.Shutdown /Shutdown logoutAndShutdown 2>/dev/null || systemctl poweroff"])
                            }
                        }
                    }

                    // Sesión ▾ + Menú flotante
                    Rectangle {
                        id: sessionBtn
                        height: 32
                        width: sessionRow.implicitWidth + 20
                        radius: 11
                        color: root.sessionMenuOpen || sessionMa.containsMouse ? "#322A334D" : "#1E222A40"
                        border.width: 1
                        border.color: root.sessionMenuOpen ? "#AA4AE8FF" : (sessionMa.containsMouse ? "#88B84DFF" : "#386D7EA8")

                        Row {
                            id: sessionRow
                            anchors.centerIn: parent
                            spacing: 7

                            Canvas {
                                width: 18; height: 18
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint: {
                                    let ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.strokeStyle = "#B84DFF"
                                    ctx.lineWidth = 1.8
                                    ctx.lineCap = "round"
                                    ctx.lineJoin = "round"
                                    ctx.beginPath()
                                    ctx.arc(9, 9, 5.8, 0.22 * Math.PI, 1.78 * Math.PI, false)
                                    ctx.stroke()
                                    ctx.beginPath()
                                    ctx.moveTo(8.5, 9)
                                    ctx.lineTo(15.2, 9)
                                    ctx.moveTo(13, 6.7)
                                    ctx.lineTo(15.4, 9)
                                    ctx.lineTo(13, 11.3)
                                    ctx.stroke()
                                }
                            }

                            Text {
                                text: "Sesión"
                                color: "#EAF3FF"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: root.sessionMenuOpen ? "▴" : "▾"
                                color: "#AEB9D4"
                                font.pixelSize: 11
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: sessionMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.sessionMenuOpen = !root.sessionMenuOpen
                        }

                        // Menú emergente sobre Sesión ▾
                        Rectangle {
                            id: sessionPopup
                            visible: root.sessionMenuOpen
                            z: 120
                            width: 214
                            height: 132
                            radius: 14
                            anchors.bottom: parent.top
                            anchors.bottomMargin: 12
                            anchors.right: parent.right
                            color: "#F4141826"
                            border.width: 1
                            border.color: "#775B80D6"

                            Canvas {
                                anchors.fill: parent
                                onPaint: {
                                    let ctx = getContext("2d")
                                    ctx.reset()
                                    let w = width, h = height, r = 14
                                    let grad = ctx.createLinearGradient(0, 0, w, h)
                                    grad.addColorStop(0.0, "#994AE8FF")
                                    grad.addColorStop(1.0, "#AAD84DFF")
                                    ctx.strokeStyle = grad
                                    ctx.lineWidth = 1.2
                                    ctx.beginPath()
                                    ctx.roundedRect(1, 1, w - 2, h - 2, r, r)
                                    ctx.stroke()
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton
                            }

                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 4

                                // 1. Bloquear la sesión
                                Rectangle {
                                    width: parent.width
                                    height: 36
                                    radius: 9
                                    color: lockOptMa.containsMouse ? "#284AE8FF" : "transparent"

                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.leftMargin: 10
                                        spacing: 10

                                        Canvas {
                                            width: 18; height: 18
                                            anchors.verticalCenter: parent.verticalCenter
                                            onPaint: {
                                                let ctx = getContext("2d")
                                                ctx.reset()
                                                ctx.strokeStyle = "#3FE8FF"
                                                ctx.lineWidth = 1.7
                                                ctx.lineJoin = "round"
                                                ctx.beginPath()
                                                ctx.roundedRect(3.5, 8, 11, 7.5, 2, 2)
                                                ctx.stroke()
                                                ctx.beginPath()
                                                ctx.arc(9, 7.8, 3.3, Math.PI, 0, false)
                                                ctx.stroke()
                                                ctx.fillStyle = "#3FE8FF"
                                                ctx.beginPath()
                                                ctx.arc(9, 11.7, 1.2, 0, Math.PI * 2)
                                                ctx.fill()
                                            }
                                        }

                                        Text {
                                            text: "Bloquear la sesión"
                                            color: "#EAF3FF"
                                            font.pixelSize: 12
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    MouseArea {
                                        id: lockOptMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.sessionMenuOpen = false
                                            root.panelVisible = false
                                            Quickshell.execDetached(["bash", "-c", "loginctl lock-session 2>/dev/null || qdbus6 org.freedesktop.ScreenSaver /ScreenSaver Lock"])
                                        }
                                    }
                                }

                                // 2. Cerrar sesión
                                Rectangle {
                                    width: parent.width
                                    height: 36
                                    radius: 9
                                    color: logoutOptMa.containsMouse ? "#28B84DFF" : "transparent"

                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.leftMargin: 10
                                        spacing: 10

                                        Canvas {
                                            width: 18; height: 18
                                            anchors.verticalCenter: parent.verticalCenter
                                            onPaint: {
                                                let ctx = getContext("2d")
                                                ctx.reset()
                                                ctx.strokeStyle = "#B84DFF"
                                                ctx.lineWidth = 1.7
                                                ctx.lineCap = "round"
                                                ctx.lineJoin = "round"
                                                ctx.beginPath()
                                                ctx.arc(9, 9, 5.6, 0.25 * Math.PI, 1.75 * Math.PI, false)
                                                ctx.stroke()
                                                ctx.beginPath()
                                                ctx.moveTo(8.5, 9)
                                                ctx.lineTo(15, 9)
                                                ctx.moveTo(12.8, 6.8)
                                                ctx.lineTo(15.2, 9)
                                                ctx.lineTo(12.8, 11.2)
                                                ctx.stroke()
                                            }
                                        }

                                        Text {
                                            text: "Cerrar sesión"
                                            color: "#EAF3FF"
                                            font.pixelSize: 12
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    MouseArea {
                                        id: logoutOptMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.sessionMenuOpen = false
                                            Quickshell.execDetached(["bash", "-c", "qdbus6 org.kde.Shutdown /Shutdown logout 2>/dev/null || loginctl terminate-session $XDG_SESSION_ID"])
                                        }
                                    }
                                }

                                // 3. Cambiar de usuario
                                Rectangle {
                                    width: parent.width
                                    height: 36
                                    radius: 9
                                    color: switchOptMa.containsMouse ? "#284AE8FF" : "transparent"

                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.leftMargin: 10
                                        spacing: 10

                                        Canvas {
                                            width: 18; height: 18
                                            anchors.verticalCenter: parent.verticalCenter
                                            onPaint: {
                                                let ctx = getContext("2d")
                                                ctx.reset()
                                                ctx.strokeStyle = "#3FE8FF"
                                                ctx.lineWidth = 1.7
                                                ctx.lineCap = "round"
                                                ctx.lineJoin = "round"
                                                ctx.beginPath()
                                                ctx.arc(9, 6.2, 2.8, 0, Math.PI * 2)
                                                ctx.stroke()
                                                ctx.beginPath()
                                                ctx.moveTo(3.5, 15.2)
                                                ctx.quadraticCurveTo(9, 10.6, 14.5, 15.2)
                                                ctx.stroke()
                                            }
                                        }

                                        Text {
                                            text: "Cambiar de usuario"
                                            color: "#EAF3FF"
                                            font.pixelSize: 12
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    MouseArea {
                                        id: switchOptMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.sessionMenuOpen = false
                                            root.panelVisible = false
                                            Quickshell.execDetached([
                                                "bash", "-c",
                                                "qdbus6 org.freedesktop.DisplayManager ${XDG_SEAT_PATH:-/org/freedesktop/DisplayManager/Seat0} org.freedesktop.DisplayManager.Seat.SwitchToGreeter 2>/dev/null || qdbus6 org.kde.ksmserver /KSMServer openSwitchUserDialog 2>/dev/null || loginctl lock-session"
                                            ])
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Marca a la derecha
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "MINATO • CONTROL CENTER"
                    color: "#6BEBFF"
                    font.pixelSize: 10
                    font.letterSpacing: 1.4
                    font.bold: true
                }
            }
        }
    }
}
