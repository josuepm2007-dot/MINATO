#!/usr/bin/env python3
import json
import os
import re
import shlex
import shutil
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parents[2]
CATALOG_PATH = BASE_DIR / "data" / "applications" / "apps-catalog.json"
APPS_PATH = BASE_DIR / "data" / "applications" / "apps.json"

EXCLUDED_IDS = {
    "apport-kde",
    "im-config",
    "org.kde.bluedevilsendfile",
    "org.kde.bluedevilwizard",
    "org.kde.drkonqi.coredump.gui",
    "org.kde.kdeconnect.nonplasma",
    "org.kfocus.web.howtos",
    "org.kubuntu.web.home",
    "org.kubuntu.restore-desktop-links",
    "kde_wacom_tabletfinder",
}

CATEGORY_RULES = [
    ("Juegos", {"game", "actiongame", "adventuregame", "arcadegame", "boardgame", "cardgame", "emulator", "kidsgame", "logicgame", "roleplaying", "simulation", "sportsgame", "strategygame"}),
    ("Gráficos", {"graphics", "2dgraphics", "3dgraphics", "rastergraphics", "vectorgraphics", "photography", "scanning", "ocr"}),
    ("Multimedia", {"audiovideo", "audio", "video", "music", "player", "recorder", "tv", "mixer", "sequencer", "discburning"}),
    ("Internet", {"network", "webbrowser", "email", "instantmessaging", "chat", "ircclient", "filetransfer", "p2p", "remoteaccess", "telephony", "videoconference"}),
    ("Desarrollo", {"development", "ide", "webdevelopment", "debugger", "revisioncontrol", "building", "database", "guidetools", "translation", "profiling"}),
    ("Oficina", {"office", "wordprocessor", "spreadsheet", "presentation", "pdfviewer", "publishing", "calendar", "contactmanagement", "finance", "projectmanagement"}),
    ("Educación", {"education", "science", "math", "astronomy", "biology", "chemistry", "geology", "languages", "literature", "physics"}),
    ("Sistema", {"system", "settings", "packagemanager", "hardwaresettings", "desktopsettings", "filemanager", "monitor", "terminalemulator", "security", "filesystem", "core"}),
    ("Utilidades", {"utility", "accessibility", "archiving", "calculator", "clock", "compression", "texteditor", "texttools", "filetools", "notes"}),
]

CATEGORY_ORDER = [
    "Internet",
    "Multimedia",
    "Desarrollo",
    "Gráficos",
    "Oficina",
    "Juegos",
    "Utilidades",
    "Sistema",
    "Educación",
    "Otros",
]

BROKEN_TRAILING_FLAGS = {"-qwindowtitle", "--qwindowtitle", "-caption", "--caption", "-qwindowicon", "--qwindowicon"}


def get_search_dirs():
    candidates = [
        Path.home() / ".local/share/applications",
        Path.home() / ".local/share/flatpak/exports/share/applications",
        Path("/var/lib/flatpak/exports/share/applications"),
        Path("/var/lib/snapd/desktop/applications"),
        Path("/usr/local/share/applications"),
        Path("/usr/share/applications"),
    ]
    for d in os.environ.get("XDG_DATA_DIRS", "").split(":"):
        d = d.strip()
        if d:
            candidates.append(Path(d) / "applications")

    seen = set()
    result = []
    for p in candidates:
        if not p.exists():
            continue
        try:
            rp = p.resolve()
        except OSError:
            rp = p
        if rp not in seen:
            seen.add(rp)
            result.append(p)
    return result


def get_locale_keys():
    lang = os.environ.get("LC_MESSAGES") or os.environ.get("LC_ALL") or os.environ.get("LANG") or "es"
    lang = lang.split(".")[0].split("@")[0]
    keys = []
    if lang:
        keys.append(lang)
        if "_" in lang:
            keys.append(lang.split("_")[0])
    if "es" not in keys:
        keys.append("es")
    return keys


def parse_desktop_entry(path: Path):
    entry = {}
    in_section = False
    text = path.read_text(encoding="utf-8", errors="replace")
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1].strip()
            if section == "Desktop Entry":
                in_section = True
                continue
            elif in_section:
                break
            else:
                continue
        if in_section and "=" in line:
            k, v = line.split("=", 1)
            k = k.strip()
            if k not in entry:
                entry[k] = v.strip()
    return entry


def parse_bool(val: str) -> bool:
    return val.strip().lower() in {"1", "true", "yes"}


def try_exec_ok(try_exec: str) -> bool:
    if not try_exec:
        return True
    p = Path(try_exec)
    if p.is_absolute():
        return os.access(p, os.X_OK)
    return shutil.which(try_exec) is not None


