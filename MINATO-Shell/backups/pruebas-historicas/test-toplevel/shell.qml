import Quickshell
import Quickshell.Wayland
import QtQuick

ShellRoot {
    PanelWindow {
        visible: false
        implicitWidth: 1
        implicitHeight: 1

        Timer {
            interval: 2000
            running: true
            repeat: true

            onTriggered: {
                console.log(
                    "MINATO: ventanas detectadas:",
                    ToplevelManager.toplevels.values.length
                )

                for (let w of ToplevelManager.toplevels.values) {
                    console.log(
                        "VENTANA:",
                        w.appId,
                        "|",
                        w.title,
                        "| Minimizada:",
                        w.minimized
                    )
                }
            }
        }
    }
}
