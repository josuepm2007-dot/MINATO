import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "modules"

PanelWindow {
    id: root

    property bool panelVisible: false
    property bool panelPinned: false
    property bool dockAutoHide: false
    property int currentTab: 0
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
    }

    Rectangle {
        id: mainFocus
        anchors.fill: parent
        anchors.margins: 8
        radius: 22
        color: "#FF080514"
        border.width: 1.5
        border.color: "#AA00E5FF"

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
        Keys.onEscapePressed: root.panelVisible = false
        Keys.onLeftPressed: { if (root.currentTab > 0) root.currentTab-- }
        Keys.onRightPressed: { if (root.currentTab < 5) root.currentTab++ }

        MouseArea {
            anchors.fill: parent
            onClicked: mainFocus.forceActiveFocus()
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
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: 21
                color: "#E0100A24"
                border.color: "#99B84DFF"
                border.width: 1.5

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 8

                    Row {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 8
                        IconImage { source: Quickshell.iconPath("user-identity"); implicitSize: 16 }
                        Text { text: Quickshell.env("USER") || "Usuario"; color: "#EAF3FF"; font.pixelSize: 13; font.bold: true }
                    }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 18; Layout.alignment: Qt.AlignVCenter; color: "#555C91C5" }

                    // Botón Cerrar Sesión
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: logoutRow.implicitWidth + 12
                        implicitHeight: 32
                        Rectangle { anchors.fill: parent; radius: 8; color: logoutMa.containsMouse ? "#33FFFFFF" : "transparent" }
                        Row {
                            id: logoutRow
                            anchors.centerIn: parent
                            spacing: 6
                            IconImage { source: Quickshell.iconPath("system-log-out"); implicitSize: 14; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Cerrar sesión"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: logoutMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["qdbus6", "org.kde.Shutdown", "/Shutdown", "logout"]) }
                    }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 18; Layout.alignment: Qt.AlignVCenter; color: "#555C91C5" }

                    // Botón Reiniciar
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: rebootRow.implicitWidth + 12
                        implicitHeight: 32
                        Rectangle { anchors.fill: parent; radius: 8; color: rebootMa.containsMouse ? "#33FFFFFF" : "transparent" }
                        Row {
                            id: rebootRow
                            anchors.centerIn: parent
                            spacing: 6
                            IconImage { source: Quickshell.iconPath("system-reboot"); implicitSize: 14; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Reiniciar"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: rebootMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                    }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 18; Layout.alignment: Qt.AlignVCenter; color: "#555C91C5" }

                    // Botón Bloquear
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: lockRow.implicitWidth + 12
                        implicitHeight: 32
                        Rectangle { anchors.fill: parent; radius: 8; color: lockMa.containsMouse ? "#33FFFFFF" : "transparent" }
                        Row {
                            id: lockRow
                            anchors.centerIn: parent
                            spacing: 6
                            IconImage { source: Quickshell.iconPath("system-lock-screen"); implicitSize: 14; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Bloquear"; color: "#EAF3FF"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: lockMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["loginctl", "lock-session"]) }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "MINATO • CONTROL CENTER"
                        color: "#00E5FF"
                        font.pixelSize: 11
                        font.letterSpacing: 1.5
                        font.bold: true
                    }
                }
            }
        }
    }
}