def clean_exec(raw_exec: str, app_name: str, desktop_path: Path):
    if not raw_exec:
        return []
    try:
        tokens = shlex.split(raw_exec)
    except ValueError:
        tokens = raw_exec.split()

    cleaned = []
    i = 0
    while i < len(tokens):
        tok = tokens[i]
        if tok == "%c":
            cleaned.append(app_name)
        elif tok == "%k":
            cleaned.append(str(desktop_path))
        elif tok in {"%f", "%F", "%u", "%U", "%i", "%d", "%D", "%n", "%N", "%v", "%m"}:
            if tok == "%i" and cleaned and cleaned[-1] in {"-icon", "--icon", "-qwindowicon", "--qwindowicon"}:
                cleaned.pop()
            if tok == "%c" and cleaned and cleaned[-1] in BROKEN_TRAILING_FLAGS:
                pass
        else:
            new_tok = re.sub(r"%[fFuUdDnNvmik]", "", tok)
            new_tok = new_tok.replace("%c", app_name)
            if new_tok:
                cleaned.append(new_tok)
        i += 1

    while cleaned and cleaned[-1] in BROKEN_TRAILING_FLAGS:
        cleaned.pop()

    return cleaned


def detect_category(raw_categories: str, name: str, exec_cmd: list) -> str:
    cats = {c.strip().lower() for c in raw_categories.split(";") if c.strip()}
    for cat_name, xdg_set in CATEGORY_RULES:
        if cats & xdg_set:
            return cat_name

    hint = (name + " " + " ".join(exec_cmd)).lower()
    if any(k in hint for k in ["firefox", "chrome", "chromium", "brave", "vivaldi", "opera", "edge", "whatsapp", "telegram", "discord", "slack", "zoom", "teams", "thunderbird", "mail", "remmina", "qbittorrent", "transmission", "filezilla"]):
        return "Internet"
    if any(k in hint for k in ["spotify", "vlc", "mpv", "elisa", "haruna", "obs", "kdenlive", "audacity", "rhythmbox", "audio", "video", "music"]):
        return "Multimedia"
    if any(k in hint for k in ["gimp", "krita", "inkscape", "blender", "darktable", "gwenview", "spectacle", "shotwell", "photo", "image"]):
        return "Gráficos"
    if any(k in hint for k in ["code", "vscode", "git", "python", "studio", "vim", "nvim", "postman", "dbeaver", "jetbrains", "intellij", "pycharm", "godot"]):
        return "Desarrollo"
    if any(k in hint for k in ["steam", "lutris", "heroic", "bottles", "minecraft", "proton", "game"]):
        return "Juegos"
    if any(k in hint for k in ["libreoffice", "onlyoffice", "wps", "okular", "obsidian", "joplin", "calibre", "pdf", "writer", "calc"]):
        return "Oficina"
    if any(k in hint for k in ["keepass", "ark", "kcalc", "emojier", "kcharselect"]):
        return "Utilidades"
    if any(k in hint for k in ["terminal", "konsole", "xterm", "settings", "dolphin", "htop", "btop", "virtualbox", "timeshift", "stacer", "discover", "synaptic"]):
        return "Sistema"
    return "Otros"


def detect_source(path: Path, exec_cmd: list) -> str:
    s = str(path)
    cmd_s = " ".join(exec_cmd)
    if "/snap" in s or "/snap/" in cmd_s:
        return "Snap"
    if "flatpak" in s or (exec_cmd and exec_cmd[0] == "flatpak"):
        return "Flatpak"
    if str(Path.home()) in s:
        return "Local"
    return "Sistema"


