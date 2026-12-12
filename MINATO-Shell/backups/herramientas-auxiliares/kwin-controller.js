function appId(w) {
    return w.desktopFileName || w.resourceClass || "";
}

function report(w, event) {
    var app = appId(w);
    if (!app || app === "plasmashell")
        return;

    print("MINATO:", event, "|", app,
          "| MINIMIZED:", w.minimized);
}

print("MINATO: monitor activo");

var windows = workspace.windowList();

for (var i = 0; i < windows.length; i++)
    report(windows[i], "EXISTING");

workspace.windowAdded.connect(function(w) {
    report(w, "OPENED");
});

workspace.windowRemoved.connect(function(w) {
    report(w, "CLOSED");
});

workspace.windowActivated.connect(function(w) {
    if (w)
        report(w, "ACTIVATED");
});
