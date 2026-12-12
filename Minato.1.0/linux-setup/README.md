# MINATO Shell — Autoarranque en Linux (KDE Plasma / Quickshell)

Esta carpeta contiene los archivos nativos en **Bash**, **systemd** y los 6 módulos **QML** (`Inicio`, `Música`, `Brillo`, `Wi-Fi`, `Bluetooth` y `Ajustes`) calibrados para KDE Plasma 6 / Quickshell, listos para copiar e iniciar automáticamente en tu laptop.

## Instalación en 1 paso

Descarga este proyecto, abre una terminal una última vez dentro de la carpeta `linux-setup` y ejecuta:

```bash
bash install-autostart.sh
```

Si quieres indicar una ruta personalizada de tu carpeta `MINATO-Shell`:

```bash
bash install-autostart.sh ~/Desktop/MINATO/MINATO-Shell
```

Si además quieres que **solo** aparezca MINATO al iniciar sesión (ocultando el panel estándar de KDE Plasma):

```bash
bash install-autostart.sh --only-minato
```

Para restaurar el panel estándar de KDE en cualquier momento:

```bash
bash install-autostart.sh --restore-plasma
```

## Comandos útiles

- Reiniciar MINATO tras editar cualquier `.qml` o `.sh`: `systemctl --user restart minato-shell.service`
- Ver registros en vivo (equivalente a `-v`): `journalctl --user -u minato-shell.service -f`
