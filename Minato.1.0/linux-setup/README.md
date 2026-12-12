# MINATO Shell — Activación y Autoarranque en Linux (KDE Plasma 6 / Quickshell)

Esta carpeta contiene `MainDashboard.qml`, los 6 módulos **QML** (`Inicio`, `Música`, `Brillo`, `Wi-Fi`, `Bluetooth` y `Ajustes`) calibrados para tu **XTRATECH XT-N15I312-GR** en Kubuntu Plasma 6 Wayland, y los scripts de arranque automático.

## Activar MINATO 1.0 en tu laptop (en 1 paso)

Abre Konsole dentro de la carpeta `linux-setup` (por ejemplo en `~/Desktop/MINATO/Minato.1.0/linux-setup`) y ejecuta:

```bash
bash install-autostart.sh
```

Este comando:
1. Guarda un respaldo automático de tus `.qml` originales dentro de `MINATO-Shell/backup-pre-1.0-...`.
2. Copia `MainDashboard.qml` y los 6 módulos actualizados en `~/Desktop/MINATO/MINATO-Shell/`.
3. Configura el servicio `minato-shell.service` y reinicia Quickshell al instante.

Si quieres indicar otra ruta de `MINATO-Shell`:

```bash
bash install-autostart.sh ~/Desktop/MINATO/MINATO-Shell
```

Si quieres ocultar el panel estándar de KDE Plasma y usar solo MINATO:

```bash
bash install-autostart.sh --only-minato
```

Para restaurar el panel estándar de KDE en cualquier momento:

```bash
bash install-autostart.sh --restore-plasma
```

## Comandos útiles

- Reiniciar MINATO tras editar cualquier `.qml` o `.sh`: `systemctl --user restart minato-shell.service`
- Ver registros en vivo: `journalctl --user -u minato-shell.service -f`
