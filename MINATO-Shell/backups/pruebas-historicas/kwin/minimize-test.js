var windows = workspace.windowList();

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];

    if (w.desktopFileName === "spotify") {
        print("MINATO ANTES:", w.minimized);
        w.minimized = true;
        print("MINATO DESPUES:", w.minimized);
    }
}
