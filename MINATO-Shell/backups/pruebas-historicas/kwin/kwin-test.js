print("MINATO Dock: integración de prueba iniciada");

var windows = workspace.windowList();

print("MINATO Dock: ventanas detectadas: " + windows.length);

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];

    if (w.normalWindow) {
        print(
            "MINATO Dock: " +
            w.caption +
            " | App: " + w.desktopFileName +
            " | Minimizada: " + w.minimized +
            " | Activa: " + w.active
        );
    }
}

workspace.windowAdded.connect(function(w) {
    if (w.normalWindow) {
        print(
            "MINATO Dock: nueva ventana: " +
            w.caption +
            " | App: " + w.desktopFileName
        );
    }
});
