#!/usr/bin/env bash

DESKTOP_FILE=""
WM_CLASS=""
IS_TERMINAL="0"

while [ "$#" -gt 0 ]; do
    case "$1" in
        --desktop)
            DESKTOP_FILE="${2:-}"
            shift 2
            ;;
        --wmclass)
            WM_CLASS="${2:-}"
            shift 2
            ;;
        --terminal)
            IS_TERMINAL="${2:-0}"
            shift 2
            ;;
        *)
            break
            ;;
    esac
done

APP_NAME="${1:-}"
shift || true
[ "${1:-}" = "toggle" ] && shift || true
CMD=("$@")

launch_app() {
    if [ "$IS_TERMINAL" = "1" ] && [ "${#CMD[@]}" -gt 0 ]; then
        local first_bin
        first_bin="$(basename "${CMD[0]}")"
        case "$first_bin" in
            konsole|xterm|uxterm|alacritty|kitty)
                setsid "${CMD[@]}" >/dev/null 2>&1 < /dev/null &
                ;;
            *)
                setsid konsole -e "${CMD[@]}" >/dev/null 2>&1 < /dev/null &
                ;;
        esac
        exit 0
    fi

    if [ -n "$DESKTOP_FILE" ] && [ -f "$DESKTOP_FILE" ]; then
        if command -v gio >/dev/null 2>&1; then
            setsid gio launch "$DESKTOP_FILE" >/dev/null 2>&1 < /dev/null &
            exit 0
        elif command -v kioclient >/dev/null 2>&1; then
            setsid kioclient exec "$DESKTOP_FILE" >/dev/null 2>&1 < /dev/null &
            exit 0
        fi
    fi

    if [ "${#CMD[@]}" -gt 0 ]; then
        local EXPANDED_CMD=()
        local arg
        for arg in "${CMD[@]}"; do
            arg="${arg//\$DISPLAY/${DISPLAY:-}}"
            arg="${arg//\$XAUTHORITY/${XAUTHORITY:-}}"
            arg="${arg//\$HOME/${HOME:-}}"
            EXPANDED_CMD+=("$arg")
        done
        setsid "${EXPANDED_CMD[@]}" >/dev/null 2>&1 < /dev/null &
        exit 0
    fi

    exit 1
}

# Detectar ejecutable real saltando wrappers (env, pkexec, flatpak, etc.)
REAL_BIN=""
for tok in "${CMD[@]}"; do
    base="$(basename "$tok")"
    case "$base" in
        env|pkexec|lxqt-sudo|sudo|kdesudo|gio|launch|setsid|bash|sh|konsole|-e)
            continue
            ;;
        *=*)
            continue
            ;;
        *)
            REAL_BIN="$base"
            break
            ;;
    esac
done

# Construir clases candidatas para toggle en KWin
add_class() {
    local c="${1,,}"
    [ -z "$c" ] && return
    c="${c%.desktop}"
    [ -z "$c" ] && return
    for existing in "${CLASS_LIST[@]}"; do
        [ "$existing" = "$c" ] && return
    done
    CLASS_LIST+=("$c")
}

CLASS_LIST=()
add_class "$WM_CLASS"
add_class "$APP_NAME"
add_class "$REAL_BIN"

if [ -n "$DESKTOP_FILE" ]; then
    DF_STEM="$(basename "$DESKTOP_FILE" .desktop)"
    add_class "$DF_STEM"
    add_class "${DF_STEM#org.kde.}"
    add_class "${DF_STEM#org.gnome.}"
fi

case "${APP_NAME,,}:${REAL_BIN,,}:${DF_STEM,,}" in
    *code*)
        add_class "code"
        add_class "visual studio code"
        ;;
    *firefox*)
        add_class "firefox"
        add_class "firefox_firefox"
        ;;
    *konsole*)
        add_class "konsole"
        add_class "org.kde.konsole"
        ;;
    *spotify*)
        add_class "spotify"
        ;;
    *systemsettings*)
        add_class "systemsettings"
        add_class "org.kde.systemsettings"
        ;;
    *kmenuedit*)
        add_class "kmenuedit"
        add_class "org.kde.kmenuedit"
        ;;
    *kate*)
        add_class "kate"
        add_class "org.kde.kate"
        ;;
    *thunderbird*)
        add_class "thunderbird"
        add_class "thunderbird_thunderbird"
        ;;
    *steam*)
        add_class "steam"
        ;;
    *dolphin*)
        add_class "dolphin"
        add_class "org.kde.dolphin"
        ;;
esac

CLASSES_JSON="["
for idx in "${!CLASS_LIST[@]}"; do
    esc="${CLASS_LIST[$idx]//\\/\\\\}"
    esc="${esc//\"/\\\"}"
    [ "$idx" -gt 0 ] && CLASSES_JSON+=","
    CLASSES_JSON+="\"$esc\""
done
CLASSES_JSON+="]"

if command -v qdbus6 >/dev/null 2>&1 && [ "${#CLASS_LIST[@]}" -gt 0 ]; then
    TOKEN="MINATO_ACTION_${BASHPID}_${RANDOM}"
    SCRIPT_NAME="minato-action-${BASHPID}-${RANDOM}"
    SCRIPT_FILE="/tmp/${SCRIPT_NAME}.js"

    cat > "$SCRIPT_FILE" <<JS
var token = "$TOKEN";
var classes = $CLASSES_JSON;
var windows = workspace.stackingOrder;
var matches = [];

for (var i = 0; i < windows.length; i++) {
    var w = windows[i];
    var cls = String(w.resourceClass || "").toLowerCase().replace(/\\.desktop$/, "");
    var desktop = String(w.desktopFileName || "").toLowerCase().replace(/\\.desktop$/, "");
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

    SCRIPT_ID=$(qdbus6 org.kde.KWin /Scripting \
        org.kde.kwin.Scripting.loadScript "$SCRIPT_FILE" "$SCRIPT_NAME" 2>/dev/null)

    if [[ "$SCRIPT_ID" =~ ^[0-9]+$ ]]; then
        qdbus6 org.kde.KWin "/Scripting/Script${SCRIPT_ID}" \
            org.kde.kwin.Script.run >/dev/null 2>&1

        RESULT=""
        for _ in 1 2 3 4 5 6; do
            sleep 0.03
            RESULT=$(journalctl --user -b -o cat --no-pager -n 60 2>/dev/null \
                | grep -F "$TOKEN:" | tail -1)
            [ -n "$RESULT" ] && break
        done

        qdbus6 org.kde.KWin /Scripting \
            org.kde.kwin.Scripting.unloadScript "$SCRIPT_ID" >/dev/null 2>&1

        rm -f "$SCRIPT_FILE"

        if [[ "$RESULT" == *":MINIMIZED" || "$RESULT" == *":RESTORED" ]]; then
            exit 0
        fi
    else
        rm -f "$SCRIPT_FILE"
    fi
fi

# Si no había ventana activa o KWin no respondió, siempre abrir la aplicación
launch_app
