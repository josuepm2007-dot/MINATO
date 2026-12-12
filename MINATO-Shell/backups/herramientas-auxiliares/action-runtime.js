var windows = workspace.windowList();
var target = "firefox".toLowerCase();
var action = "toggle";
var found = [];

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];
    var ids = ((w.desktopFileName || "") + " " +
               (w.resourceClass || "") + " " +
               (w.resourceName || "")).toLowerCase();

    if (ids.indexOf(target) >= 0)
        found.push(w);
}

print("MINATO_RESULT_568248:" + found.length);

if (action === "toggle" && found.length > 0) {
    var w = found[0];

    if (!w.minimized) {
        w.minimized = true;
    } else {
        w.minimized = false;
        workspace.activeWindow = w;
        w.setMaximize(true, true);
    }
}
