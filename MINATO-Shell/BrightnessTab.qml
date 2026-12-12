import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root
    implicitWidth: 860
    implicitHeight: 460

    readonly property color cBg: "#0B0617"
    readonly property color cCard: "#52120A26"
    readonly property color cEdge: "#6E4BFF"
    readonly property color cText: "#FFFFFF"
    readonly property color cSub: "#D6CCFF"
    readonly property color cAccent: "#00E5FF"
    readonly property color cPurple: "#B84DFF"
    readonly property color cWarm: "#FFB84D"

    readonly property string panelDir: Quickshell.env("HOME") + "/.config/quickshell/MINATO-Shell/"
    readonly property string bgPath: "file://" + panelDir + "brillo.png"

    property int brightness: 75
    property int savedBrightness: 75
    property int savedKelvin: 4200
    property bool savedNightOn: false
    property bool restMode: false
    property bool nightOn: false
    property int kelvin: 4200
    property bool isDraggingRing: false

    Process {
        id: brightnessReader
        command: ["bash", "-lc", "qdbus6 org.kde.org_kde_powerdevil /org/kde/ScreenBrightness/display0 org.freedesktop.DBus.Properties.Get org.kde.ScreenBrightness.Display Brightness 2>/dev/null | awk '{print int($1/100)}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseInt(text.trim())
                if (!isNaN(v) && !root.isDraggingRing) {
                    root.brightness = v
                }
            }
        }
    }

    Process { id: brightnessSetter; running: false }
    Process { id: nightProc; running: false }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: brightnessReader.running = true
    }

    function setBrightness(val, updateSaved) {
        if (updateSaved === undefined) updateSaved = true
        var clamped = Math.max(1, Math.min(100, Math.round(val)))
        root.brightness = clamped
        if (updateSaved && !root.restMode) {
            root.savedBrightness = clamped
        }
        brightnessSetter.command = [
            "bash", "-lc",
            "qdbus6 org.kde.org_kde_powerdevil /org/kde/ScreenBrightness/display0 org.kde.ScreenBrightness.Display.SetBrightness " + (clamped * 100) + " 0"
        ]
        brightnessSetter.running = true
    }

    function applyNight() {
        if (root.nightOn) {
            nightProc.command = [
                "bash", "-lc",
                "qdbus6 org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.preview " + root.kelvin
            ]
        } else {
            nightProc.command = [
                "bash", "-lc",
                "qdbus6 org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.stopPreview"
            ]
        }
        nightProc.running = true
    }

    function toggleRestMode() {
        root.restMode = !root.restMode
        if (root.restMode) {
            root.savedBrightness = root.brightness
            root.savedKelvin = root.kelvin
            root.savedNightOn = root.nightOn

            root.kelvin = 3500
            root.nightOn = true
            setBrightness(20, false)
            applyNight()
        } else {
            root.kelvin = root.savedKelvin
            root.nightOn = root.savedNightOn
            setBrightness(root.savedBrightness, true)
            applyNight()
        }
    }

    function stepBrightness(delta) {
        root.setBrightness(root.brightness + delta, true)
    }

    component MinatoToggle: Rectangle {
        id: toggle
        property bool checked: false
        property color activeColor: root.cAccent
        signal toggled()
        width: 50
        height: 26
        radius: 13
        color: checked ? activeColor : "#44271F42"
        border.color: checked ? "#FFFFFF" : root.cPurple
        border.width: 1.2
        Behavior on color { ColorAnimation { duration: 180 } }

        Rectangle {
            y: 3
            x: toggle.checked ? parent.width - 23 : 3
            width: 20
            height: 20
            radius: 10
            color: "#FFFFFF"
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: toggle.toggled()
        }
    }

    component MinatoSlider: Item {
        id: slider
        property real value: 0
        property real maxValue: 100
        signal moved(real newValue)

        height: 26

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: "#4424193E"
            border.color: root.cEdge
            border.width: 1
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * Math.max(0, Math.min(1, slider.value / slider.maxValue))
            height: 6
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: root.cWarm }
                GradientStop { position: 0.5; color: root.cPurple }
                GradientStop { position: 1.0; color: root.cAccent }
            }
        }

        Rectangle {
            x: (parent.width * Math.max(0, Math.min(1, slider.value / slider.maxValue))) - 8
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: "#FFFFFF"
            border.color: root.cAccent
            border.width: 2
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: (mouse) => slider.handleInput(mouse.x)
            onPositionChanged: (mouse) => { if (pressed) slider.handleInput(mouse.x) }
            onWheel: (wheel) => {
                var step = slider.maxValue * 0.05
                if (wheel.angleDelta.y > 0) slider.moved(Math.min(slider.maxValue, slider.value + step))
                else if (wheel.angleDelta.y < 0) slider.moved(Math.max(0, slider.value - step))
            }
        }

        function handleInput(x) {
            var p = Math.max(0, Math.min(1, x / width))
            slider.moved(p * slider.maxValue)
        }
    }

    component GlassCard: Rectangle {
        property color glowColor: root.cAccent
        property bool highlighted: false
        radius: 18
        color: root.cCard
        border.color: highlighted ? glowColor : root.cEdge
        border.width: highlighted ? 1.5 : 1.2
        clip: true

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.color: glowColor
            border.width: 1
            opacity: highlighted ? 0.45 : 0.18
        }
    }

    // Fondo con brillo.png detrás de todo el contenido
    Rectangle {
        anchors.fill: parent
        z: -1
        radius: 16
        clip: true
        color: root.cBg
        border.color: root.cEdge
        border.width: 1.2

        Image {
            anchors.fill: parent
            source: root.bgPath
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#26110A21" }
                GradientStop { position: 1.0; color: "#4D0B0617" }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14

            GlassCard {
                id: brightnessCard
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.preferredWidth: 430
                glowColor: root.restMode ? root.cPurple : root.cAccent
                highlighted: true

                WheelHandler {
                    target: brightnessCard
                    onWheel: (event) => {
                        if (event.angleDelta.y > 0) root.stepBrightness(5)
                        else if (event.angleDelta.y < 0) root.stepBrightness(-5)
                        event.accepted = true
                    }
                }

                Rectangle {
                    width: 230
                    height: 230
                    radius: 115
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    color: "transparent"
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.restMode ? "#40B84DFF" : "#4000E5FF" }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 6

                        Text { text: "☀"; font.pixelSize: 34; color: root.cAccent }
                        Text { text: "Brillo de pantalla"; color: root.cText; font.pixelSize: 18; font.bold: true }
                        Text {
                            text: "Ajusta el brillo\nde tu pantalla"
                            color: root.cSub
                            font.pixelSize: 13
                            lineHeight: 1.2
                        }
                    }

                    Item {
                        Layout.preferredWidth: 185
                        Layout.preferredHeight: 185
                        Layout.alignment: Qt.AlignVCenter

                        Canvas {
                            id: ringCanvas
                            anchors.fill: parent
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()
                                var cx = width / 2, cy = height / 2, r = width / 2 - 16
                                var startAngle = -Math.PI / 2
                                var endAngle = startAngle + 2 * Math.PI * (root.brightness / 100)

                                ctx.lineWidth = 14
                                ctx.lineCap = "round"
                                ctx.strokeStyle = "#442E204A"
                                ctx.beginPath()
                                ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                                ctx.stroke()

                                var grad = ctx.createLinearGradient(0, 0, width, height)
                                grad.addColorStop(0, root.cPurple)
                                grad.addColorStop(1, root.cAccent)
                                ctx.strokeStyle = grad
                                ctx.beginPath()
                                ctx.arc(cx, cy, r, startAngle, endAngle)
                                ctx.stroke()

                                var knobX = cx + r * Math.cos(endAngle)
                                var knobY = cy + r * Math.sin(endAngle)
                                ctx.fillStyle = "#FFFFFF"
                                ctx.beginPath()
                                ctx.arc(knobX, knobY, 9, 0, 2 * Math.PI)
                                ctx.fill()
                                ctx.lineWidth = 3
                                ctx.strokeStyle = root.cAccent
                                ctx.stroke()
                            }
                            onWidthChanged: requestPaint()
                            Component.onCompleted: requestPaint()
                            Connections {
                                target: root
                                function onBrightnessChanged() { ringCanvas.requestPaint() }
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "☀"; font.pixelSize: 24; color: root.cAccent }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.brightness + "%"; color: root.cText; font.pixelSize: 28; font.bold: true }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            function updateFromAngle(mx, my) {
                                var dx = mx - width / 2
                                var dy = my - height / 2
                                var angle = Math.atan2(dy, dx) + Math.PI / 2
                                if (angle < 0) angle += 2 * Math.PI
                                root.setBrightness((angle / (2 * Math.PI)) * 100, true)
                            }
                            onPressed: (m) => { root.isDraggingRing = true; updateFromAngle(m.x, m.y) }
                            onPositionChanged: (m) => { if (pressed) updateFromAngle(m.x, m.y) }
                            onReleased: root.isDraggingRing = false
                            onWheel: (wheel) => {
                                if (wheel.angleDelta.y > 0) root.stepBrightness(5)
                                else if (wheel.angleDelta.y < 0) root.stepBrightness(-5)
                                wheel.accepted = true
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.preferredWidth: 390
                spacing: 12

                GlassCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    glowColor: root.cPurple
                    highlighted: root.restMode

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 14

                        Text { text: "🛋"; font.pixelSize: 24; color: root.cPurple }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Modo descanso"; color: root.cText; font.pixelSize: 15; font.bold: true }
                            Text {
                                text: "Baja a 20% y activa tono cálido"
                                color: root.cSub
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MinatoToggle {
                            checked: root.restMode
                            activeColor: root.cPurple
                            onToggled: root.toggleRestMode()
                        }
                    }
                }

                GlassCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    glowColor: root.cAccent
                    highlighted: root.nightOn

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 14

                        Text { text: "🌙"; font.pixelSize: 24; color: root.cAccent }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Luz nocturna"; color: root.cText; font.pixelSize: 15; font.bold: true }
                            Text {
                                text: "Reduce la luz azul por la noche"
                                color: root.cSub
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MinatoToggle {
                            checked: root.nightOn
                            activeColor: root.cAccent
                            onToggled: { root.nightOn = !root.nightOn; root.applyNight() }
                        }
                    }
                }

                GlassCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    glowColor: root.cPurple

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 14

                        Text { text: "🌡"; font.pixelSize: 24; color: root.cAccent }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Text { text: "Temperatura de color"; color: root.cText; font.pixelSize: 15; font.bold: true }
                            MinatoSlider {
                                Layout.fillWidth: true
                                value: (root.kelvin - 3500) / 3000 * 100
                                maxValue: 100
                                onMoved: (val) => {
                                    root.kelvin = Math.round(3500 + (val / 100 * 3000))
                                    if (!root.restMode) root.savedKelvin = root.kelvin
                                    if (root.nightOn) root.applyNight()
                                }
                            }
                        }

                        Text {
                            text: root.kelvin + "K"
                            color: root.cAccent
                            font.pixelSize: 14
                            font.bold: true
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }
                }
            }
        }

        GlassCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 84
            glowColor: root.cAccent
            highlighted: true

            Canvas {
                anchors.fill: parent
                opacity: 0.75
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    var grad = ctx.createLinearGradient(0, 0, width, 0)
                    grad.addColorStop(0.0, "transparent")
                    grad.addColorStop(0.3, root.cPurple)
                    grad.addColorStop(0.7, root.cAccent)
                    grad.addColorStop(1.0, "transparent")

                    ctx.strokeStyle = grad
                    ctx.lineWidth = 2.2
                    ctx.beginPath()
                    ctx.moveTo(0, height * 0.45)
                    ctx.bezierCurveTo(width * 0.3, height * 0.1, width * 0.6, height * 0.85, width, height * 0.35)
                    ctx.stroke()
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                spacing: 16

                Text {
                    text: "🖥"
                    font.pixelSize: 28
                    color: root.cAccent
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    Text { text: "Pantalla principal"; color: root.cText; font.pixelSize: 15; font.bold: true }
                    Text { text: "Brillo actual: " + root.brightness + "%"; color: root.cSub; font.pixelSize: 12 }
                }

                Rectangle {
                    Layout.preferredWidth: 125
                    Layout.preferredHeight: 36
                    Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                    radius: 10
                    color: resetMouse.containsMouse ? "#803D2B63" : "#44251A40"
                    border.color: root.cAccent
                    border.width: 1.2

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "↻"; color: root.cAccent; font.pixelSize: 14; font.bold: true }
                        Text { text: "Restablecer"; color: root.cText; font.pixelSize: 12; font.bold: true }
                    }

                    MouseArea {
                        id: resetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.restMode = false
                            root.setBrightness(75, true)
                        }
                    }
                }
            }
        }
    }
}