def build_catalog():
    locale_keys = get_locale_keys()
    seen_desktop_ids = set()
    apps_by_key = {}

    for directory in get_search_dirs():
        for root_dir, _, files in os.walk(directory, followlinks=True):
            for fname in sorted(files):
                if not fname.endswith(".desktop"):
                    continue
                file_path = Path(root_dir) / fname
                try:
                    rel = file_path.relative_to(directory)
                    desktop_id = "-".join(rel.parts)
                except ValueError:
                    desktop_id = fname

                if desktop_id in seen_desktop_ids:
                    continue
                seen_desktop_ids.add(desktop_id)

                try:
                    entry = parse_desktop_entry(file_path)
                except Exception:
                    continue

                if entry.get("Type") != "Application":
                    continue
                if parse_bool(entry.get("NoDisplay", "")) or parse_bool(entry.get("Hidden", "")):
                    continue
                if file_path.stem in EXCLUDED_IDS:
                    continue
                if not try_exec_ok(entry.get("TryExec", "")):
                    continue

                not_show = {x.strip().lower() for x in entry.get("NotShowIn", "").split(";") if x.strip()}
                if "kde" in not_show:
                    continue

                only_show = {x.strip().lower() for x in entry.get("OnlyShowIn", "").split(";") if x.strip()}
                if only_show and not any("kde" in x for x in only_show):
                    continue

                en_name = entry.get("Name", file_path.stem).strip()
                loc_name = en_name
                for lk in locale_keys:
                    candidate = entry.get(f"Name[{lk}]", "").strip()
                    if candidate:
                        loc_name = candidate
                        break

                icon = entry.get("Icon", "application-x-executable").strip() or "application-x-executable"
                is_terminal = parse_bool(entry.get("Terminal", ""))
                command = clean_exec(entry.get("Exec", ""), loc_name, file_path)
                if not command:
                    continue

                if is_terminal and Path(command[0]).name not in {"konsole", "xterm", "uxterm", "alacritty", "kitty"}:
                    launch_cmd = ["konsole", "-e", *command]
                else:
                    launch_cmd = command

                raw_cats = entry.get("Categories", "")
                category = detect_category(raw_cats, loc_name, command)
                source = detect_source(file_path, command)
                wm_class = entry.get("StartupWMClass", "").strip()
                generic_name = ""
                for lk in locale_keys:
                    g = entry.get(f"GenericName[{lk}]", "").strip()
                    if g:
                        generic_name = g
                        break
                if not generic_name:
                    generic_name = entry.get("GenericName", "").strip()

                keywords = " ".join(filter(None, [
                    en_name if en_name.casefold() != loc_name.casefold() else "",
                    generic_name,
                    entry.get("Keywords", "").replace(";", " "),
                    entry.get("Keywords[es]", "").replace(";", " "),
                    file_path.stem,
                    source,
                ])).strip()

                dedupe_key = (loc_name.casefold(), str(file_path))
                if dedupe_key in apps_by_key:
                    continue

                apps_by_key[dedupe_key] = {
                    "name": loc_name,
                    "originalName": en_name,
                    "icon": icon,
                    "command": launch_cmd,
                    "desktopFile": str(file_path),
                    "wmClass": wm_class,
                    "terminal": is_terminal,
                    "category": category,
                    "source": source,
                    "keywords": keywords,
                }

    order_map = {c: idx for idx, c in enumerate(CATEGORY_ORDER)}
    catalog = sorted(
        apps_by_key.values(),
        key=lambda a: (order_map.get(a["category"], 99), a["name"].casefold())
    )
    return catalog


def sanitize_pinned_apps(catalog):
    if not APPS_PATH.exists():
        return
    try:
        pinned = json.loads(APPS_PATH.read_text(encoding="utf-8"))
        if not isinstance(pinned, list):
            return
    except Exception:
        return

    by_name = {a["name"].casefold(): a for a in catalog}
    by_en_name = {a["originalName"].casefold(): a for a in catalog}
    changed = False

    for app in pinned:
        cmd = app.get("command")
        if isinstance(cmd, list) and cmd and cmd[-1] in BROKEN_TRAILING_FLAGS:
            while cmd and cmd[-1] in BROKEN_TRAILING_FLAGS:
                cmd.pop()
            changed = True

        if not app.get("desktopFile"):
            key = str(app.get("name", "")).casefold()
            match = by_name.get(key) or by_en_name.get(key)
            if not match and isinstance(cmd, list) and cmd:
                base = Path(cmd[0]).name.casefold()
                for c_app in catalog:
                    if c_app["command"] and Path(c_app["command"][0]).name.casefold() == base:
                        match = c_app
                        break
            if match:
                app["desktopFile"] = match["desktopFile"]
                if match.get("wmClass"):
                    app["wmClass"] = match["wmClass"]
                if isinstance(cmd, list) and cmd and cmd[-1] in BROKEN_TRAILING_FLAGS:
                    app["command"] = match["command"]
                changed = True

    if changed:
        APPS_PATH.write_text(json.dumps(pinned, ensure_ascii=False, indent=2), encoding="utf-8")


def main():
    catalog = build_catalog()
    CATALOG_PATH.parent.mkdir(parents=True, exist_ok=True)
    new_content = json.dumps(catalog, ensure_ascii=False, indent=2)
    if not CATALOG_PATH.exists() or CATALOG_PATH.read_text(encoding="utf-8") != new_content:
        CATALOG_PATH.write_text(new_content, encoding="utf-8")
        print("Catálogo actualizado.")
    else:
        print("Sin cambios en el catálogo.")

    sanitize_pinned_apps(catalog)

    counts = {}
    for app in catalog:
        counts[app["category"]] = counts.get(app["category"], 0) + 1
    print(f"Total: {len(catalog)} aplicaciones")
    for cat in CATEGORY_ORDER:
        if cat in counts:
            print(f"  - {cat}: {counts[cat]}")


if __name__ == "__main__":
    main()
