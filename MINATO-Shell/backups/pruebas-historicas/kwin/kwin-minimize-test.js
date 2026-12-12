var windows = workspace.windowList();
var found = false;

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];

    if (w.desktopFileName.toLowerCase().indexOf("spotify") !== -1) {
        w.minimized = true;
        found = true;

        print("MINATO Dock: Spotify minimizado correctamente");
        break;
    }
}

if (!found) {
    print("MINATO Dock: no se encontró Spotify");
}
