#!/bin/bash

APP_NAME="$1"
shift

[ "$1" = "toggle" ] && shift
CMD=("$@")

case "$APP_NAME" in
    code)
        CLASSES='["code","visual studio code"]'
        ;;
    konsole)
        CLASSES='["org.kde.konsole","konsole"]'
        ;;
    spotify)
        CLASSES='["spotify"]'
        ;;
    systemsettings)
        CLASSES='["systemsettings","org.kde.systemsettings"]'
        ;;
    kmenuedit)
        CLASSES='["kmenuedit","org.kde.kmenuedit"]'
        ;;
    firefox)
        CLASSES='["firefox_firefox","firefox"]'
        ;;
    kate)
        CLASSES='["kate","org.kde.kate","org.kde.kate.desktop"]'
        ;;
    *)
        exit 1
        ;;
esac

TOKEN="MINATO_ACTION_${BASHPID}_${RANDOM}"
SCRIPT_NAME="minato-action-${BASHPID}-${RANDOM}"
SCRIPT_FILE="/tmp/${SCRIPT_NAME}.js"

cat > "$SCRIPT_FILE" <<JS
var token = "$TOKEN";
var classes = $CLASSES;
var windows = workspace.stackingOrder;
var matches = [];

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];
    var cls = String(w.resourceClass || "").toLowerCase();
    var desktop = String(w.desktopFileName || "").toLowerCase();
    var title = String(w.caption || "").trim();

    if (title.length > 0 &&
        (classes.indexOf(cls) >= 0 || classes.indexOf(desktop) >= 0)) {
        matches.push(w);
    }
}

var currentDesktop = workspace.currentDesktop;
var currentWindows = [];

for (var i = 0; i < matches.length; i++) {
    var w = matches[i];
    var desktops = w.desktops || [];

    if (w.onAllDesktops || desktops.indexOf(currentDesktop) !== -1)
        currentWindows.push(w);
}

var active = null;

for (var i = currentWindows.length - 1; i >= 0; i--) {
    if (currentWindows[i].active) {
        active = currentWindows[i];
        break;
    }
}

if (active) {
    active.minimized = true;
    print(token + ":MINIMIZED");
} else if (currentWindows.length > 0) {
    var target = null;

    for (var i = currentWindows.length - 1; i >= 0; i--) {
        if (!currentWindows[i].minimized) {
            target = currentWindows[i];
            break;
        }
    }

    if (!target)
        target = currentWindows[currentWindows.length - 1];

    target.minimized = false;
    workspace.activeWindow = target;
    print(token + ":RESTORED");
} else {
    print(token + ":NOT_FOUND");
}
JS

# Cargar y ejecutar el script temporal
SCRIPT_ID=$(qdbus6 org.kde.KWin /Scripting \
    org.kde.kwin.Scripting.loadScript "$SCRIPT_FILE" "$SCRIPT_NAME" 2>/dev/null)

if [[ "$SCRIPT_ID" =~ ^[0-9]+$ ]]; then
    qdbus6 org.kde.KWin "/Scripting/Script${SCRIPT_ID}" \
        org.kde.kwin.Script.run >/dev/null 2>&1

    sleep 0.05

    RESULT=$(journalctl --user -b -o cat --no-pager \
        | grep -F "$TOKEN:" | tail -1)

    qdbus6 org.kde.KWin /Scripting \
        org.kde.kwin.Scripting.unloadScript "$SCRIPT_ID" >/dev/null 2>&1

    rm -f "$SCRIPT_FILE"

    if [[ "$RESULT" == *":MINIMIZED" || "$RESULT" == *":RESTORED" ]]; then
        exit 0
    elif [[ "$RESULT" == *":NOT_FOUND" ]]; then
        setsid "${CMD[@]}" >/dev/null 2>&1 < /dev/null &
        exit 0
    fi
fi

rm -f "$SCRIPT_FILE"
exit 1
