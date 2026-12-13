import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import QtQuick

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 70
    color: "transparent"

    property string clockText: Qt.formatDateTime(new Date(), "ddd MMM d  hh:mm AP")
    property string cpu: "--"
    property string ram: "--"
    property string temp: "--"
    property string battery: "--"
    property string wifi: "Conectando"
    property string signal: "0"
    property string charging: "Unknown"
    property string volume: "--"

    property var desktopIds: [
        "30f39c82-a2fc-4c7d-8702-d85cbd75acb2",
        "e0288519-8761-4061-b848-900f62fb4933",
        "b62f6f1a-059b-4d4b-8cd7-f0240ec43f81"
    ]
    readonly property var desktopColors: [
        "#00E5FF", "#A78BFA", "#FF4FD8", "#B6FF4A", "#FF9F43"
    ]
    property int currentDesktopNumber: 1

    function desktopColor(number) {
        return desktopColors[Math.max(0, Math.min(4, number - 1))]
    }

    function switchDesktop(index) {
        if (index < 0 || index >= desktopIds.length)
            return

        let id = desktopIds[index]
        Quickshell.execDetached([
            "gdbus", "call", "--session",
            "--dest", "org.kde.KWin",
            "--object-path", "/VirtualDesktopManager",
            "--method", "org.freedesktop.DBus.Properties.Set",
            "org.kde.KWin.VirtualDesktopManager",
            "current", "<'" + id + "'>"
        ])
        currentDesktopNumber = index + 1
    }

    Process {
        id: desktopReader
        command: [
            "gdbus", "call", "--session",
            "--dest", "org.kde.KWin",
            "--object-path", "/VirtualDesktopManager",
            "--method", "org.freedesktop.DBus.Properties.Get",
            "org.kde.KWin.VirtualDesktopManager", "current"
        ]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                let match = this.text.match(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i)
                if (match) {
                    let index = bar.desktopIds.indexOf(match[0])
                    if (index >= 0)
                        bar.currentDesktopNumber = index + 1
                }
            }
        }
    }

    Process {
        id: desktopListReader
        command: [
            "gdbus", "call", "--session",
            "--dest", "org.kde.KWin",
            "--object-path", "/VirtualDesktopManager",
            "--method", "org.freedesktop.DBus.Properties.Get",
            "org.kde.KWin.VirtualDesktopManager", "desktops"
        ]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                let matches = this.text.match(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/ig) || []
                if (matches.length > 0)
                    bar.desktopIds = matches.slice(0, 5)
            }
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            if (!desktopReader.running)
                desktopReader.running = true
            if (!desktopListReader.running)
                desktopListReader.running = true
        }
    }

    readonly property string iconDir:
        "/home/jos_prrls/.local/share/icons/Sours-Full-Color"

    property var launchers: [
        { name: "Visual Studio Code", icon: "vscode", command: ["/usr/share/code/code"], app: "code" },
        { name: "Konsole", icon: "utilities-terminal", command: ["konsole"], app: "konsole" },
        { name: "Spotify", icon: "spotify-client", command: ["spotify"], app: "spotify" },
        { name: "Configuración", icon: "preferences-system", command: ["systemsettings"], app: "systemsettings" },
        { name: "Menu Editor", icon: "kmenuedit", command: ["kmenuedit"], app: "kmenuedit" },
        { name: "Firefox", icon: "/snap/firefox/current/default256.png", command: ["/snap/bin/firefox"], app: "firefox" }
    ]

    function execute(command) {
        Quickshell.execDetached(["bash", "-lc", command])
    }

    function changeBrightness(amount) {
        execute(
            'current=$(qdbus6 org.kde.org_kde_powerdevil /org/kde/ScreenBrightness/display0 org.freedesktop.DBus.Properties.Get org.kde.ScreenBrightness.Display Brightness | tr -d "\\r"); ' +
            'max=$(qdbus6 org.kde.org_kde_powerdevil /org/kde/ScreenBrightness/display0 org.freedesktop.DBus.Properties.Get org.kde.ScreenBrightness.Display MaxBrightness | tr -d "\\r"); ' +
            'next=$((current + (' + amount + '))); ' +
            '((next < 0)) && next=0; ((next > max)) && next=$max; ' +
            'qdbus6 org.kde.org_kde_powerdevil /org/kde/ScreenBrightness/display0 org.kde.ScreenBrightness.Display.SetBrightness "$next" 0'
        )
    }

    readonly property string batteryIcon: {
        let level = Number(battery)
        let prefix = charging === "Charging" ? "-charging" : ""

        if (level <= 10)
            return iconDir + "/status/22/battery-010" + prefix + ".svg"
        if (level <= 30)
            return iconDir + "/status/22/battery-030" + prefix + ".svg"
        if (level <= 40)
            return iconDir + "/status/22/battery-040" + prefix + ".svg"
        if (level <= 50)
            return iconDir + "/status/22/battery-050" + prefix + ".svg"
        if (level <= 60)
            return iconDir + "/status/22/battery-060" + prefix + ".svg"
        if (level <= 90)
            return iconDir + "/status/22/battery-090" + prefix + ".svg"

        return iconDir + "/status/22/battery-full" + prefix + ".svg"
    }

    readonly property string wifiIcon: {
        if (wifi === "Desconectado")
            return iconDir + "/status/22/network-wireless-off.svg"

        let level = Number(signal)

        if (level <= 20)
            return iconDir + "/status/22/network-wireless-connected-20.svg"
        if (level <= 40)
            return iconDir + "/status/22/network-wireless-connected-40.svg"
        if (level <= 60)
            return iconDir + "/status/22/network-wireless-connected-50.svg"
        if (level <= 80)
            return iconDir + "/status/22/network-wireless-connected-75.svg"

        return iconDir + "/status/22/network-wireless-connected-100.svg"
    }

    readonly property string volumeIcon: {
        let level = Number(volume)

        if (volume === "--" || level === 0)
            return iconDir + "/actions/scalable/audio-volume-muted.svg"
        if (level <= 35)
            return iconDir + "/actions/scalable/audio-volume-low.svg"
        if (level <= 70)
            return iconDir + "/actions/scalable/audio-volume-medium.svg"

        return iconDir + "/actions/scalable/audio-volume-high.svg"
    }

    Process {
        id: monitor

        command: [
            "bash",
            Qt.resolvedUrl("./scripts/monitor.sh").toString().replace("file://", "")
        ]

        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                let v = this.text.trim().split("|")

                if (v.length === 8) {
                    bar.cpu = v[0]
                    bar.ram = v[1]
                    bar.temp = v[2]
                    bar.battery = v[3]
                    bar.wifi = v[4]
                    bar.signal = v[5]
                    bar.charging = v[6]
                    bar.volume = v[7]
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true

        onTriggered: {
            if (!monitor.running)
                monitor.running = true
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true

        onTriggered: {
            bar.clockText = Qt.formatDateTime(
                new Date(), "ddd MMM d  hh:mm AP"
            )
        }
    }

    Rectangle {
        id: background

        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: 8
            leftMargin: 16
            rightMargin: 16
        }

        height: 50
        radius: 16
        color: "#D10B0D19"
        border.width: 1
        border.color: "#554C8DCA"

        // Botón Central MINATO
        Rectangle {
            width: 104
            height: 30
            radius: 10
            anchors.centerIn: parent

            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: mainDashboardMouse.containsMouse ? "#705B91D8" : "#493B527F"
                }
                GradientStop {
                    position: 1.0
                    color: mainDashboardMouse.containsMouse ? "#493C70A8" : "#302B3657"
                }
            }

            border.width: 1
            border.color: mainDashboardMouse.containsMouse ? "#A5C9FFFF" : "#657FAEDB"

            Text {
                anchors.centerIn: parent
                text: "MINATO"
                color: "#D8ECFF"
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 2.2
            }

            MouseArea {
                id: mainDashboardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: mainDashboard.buttonEntered()
                onExited: mainDashboard.buttonExited()
            }
        }


        Rectangle {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }

            height: 1
            radius: 1
            color: "#40FFFFFF"
            opacity: 0.45
        }

        // LAUNCHER Y APLICACIONES
        Row {
            id: leftSection

            anchors {
                left: parent.left
                leftMargin: 15
                verticalCenter: parent.verticalCenter
            }

            spacing: 9

            Repeater {
                model: bar.launchers

                delegate: Item {
                    required property var modelData

                    width: 34
                    height: 36

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: mouse.containsMouse ? "#453D5C85" : "transparent"
                        border.width: mouse.containsMouse ? 1 : 0
                        border.color: "#8068CFFF"

                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }

                        Image {
                            anchors.centerIn: parent
                            width: 25
                            height: 25

                            source: modelData.icon.startsWith("/")
                                ? "file://" + modelData.icon
                                : Quickshell.iconPath(modelData.icon)

                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            mipmap: true
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true

                            onClicked: {
                                Quickshell.execDetached([
                                    "/bin/bash",
                                    Qt.resolvedUrl("./scripts/minato-action.sh").toString().replace("file://", ""),
                                    modelData.app,
                                    "toggle",
                                    ...modelData.command
                                ])
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: 1
                height: 25
                color: "#557C82A0"
                anchors.verticalCenter: parent.verticalCenter
            }

            Item {
                id: workspaceButton
                width: bar.desktopIds.length * 30 + Math.max(0, bar.desktopIds.length - 1) * 5
                height: 34
                anchors.verticalCenter: parent.verticalCenter

                Row {
                    id: workspaceRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    Repeater {
                        model: bar.desktopIds.length

                        delegate: Rectangle {
                            required property int index
                            width: 30
                            height: 30
                            radius: 8

                            color: bar.currentDesktopNumber === index + 1
                                ? "#40202A40"
                                : workspaceMouse.containsMouse
                                    ? "#253D5C85" : "transparent"

                            border.width: bar.currentDesktopNumber === index + 1
                                ? 1.5
                                : workspaceMouse.containsMouse ? 1 : 0

                            border.color: bar.desktopColor(index + 1)

                            Text {
                                anchors.centerIn: parent
                                text: (index + 1).toString()
                                color: bar.desktopColor(index + 1)
                                font.pixelSize: 13
                                font.bold: bar.currentDesktopNumber === index + 1
                            }

                            MouseArea {
                                id: workspaceMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                onClicked: bar.switchDesktop(index)

                                onWheel: (wheel) => {
                                    if (wheel.angleDelta.y > 0)
                                        bar.switchDesktop(bar.currentDesktopNumber - 2)
                                    else if (wheel.angleDelta.y < 0)
                                        bar.switchDesktop(bar.currentDesktopNumber)
                                    wheel.accepted = true
                                }
                            }
                        }
                    }
                }
            }
        }

    }
    MainDashboard {
        id: mainDashboard
    }

}
