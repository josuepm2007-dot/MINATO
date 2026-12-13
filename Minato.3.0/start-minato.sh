#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

# Asegura permisos de ejecución en scripts Bash y Python del proyecto
chmod +x "$DIR"/*.sh "$DIR"/services/*/*.sh "$DIR"/services/*/*.py 2>/dev/null || true

# Espera hasta 15s a que Wayland y D-Bus estén listos tras el login en Plasma
RUNTIME="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
for _ in $(seq 1 30); do
  if [ -n "${WAYLAND_DISPLAY:-}" ] || ls "$RUNTIME"/wayland-* >/dev/null 2>&1; then
    break
  fi
  sleep 0.5
done

# Evita instancias duplicadas de Quickshell del mismo usuario
pkill -u "$USER" -x quickshell 2>/dev/null || true

# Si el usuario activó el modo solo-MINATO, cierra el panel estándar de Plasma
if [ -f "$HOME/.config/minato-only-shell" ] && command -v kquitapp6 >/dev/null 2>&1; then
  kquitapp6 plasmashell 2>/dev/null || true
fi

if command -v python3 >/dev/null 2>&1 && [ -f "$DIR/services/desktop/dock-manager.py" ]; then
  python3 "$DIR/services/desktop/dock-manager.py" >/dev/null 2>&1 || true
fi

QS_BIN="$(command -v quickshell || true)"
if [ -z "$QS_BIN" ]; then
  echo "Error: 'quickshell' no está instalado o no se encuentra en PATH." >&2
  exit 1
fi

exec "$QS_BIN" -p "$DIR"
