var windows = workspace.windowList();

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];

    if (w.desktopFileName === "spotify") {
        w.minimized = false;
        workspace.activeWindow = w;
        w.setMaximize(true, true);

        print("MINATO: Spotify restaurado y maximizado");
        break;
    }
}
