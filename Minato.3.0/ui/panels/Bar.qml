import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 72
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    property bool barVisible: true

    property var desktopIds: [
        "30f39c82-a2fc-4c7d-8702-d85cbd75acb2",
        "e0288519-8761-4061-b848-900f62fb4933",
        "b62f6f1a-059b-4d4b-8cd7-f0240ec43f81"
    ]
    readonly property var desktopColors: [
        "#4AE8FF", "#B84DFF", "#FF4FD8", "#39FF9C", "#FF9F43"
    ]
    property int currentDesktopNumber: 1

    readonly property bool shouldStayVisible:
        barHover.hovered || topTriggerHover.hovered || mainDashboard.panelVisible || mainDashboard.hoveringPanel

    onShouldStayVisibleChanged: {
        if (shouldStayVisible) {
            hideBarTimer.stop()
            bar.barVisible = true
        } else {
            hideBarTimer.restart()
        }
    }

    Timer {
        id: hideBarTimer
        interval: 320
        repeat: false
        running: true
        onTriggered: {
            if (!bar.shouldStayVisible)
                bar.barVisible = false
        }
    }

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

    property var launchers: [
        { name: "Visual Studio Code", icon: "vscode", command: ["/usr/share/code/code"], app: "code" },
        { name: "Konsole", icon: "utilities-terminal", command: ["konsole"], app: "konsole" },
        { name: "Spotify", icon: "spotify-client", command: ["spotify"], app: "spotify" },
        { name: "Configuración", icon: "preferences-system", command: ["systemsettings"], app: "systemsettings" },
        { name: "Menu Editor", icon: "kmenuedit", command: ["kmenuedit"], app: "kmenuedit" },
        { name: "Firefox", icon: "/snap/firefox/current/default256.png", command: ["/snap/bin/firefox"], app: "firefox" }
    ]

    // Zona sensible superior (5px) para mostrar la barra al acercar el cursor
    Rectangle {
        id: topTriggerZone
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 5
        color: "transparent"

        HoverHandler {
            id: topTriggerHover
            onHoveredChanged: {
                if (hovered) {
                    bar.barVisible = true
                    hideBarTimer.stop()
                }
            }
        }
    }

    mask: Region {
        item: bar.barVisible ? background : topTriggerZone
    }

    Item {
        id: background
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: bar.barVisible ? 8 : -72
            leftMargin: 16
            rightMargin: 16
        }
        height: 52

        Behavior on anchors.topMargin {
            NumberAnimation { duration: 175; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            id: barHover
        }

        Rectangle {
            anchors.fill: parent
            radius: 17
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#E6171C2B" }
                GradientStop { position: 1.0; color: "#EE0E121E" }
            }

            Canvas {
                id: barBorderCanvas
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    let ctx = getContext("2d")
                    ctx.reset()
                    let w = width, h = height, r = 17
                    if (w <= 4 || h <= 4) return

                    let grad = ctx.createLinearGradient(0, 0, w, 0)
                    grad.addColorStop(0.0, "#B03FE8FF")
                    grad.addColorStop(0.5, "#667A6BFF")
                    grad.addColorStop(1.0, "#B0D24DFF")

                    ctx.strokeStyle = grad
                    ctx.lineWidth = 1.5
                    ctx.beginPath()
                    ctx.roundedRect(1, 1, w - 2, h - 2, r, r)
                    ctx.stroke()

                    let topGlow = ctx.createLinearGradient(0, 0, w, 0)
                    topGlow.addColorStop(0.0, "rgba(63,232,255,0)")
                    topGlow.addColorStop(0.25, "rgba(104,217,255,0.22)")
                    topGlow.addColorStop(0.75, "rgba(210,77,255,0.22)")
                    topGlow.addColorStop(1.0, "rgba(210,77,255,0)")
                    ctx.strokeStyle = topGlow
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(24, 2.5)
                    ctx.lineTo(w - 24, 2.5)
                    ctx.stroke()
                }
            }
        }

        // Izquierda: Launchers + Escritorios
        Row {
            id: leftSection
            anchors {
                left: parent.left
                leftMargin: 12
                verticalCenter: parent.verticalCenter
            }
            spacing: 7

            Repeater {
                model: bar.launchers
                delegate: Item {
                    required property var modelData
                    width: 34
                    height: 34
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: mouse.containsMouse ? "#45293A5C" : "#2D202840" }
                            GradientStop { position: 1.0; color: mouse.containsMouse ? "#381B253D" : "#24151B2C" }
                        }
                        border.width: 1
                        border.color: mouse.containsMouse ? "#B04AE8FF" : "#346B7CA8"

                        Image {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            source: modelData.icon.startsWith("/")
                                ? "file://" + modelData.icon
                                : Quickshell.iconPath(modelData.icon)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            mipmap: true
                        }

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: -4
                            width: mouse.containsMouse ? 12 : 0
                            height: 2.5
                            radius: 1.5
                            color: "#4AE8FF"
                            Behavior on width { NumberAnimation { duration: 110 } }
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached([
                                    "/bin/bash",
                                    Qt.resolvedUrl("../../services/desktop/minato-action.sh").toString().replace("file://", ""),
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
                height: 26
                color: "#387890B8"
                anchors.verticalCenter: parent.verticalCenter
            }

            Item {
                id: workspaceButton
                width: bar.desktopIds.length * 30 + Math.max(0, bar.desktopIds.length - 1) * 5
                height: 32
                anchors.verticalCenter: parent.verticalCenter

                Row {
                    id: workspaceRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    Repeater {
                        model: bar.desktopIds.length
                        delegate: Rectangle {
                            required property int index
                            property bool isCurrent: bar.currentDesktopNumber === index + 1
                            width: 30
                            height: 30
                            radius: 9

                            color: isCurrent
                                ? "#3321304C"
                                : (workspaceMouse.containsMouse ? "#25293A5C" : "#1C1A2236")

                            border.width: isCurrent ? 1.5 : 1
                            border.color: isCurrent
                                ? bar.desktopColor(index + 1)
                                : (workspaceMouse.containsMouse ? bar.desktopColor(index + 1) : "#346B7CA8")

                            Text {
                                anchors.centerIn: parent
                                text: (index + 1).toString()
                                color: isCurrent ? bar.desktopColor(index + 1) : "#9BA8C7"
                                font.pixelSize: 12
                                font.bold: isCurrent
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

        // Centro: Botón MINATO
        Rectangle {
            id: minatoCenterBtn
            width: 118
            height: 34
            radius: 17
            anchors.centerIn: parent

            gradient: Gradient {
                GradientStop { position: 0.0; color: mainDashboardMouse.containsMouse || mainDashboard.panelVisible ? "#444AE8FF" : "#30232C46" }
                GradientStop { position: 1.0; color: mainDashboardMouse.containsMouse || mainDashboard.panelVisible ? "#35B84DFF" : "#24192036" }
            }

            border.width: 1.5
            border.color: mainDashboardMouse.containsMouse || mainDashboard.panelVisible ? "#6BEBFF" : "#886D8CFF"

            Row {
                anchors.centerIn: parent
                spacing: 7

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: mainDashboard.panelVisible ? "#39FF9C" : "#4AE8FF"
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "MINATO"
                    color: "#EAF5FF"
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 2.0
                }
            }

            MouseArea {
                id: mainDashboardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: mainDashboard.buttonEntered()
                onExited: mainDashboard.buttonExited()
                onClicked: {
                    mainDashboard.currentTab = 0
                    mainDashboard.panelVisible = !mainDashboard.panelVisible
                }
            }
        }
    }

    MainDashboard {
        id: mainDashboard
    }
}
