import QtQuick
import "../config"

Rectangle {
    id: root

    property color borderAccent: Theme.cyan
    property real surfaceOpacity: 0.88
    property real borderOpacity: 0.86
    property real borderWidth: 1.5
    property int cornerRadius: Theme.radiusMd

    radius: cornerRadius
    clip: true
    color: Qt.rgba(Theme.bgSurface.r, Theme.bgSurface.g, Theme.bgSurface.b, surfaceOpacity)
    gradient: Gradient {
        GradientStop {
            position: 0.0
            color: Qt.rgba(0.10, 0.06, 0.23, Math.min(0.95, root.surfaceOpacity + 0.01))
        }
        GradientStop {
            position: 1.0
            color: Qt.rgba(0.05, 0.03, 0.14, Math.min(0.97, root.surfaceOpacity + 0.05))
        }
    }
    border.width: borderWidth
    border.color: Qt.rgba(borderAccent.r, borderAccent.g, borderAccent.b, borderOpacity)

    // Subtle inner neon rim for crisp glass depth
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(2, root.cornerRadius - 1)
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(root.borderAccent.r, root.borderAccent.g, root.borderAccent.b, 0.22)
        z: 99
    }
}
