import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: root

    property bool panelVisible: false
    property bool panelPinned: false
    property int currentTab: 0
    property bool hoveringButton: false
    property bool hoveringPanel: false

    anchors { top: true; left: true }
    margins { top: 3; left: (screen.width - implicitWidth) / 2 }

    implicitWidth: 880
    implicitHeight: 620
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
        color: "#EE0A0F1A"
        border.width: 1
        border.color: "#665D8FE8"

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
            anchors.margins: 10
            spacing: 10

            // --- BARRA SUPERIOR ---
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 60
                radius: 16
                color: "transparent"
                border.color: "#555C91C5"
                border.width: 1

                Row {
                    id: tabsRow
                    anchors.fill: parent
                    anchors.margins: 8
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
                            color: root.currentTab === index ? "#514A6EAA" : "transparent"
                            border.color: root.currentTab === index ? "#7779AFFF" : "transparent"
                            border.width: 1

                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                IconImage {
                                    source: Quickshell.iconPath(modelData.icon)
                                    implicitSize: 18
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                                Text {
                                    text: modelData.name
                                    color: root.currentTab === index ? "#EAF3FF" : "#7188A8"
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
                    dashboardPinned: root.panelPinned
                    onDashboardPinnedToggled: (pinned) => {
                        root.panelPinned = pinned
                        if (!pinned && !root.hoveringPanel && !root.hoveringButton)
                            root.scheduleHide()
                    }
                }
            }

            // --- BARRA INFERIOR ---
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                radius: 23
                color: "#80120E26"
                border.color: "#B84DFF"
                border.width: 1.2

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
