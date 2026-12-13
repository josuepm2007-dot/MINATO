import configparser
import json
import shlex
from pathlib import Path

dirs = [
    Path("/usr/share/applications"),
    Path.home() / ".local/share/applications",
    Path("/var/lib/snapd/desktop/applications")
]

excluded = {
    "apport-kde",
    "im-config",
    "org.kde.bluedevilsendfile",
    "org.kde.bluedevilwizard",
    "org.kde.drkonqi.coredump.gui",
    "org.kde.kdeconnect.nonplasma",
    "org.kfocus.web.howtos",
    "org.kubuntu.web.home",
    "org.kubuntu.restore-desktop-links",
    "kde_wacom_tabletfinder"
}

apps = {}

for directory in dirs:
    if not directory.exists():
        continue

    for file in directory.rglob("*.desktop"):
        try:
            parser = configparser.ConfigParser(
                interpolation=None,
                strict=False
            )
            parser.read(file, encoding="utf-8")
            entry = parser["Desktop Entry"]

            if entry.get("Type") != "Application":
                continue
            if entry.getboolean("NoDisplay", fallback=False):
                continue
            if entry.getboolean("Hidden", fallback=False):
                continue
            if entry.getboolean("Terminal", fallback=False):
                continue
            if "ConsoleOnly" in entry.get("Categories", ""):
                continue
            if file.stem in excluded:
                continue

            name = entry.get("Name", file.stem).strip()
            icon = entry.get("Icon", "application-x-executable")
            command = shlex.split(entry.get("Exec", ""))
            command = [x for x in command if not x.startswith("%")]

            if not command:
                continue

            key = (name.casefold(), tuple(command))

            apps[key] = {
                "name": name,
                "icon": icon,
                "command": command
            }

        except Exception:
            pass

catalog = sorted(
    apps.values(),
    key=lambda app: app["name"].casefold()
)

output = Path(__file__).parent.parent / "data" / "apps-catalog.json"
new_content = json.dumps(catalog, ensure_ascii=False, indent=2)
if not output.exists() or output.read_text(encoding="utf-8") != new_content:
    output.write_text(new_content, encoding="utf-8")
    print("Catálogo actualizado.")
else:
    print("Sin cambios en el catálogo.")

print(f"\nCatálogo creado: {len(catalog)} aplicaciones.\n")
for app in catalog:
    print(f"- {app['name']}")
