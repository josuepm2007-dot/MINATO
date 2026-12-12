import QtQuick
import "../config"

Rectangle {
    id: root

    property color borderAccent: Theme.cyan
    property real surfaceOpacity: 0.72
    property int cornerRadius: Theme.radiusMd

    radius: cornerRadius
    color: Qt.rgba(Theme.bgSurface.r, Theme.bgSurface.g, Theme.bgSurface.b, surfaceOpacity)
    border.width: 1
    border.color: Qt.rgba(borderAccent.r, borderAccent.g, borderAccent.b, 0.75)
}
