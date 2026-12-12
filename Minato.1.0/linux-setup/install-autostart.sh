#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="$HOME/Desktop/MINATO/MINATO-Shell"
ONLY_MINATO=false
RESTORE_PLASMA=false

for arg in "$@"; do
  case "$arg" in
    --only-minato) ONLY_MINATO=true ;;
    --restore-plasma) RESTORE_PLASMA=true ;;
    --*) echo "Opción desconocida: $arg" >&2; exit 1 ;;
    *) TARGET_DIR="$arg" ;;
  esac
done

if [ "$RESTORE_PLASMA" = true ]; then
  rm -f "$HOME/.config/minato-only-shell"
  systemctl --user unmask plasma-plasmashell.service 2>/dev/null || true
  systemctl --user start plasma-plasmashell.service 2>/dev/null || true
  echo "Panel estándar de KDE Plasma restaurado."
  exit 0
fi

if [ ! -f "$TARGET_DIR/shell.qml" ]; then
  if [ -f "$HOME/.config/MINATO/MINATO-Shell/shell.qml" ]; then
    TARGET_DIR="$HOME/.config/MINATO/MINATO-Shell"
  else
    echo "No se encontró shell.qml en: $TARGET_DIR" >&2
    echo "Uso: bash install-autostart.sh /ruta/a/MINATO-Shell [--only-minato]" >&2
    exit 1
  fi
fi

if ! command -v quickshell >/dev/null 2>&1; then
  echo "Error: quickshell no está instalado en este equipo." >&2
  exit 1
fi

cp "$SCRIPT_DIR/start-minato.sh" "$TARGET_DIR/start-minato.sh"
mkdir -p "$TARGET_DIR/modules" "$TARGET_DIR/components" "$TARGET_DIR/config"
cp -f "$SCRIPT_DIR/modules/"*.qml "$TARGET_DIR/modules/"
cp -f "$SCRIPT_DIR/components/"*.qml "$TARGET_DIR/components/"
cp -f "$SCRIPT_DIR/config/"*.qml "$TARGET_DIR/config/"
chmod +x "$TARGET_DIR/start-minato.sh"
chmod +x "$TARGET_DIR"/*.sh "$TARGET_DIR"/scripts/*.sh "$TARGET_DIR"/dock-manager.py 2>/dev/null || true

if [ "$ONLY_MINATO" = true ]; then
  touch "$HOME/.config/minato-only-shell"
  systemctl --user mask plasma-plasmashell.service 2>/dev/null || true
fi

mkdir -p "$HOME/.config/systemd/user"
cat << EOF > "$HOME/.config/systemd/user/minato-shell.service"
[Unit]
Description=MINATO Desktop Shell (Quickshell)
After=plasma-workspace.target
PartOf=plasma-workspace.target

[Service]
Type=simple
WorkingDirectory=$TARGET_DIR
ExecStart=$TARGET_DIR/start-minato.sh
Restart=on-failure
RestartSec=2

[Install]
WantedBy=plasma-workspace.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now minato-shell.service

echo "Listo: MINATO Shell quedó configurado para arrancar automáticamente al encender e iniciar sesión."
echo "Carpeta activa: $TARGET_DIR"
echo "Ver logs en vivo: journalctl --user -u minato-shell.service -f"
