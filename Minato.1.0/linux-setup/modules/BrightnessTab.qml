import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "config"
import "components"

Item {
    id: root

    property int brightness: 80
    property int extraDim: 0
    property bool restMode: false
    property bool nightOn: false
    property int kelvin: 4200
    property string activePreset: "custom"

    property int savedBrightness: 80
    property int savedKelvin: 4200
    property bool savedNightOn: false

    Process {
        id: brightSetter
        running: false
    }

    Process {
        id: brightReader
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        running: true
        stdout: SplitParser {
            onRead: (data) => {
                var val = parseInt(data.trim())
                if (!isNaN(val) && val > 0) {
                    root.brightness = val
                    root.savedBrightness = val
                }
            }
        }
    }

    function applyHardwareBrightness(pct) {
        var clamped = Math.max(1, Math.min(100, Math.round(pct)))
        root.brightness = clamped
        brightSetter.command = ["brightnessctl", "set", clamped + "%"]
        brightSetter.running = true
    }

    function applyNightLight(enabled, tempK) {
        root.nightOn = enabled
        root.kelvin = tempK
        var cmd = enabled
            ? "qdbus6 org.kde.KWin /ColorCorrect setEnabled true && qdbus6 org.kde.KWin /ColorCorrect setNightTemperature " + tempK
            : "qdbus6 org.kde.KWin /ColorCorrect setEnabled false"
        brightSetter.command = ["sh", "-c", cmd]
        brightSetter.running = true
    }

    function toggleRestMode() {
        root.restMode = !root.restMode
        if (root.restMode) {
            root.savedBrightness = root.brightness
            root.savedKelvin = root.kelvin
            root.savedNightOn = root.nightOn
            root.activePreset = "night"
            root.applyHardwareBrightness(20)
            root.applyNightLight(true, 3500)
        } else {
            root.activePreset = "custom"
            root.applyHardwareBrightness(root.savedBrightness)
            root.applyNightLight(root.savedNightOn, root.savedKelvin)
        }
    }

    function applyPreset(name) {
        root.activePreset = name
        if (name === "study") {
            root.restMode = false
            root.applyHardwareBrightness(88)
            root.applyNightLight(false, 6000)
        } else if (name === "reading") {
            root.restMode = false
            root.applyHardwareBrightness(56)
            root.applyNightLight(true, 4100)
        } else if (name === "cinema") {
            root.restMode = false
            root.applyHardwareBrightness(42)
            root.applyNightLight(false, 5200)
        } else if (name === "night") {
            root.restMode = true
            root.applyHardwareBrightness(20)
            root.applyNightLight(true, 3200)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        clip: true
        color: "#0E0822"
        border.width: 1
        border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.7)

        Image {
            anchors.fill: parent
            source: "brillo_fondo.jpg"
            fillMode: Image.PreserveAspectCrop
            opacity: 0.42
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.05, 0.03, 0.14, 0.52)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // Presets Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        { id: "study", label: "Estudio", hint: "88% · Neutro" },
                        { id: "reading", label: "Lectura", hint: "56% · Cálido" },
                        { id: "cinema", label: "Cine", hint: "42% · Profundo" },
                        { id: "night", label: "Noche", hint: "20% · Descanso" }
                    ]
                    delegate: GlassPanel {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 44
                        cornerRadius: 12
                        surfaceOpacity: root.activePreset === modelData.id ? 0.85 : 0.65
                        borderAccent: root.activePreset === modelData.id ? Theme.cyan : Theme.violet

                        Column {
                            anchors.centerIn: parent
                            spacing: 1
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.label
                                color: Theme.textPrimary
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.hint
                                color: root.activePreset === modelData.id ? Theme.cyan : Theme.textMuted
                                font.pixelSize: 9.5
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applyPreset(modelData.id)
                        }
                    }
                }
            }

            // Main Controls Row
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                // Left Card: Hardware Brightness + Draggable Slider + Rest Mode
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.72
                    borderAccent: root.restMode ? Theme.violet : Theme.cyan

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("brightness-high"); implicitSize: 20 }
                            Text {
                                text: "Brillo de pantalla"
                                color: Theme.textPrimary
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: root.brightness + "%"
                                color: "#FFD166"
                                font.pixelSize: 22
                                font.bold: true
                            }
                        }

                        // Sleek Draggable Brightness Track
                        Item {
                            Layout.fillWidth: true
                            height: 22
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width; height: 8; radius: 4
                                color: "#2B244A"
                                Rectangle {
                                    width: Math.max(8, parent.width * (root.brightness / 100))
                                    height: parent.height; radius: 4
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: "#B84DFF" }
                                        GradientStop { position: 1.0; color: "#FFD166" }
                                    }
                                }
                            }
                            Rectangle {
                                width: 16; height: 16; radius: 8
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - 16, parent.width * (root.brightness / 100) - 8))
                                color: "#FFFFFF"
                                border.width: 2; border.color: "#FFD166"
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: (m) => { root.activePreset = "custom"; root.applyHardwareBrightness((m.x / width) * 100) }
                                onPositionChanged: (m) => { if (pressed) { root.activePreset = "custom"; root.applyHardwareBrightness((m.x / width) * 100) } }
                            }
                        }

                        // Quick levels
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: [20, 40, 60, 80, 100]
                                delegate: Rectangle {
                                    required property int modelData
                                    Layout.fillWidth: true
                                    height: 28
                                    radius: 8
                                    color: root.brightness === modelData ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.22) : Theme.bgElevated
                                    border.width: 1
                                    border.color: root.brightness === modelData ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.45)
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData + "%"
                                        color: Theme.textPrimary
                                        font.pixelSize: 11
                                        font.bold: root.brightness === modelData
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: { root.activePreset = "custom"; root.applyHardwareBrightness(modelData) }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // Rest Mode Pill Toggle
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text { text: "Modo descanso visual"; color: Theme.textPrimary; font.pixelSize: 12.5; font.bold: true }
                                Text { text: "Baja brillo al 20% y activa tono cálido"; color: Theme.textMuted; font.pixelSize: 10 }
                            }
                            Rectangle {
                                width: 42; height: 22; radius: 11
                                color: root.restMode ? "#B84DFF" : "#2B244A"
                                border.width: 1
                                border.color: root.restMode ? "#00E5FF" : "#554D7A"
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.restMode ? 22 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.toggleRestMode()
                                }
                            }
                        }
                    }
                }

                // Right Card: Night Light + Temperature Slider
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cornerRadius: 18
                    surfaceOpacity: 0.72
                    borderAccent: root.nightOn ? Theme.cyan : Theme.violet

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            IconImage { source: Quickshell.iconPath("redshift-status-on"); implicitSize: 20 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: "Luz nocturna"
                                    color: Theme.textPrimary
                                    font.pixelSize: 14
                                    font.bold: true
                                }
                                Text {
                                    text: root.nightOn ? (root.kelvin + " K · Activa") : "Desactivada"
                                    color: root.nightOn ? Theme.cyan : Theme.textMuted
                                    font.pixelSize: 10.5
                                }
                            }
                            Rectangle {
                                width: 42; height: 22; radius: 11
                                color: root.nightOn ? "#B84DFF" : "#2B244A"
                                border.width: 1
                                border.color: root.nightOn ? "#00E5FF" : "#554D7A"
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.nightOn ? 22 : 3
                                    color: "#FFFFFF"
                                    Behavior on x { NumberAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyNightLight(!root.nightOn, root.kelvin)
                                }
                            }
                        }

                        // Kelvin Warmth Slider (2700K -> 6500K)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "Temperatura de color"; color: Theme.textSecondary; font.pixelSize: 11 }
                                Item { Layout.fillWidth: true }
                                Text { text: root.kelvin + " K"; color: "#FFB347"; font.pixelSize: 11; font.bold: true }
                            }
                            Item {
                                Layout.fillWidth: true
                                height: 20
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 8; radius: 4
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: "#FF9F43" }
                                        GradientStop { position: 0.5; color: "#FFD166" }
                                        GradientStop { position: 1.0; color: "#A8E6FF" }
                                    }
                                }
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - 16, parent.width * ((root.kelvin - 2700) / 3800) - 8))
                                    color: "#FFFFFF"
                                    border.width: 2; border.color: "#00E5FF"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => {
                                        var k = Math.round(2700 + Math.max(0, Math.min(1, m.x / width)) * 3800)
                                        root.applyNightLight(true, k)
                                    }
                                    onPositionChanged: (m) => {
                                        if (pressed) {
                                            var k = Math.round(2700 + Math.max(0, Math.min(1, m.x / width)) * 3800)
                                            root.applyNightLight(true, k)
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: [3200, 4100, 5200, 6500]
                                delegate: Rectangle {
                                    required property int modelData
                                    Layout.fillWidth: true
                                    height: 28
                                    radius: 8
                                    color: root.kelvin === modelData ? Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.28) : Theme.bgElevated
                                    border.width: 1
                                    border.color: root.kelvin === modelData ? Theme.cyan : Qt.rgba(Theme.violet.r, Theme.violet.g, Theme.violet.b, 0.45)
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData + "K"
                                        color: Theme.textPrimary
                                        font.pixelSize: 11
                                        font.bold: root.kelvin === modelData
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.applyNightLight(true, modelData)
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }
    }
}
