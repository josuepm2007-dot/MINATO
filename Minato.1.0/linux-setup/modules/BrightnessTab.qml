import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../config"
import "../components"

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

    function applyPreset(name) {
        activePreset = name
        if (name === "study") {
            restMode = false
            applyHardwareBrightness(88)
            applyNightLight(false, 6000)
        } else if (name === "reading") {
            restMode = false
            applyHardwareBrightness(56)
            applyNightLight(true, 4100)
        } else if (name === "cinema") {
            restMode = false
            applyHardwareBrightness(42)
            applyNightLight(false, 5200)
        } else if (name === "night") {
            restMode = true
            applyHardwareBrightness(20)
            applyNightLight(true, 3200)
        }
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
                    { id: "study", label: "Estudio" },
                    { id: "reading", label: "Lectura" },
                    { id: "cinema", label: "Cine" },
                    { id: "night", label: "Noche" }
                ]
                delegate: GlassPanel {
                    required property var modelData
                    Layout.fillWidth: true
                    height: 36
                    cornerRadius: 10
                    borderAccent: root.activePreset === modelData.id ? Theme.cyan : Theme.violet

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: Theme.textPrimary
                        font.pixelSize: 12
                        font.bold: root.activePreset === modelData.id
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.applyPreset(modelData.id)
                    }
                }
            }
        }

        // Quick Brightness Steps + Rest Mode + Night Light
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: root.restMode ? Theme.violet : Theme.cyan

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Text {
                        text: "Brillo: " + root.brightness + "%"
                        color: Theme.textPrimary
                        font.pixelSize: 22
                        font.bold: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [20, 40, 60, 80, 100]
                            delegate: GlassPanel {
                                required property int modelData
                                Layout.fillWidth: true
                                height: 32
                                cornerRadius: 8
                                borderAccent: root.brightness === modelData ? Theme.cyan : Theme.violet
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData + "%"
                                    color: Theme.textPrimary
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activePreset = "custom"
                                        root.applyHardwareBrightness(modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            GlassPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderAccent: root.nightOn ? Theme.cyan : Theme.violet

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8

                    Text {
                        text: root.nightOn ? "Luz nocturna activa (" + root.kelvin + "K)" : "Luz nocturna desactivada"
                        color: Theme.textPrimary
                        font.pixelSize: 15
                        font.bold: true
                    }

                    RowLayout {
                        spacing: 8
                        Repeater {
                            model: [3200, 4100, 5200, 6500]
                            delegate: GlassPanel {
                                required property int modelData
                                width: 64
                                height: 32
                                cornerRadius: 8
                                borderAccent: root.kelvin === modelData ? Theme.cyan : Theme.violet
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData + "K"
                                    color: Theme.textPrimary
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyNightLight(true, modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
