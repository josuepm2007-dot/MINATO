var windows = workspace.windowList();
var found = false;

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];

    if (w.desktopFileName.toLowerCase().indexOf("spotify") !== -1) {
        found = true;

        w.minimized = false;
        workspace.activeWindow = w;
        w.setMaximize(true, true);

        print("MINATO Dock: Spotify restaurado y maximizado");
        break;
    }
}

if (!found) {
    print("MINATO Dock: no se encontró Spotify");
}
