import { AppEntry, BluetoothDevice, MusicTrack, WallpaperOption, WifiNetwork } from '../types/minato';

export const BAR_LAUNCHERS: AppEntry[] = [
  { name: 'Visual Studio Code', icon: 'vscode', command: ['/usr/share/code/code'], appKey: 'code' },
  { name: 'Konsole', icon: 'utilities-terminal', command: ['konsole'], appKey: 'konsole' },
  { name: 'Spotify', icon: 'spotify-client', command: ['spotify'], appKey: 'spotify' },
  { name: 'Configuración', icon: 'preferences-system', command: ['systemsettings'], appKey: 'systemsettings' },
  { name: 'Dolphin', icon: 'org.kde.dolphin', command: ['dolphin'], appKey: 'dolphin' },
  { name: 'Firefox', icon: '/snap/firefox/current/default256.png', command: ['/snap/bin/firefox'], appKey: 'firefox' },
];

export const INITIAL_DOCK_APPS: AppEntry[] = [
  { name: 'Visual Studio Code', icon: 'vscode', command: ['/usr/share/code/code'], appKey: 'code' },
  { name: 'Konsole', icon: 'utilities-terminal', command: ['konsole'], appKey: 'konsole' },
  { name: 'Spotify', icon: 'spotify-client', command: ['spotify'], appKey: 'spotify' },
  { name: 'Configuración', icon: 'preferences-system', command: ['systemsettings'], appKey: 'systemsettings' },
  { name: 'Kate', icon: 'kate', command: ['kate', '-b'], appKey: 'kate' },
  { name: 'Firefox', icon: '/snap/firefox/current/default256.png', command: ['/snap/bin/firefox'], appKey: 'firefox' },
];

export const APPS_CATALOG: AppEntry[] = [
  { name: 'Additional Drivers', icon: 'jockey', command: ['lxqt-sudo', '/usr/bin/software-properties-qt', '--open-tab=4'] },
  { name: 'Ark', icon: 'ark', command: ['ark'] },
  { name: 'Discover', icon: 'plasmadiscover', command: ['plasma-discover'] },
  { name: 'Dolphin', icon: 'org.kde.dolphin', command: ['dolphin'] },
  { name: 'Driver Manager', icon: 'emblem-system-symbolic', command: ['kubuntu-driver-manager'] },
  { name: 'Elisa', icon: 'elisa', command: ['elisa'] },
  { name: 'Emoji Selector', icon: 'preferences-desktop-emoticons', command: ['plasma-emojier'] },
  { name: 'Firefox', icon: '/snap/firefox/current/default256.png', command: ['/snap/bin/firefox'] },
  { name: 'Gwenview', icon: 'gwenview', command: ['gwenview'] },
  { name: 'Haruna', icon: 'haruna', command: ['haruna'] },
  { name: 'Help Center', icon: 'help-browser', command: ['khelpcenter'] },
  { name: 'ImageMagick (color depth=q16)', icon: 'display-im7.q16', command: ['/usr/bin/display-im7.q16', '-nostdin'] },
  { name: 'Info Center', icon: 'hwinfo', command: ['kinfocenter'] },
  { name: 'Inkscape', icon: 'org.inkscape.Inkscape', command: ['inkscape'] },
  { name: 'Kate', icon: 'kate', command: ['kate', '-b'] },
  { name: 'KCalc', icon: 'accessories-calculator', command: ['kcalc'] },
  { name: 'KCharSelect', icon: 'accessories-character-map', command: ['kcharselect', '--qwindowtitle'] },
  { name: 'KDE Connect', icon: 'kdeconnect', command: ['kdeconnect-app'] },
  { name: 'KDE Connect SMS', icon: 'kdeconnect', command: ['kdeconnect-sms'] },
  { name: 'KDE Partition Manager', icon: 'partitionmanager', command: ['partitionmanager'] },
  { name: 'KDE System Settings', icon: 'preferences-system', command: ['systemsettings'] },
  { name: 'KMahjongg', icon: 'kmahjongg', command: ['kmahjongg', '-qwindowtitle'] },
  { name: 'KMines', icon: 'kmines', command: ['kmines', '-qwindowtitle'] },
  { name: 'Konsole', icon: 'utilities-terminal', command: ['konsole'] },
  { name: 'KPatience', icon: 'kpat', command: ['kpat', '-qwindowtitle'] },
  { name: 'KSudoku', icon: 'ksudoku', command: ['ksudoku', '-qwindowicon', 'ksudoku', '-qwindowtitle'] },
  { name: 'KSystemLog', icon: 'utilities-log-viewer', command: ['ksystemlog', '-qwindowtitle'] },
  { name: 'Kvantum Manager', icon: 'kvantum', command: ['kvantummanager'] },
  { name: 'KWalletManager', icon: 'kwalletmanager', command: ['kwalletmanager5'] },
  { name: 'KWrite', icon: 'kwrite', command: ['kwrite'] },
  { name: 'LibreOffice', icon: 'libreoffice-startcenter', command: ['libreoffice'] },
  { name: 'LibreOffice Calc', icon: 'libreoffice-calc', command: ['libreoffice', '--calc'] },
  { name: 'LibreOffice Draw', icon: 'libreoffice-draw', command: ['libreoffice', '--draw'] },
  { name: 'LibreOffice Impress', icon: 'libreoffice-impress', command: ['libreoffice', '--impress'] },
  { name: 'LibreOffice Math', icon: 'libreoffice-math', command: ['libreoffice', '--math'] },
  { name: 'LibreOffice Writer', icon: 'libreoffice-writer', command: ['libreoffice', '--writer'] },
  { name: 'Manage Software', icon: 'kubuntu-manage-software', command: ['kubuntu-manage-software'] },
  { name: 'Menu Editor', icon: 'kmenuedit', command: ['kmenuedit'] },
  { name: 'NeoChat', icon: 'org.kde.neochat', command: ['neochat'] },
  { name: 'Okular', icon: 'okular', command: ['okular'] },
  { name: 'Qrca', icon: 'org.kde.qrca', command: ['qrca'] },
  { name: 'Remmina', icon: 'org.remmina.Remmina', command: ['remmina-file-wrapper'] },
  { name: 'Skanpage', icon: 'skanpage', command: ['skanpage'] },
  { name: 'Software Sources', icon: 'applications-other', command: ['lxqt-sudo', '-E', 'software-properties-qt'] },
  { name: 'Spectacle', icon: 'spectacle', command: ['/usr/bin/spectacle'] },
  { name: 'Spotify', icon: 'spotify-client', command: ['spotify', '--disable-gpu'] },
  { name: 'Startup Disk Creator', icon: 'usb-creator-kde', command: ['usb-creator-kde'] },
  { name: 'Steam', icon: 'steam', command: ['/usr/games/steam'] },
  { name: 'Synaptic Package Manager', icon: 'synaptic', command: ['synaptic-pkexec'] },
  { name: 'System Monitor', icon: 'utilities-system-monitor', command: ['plasma-systemmonitor'] },
  { name: 'System Settings', icon: 'preferences-system', command: ['systemsettings'] },
  { name: 'Thunderbird Mail', icon: '/snap/thunderbird/current/meta/gui/thunderbird.png', command: ['/snap/bin/thunderbird'] },
  { name: 'UXTerm', icon: 'mini.xterm', command: ['uxterm'] },
  { name: 'Visual Studio Code', icon: 'vscode', command: ['/usr/share/code/code'] },
  { name: 'Welcome Center', icon: 'start-here-kde-plasma', command: ['plasma-welcome'] },
  { name: 'WhatsApp', icon: 'web-browser', command: ['firefox', '--new-window', 'https://web.whatsapp.com/'] },
  { name: 'XTerm', icon: 'mini.xterm', command: ['xterm'] },
];

export const DESKTOP_COLORS = ['#00E5FF', '#A78BFA', '#FF4FD8', '#B6FF4A', '#FF9F43'];

export const WALLPAPERS: WallpaperOption[] = [
  { id: 'fondo', name: 'MINATO Nocturno', src: '/assets/fondo.jpg' },
  { id: 'brillo_fondo', name: 'Aurora Violeta', src: '/assets/brillo_fondo.jpg' },
  { id: 'musica', name: 'Resonancia Neon', src: '/assets/musica.png' },
  { id: 'brillo', name: 'Horizonte Solar', src: '/assets/brillo.png' },
  { id: 'wifi', name: 'Ondas Cian', src: '/assets/wifi.png' },
  { id: 'blutu', name: 'Pulso Azul', src: '/assets/blutu.png' },
];

export const INITIAL_WIFI_NETWORKS: WifiNetwork[] = [
  {
    ssid: 'MINATO-5G-Studio',
    signal: 92,
    freq: 5220,
    secured: true,
    saved: true,
    inuse: true,
    password: 'minato-studio-2026',
    ip: '192.168.1.42',
    gateway: '192.168.1.1',
  },
  {
    ssid: 'FiberHome-AX3000',
    signal: 78,
    freq: 5745,
    secured: true,
    saved: true,
    inuse: false,
    password: 'fiber3000*pass',
    ip: '192.168.0.18',
    gateway: '192.168.0.1',
  },
  { ssid: 'Nobol_Net_2.4G', signal: 64, freq: 2437, secured: true, saved: false, inuse: false },
  { ssid: 'Lab_Wayland_Mesh', signal: 51, freq: 5180, secured: true, saved: false, inuse: false },
  { ssid: 'Cafeteria_Free', signal: 35, freq: 2412, secured: false, saved: false, inuse: false },
];

export const INITIAL_BLUETOOTH_DEVICES: BluetoothDevice[] = [
  { mac: 'A4:C1:38:91:0B:12', name: 'Sony WH-1000XM5', kind: 'headphones', paired: true, connected: true, battery: 84, trusted: true, profile: 'a2dp', codec: 'LDAC' },
  { mac: 'DC:2C:26:45:1A:80', name: 'Keychron K2 Pro', kind: 'keyboard', paired: true, connected: false, battery: 67, trusted: true, codec: 'HID' },
  { mac: 'E0:9D:13:88:44:21', name: 'Logitech MX Master 3S', kind: 'mouse', paired: true, connected: false, battery: 91, trusted: true, codec: 'BLE' },
  { mac: '98:B6:E9:12:7C:5F', name: 'DualSense Wireless', kind: 'gamepad', paired: false, connected: false, battery: -1, rssi: -52, codec: 'HID' },
  { mac: '5C:F3:70:AA:19:03', name: 'JBL Flip 6', kind: 'speaker', paired: false, connected: false, battery: -1, rssi: -61, profile: 'a2dp', codec: 'SBC' },
  { mac: '74:1B:B2:33:9E:40', name: 'Pixel 9 Pro', kind: 'phone', paired: false, connected: false, battery: -1, rssi: -44, codec: 'AAC' },
];

export const INITIAL_TRACKS: MusicTrack[] = [
  {
    id: 'track-1',
    title: 'Neon Horizon (Wayland Mix)',
    artist: 'Midnight Tokyo',
    album: 'Cybernetic Drift',
    durationSec: 214,
    accentColor: '#00E5FF',
    coverGradient: 'linear-gradient(135deg, #00E5FF 0%, #6A3BFF 55%, #E94FC9 100%)',
    bpm: 108,
    roots: [220, 174.61, 196, 164.81],
    lyrics: [
      { timeSec: 0, text: 'Luces cian sobre el cristal nocturno' },
      { timeSec: 12, text: 'Cada ventana flota en el silencio de Wayland' },
      { timeSec: 26, text: 'El pulso eléctrico marca el nuevo compás' },
      { timeSec: 40, text: 'Horizonte neón, cruzando la ciudad' },
      { timeSec: 58, text: 'Reflejos violeta en la barra superior' },
      { timeSec: 78, text: 'Respira la calma del escritorio infinito' },
      { timeSec: 100, text: 'Sin ruido, solo frecuencia pura y luz' },
      { timeSec: 128, text: 'Horizonte neón hasta el amanecer' },
    ],
  },
  {
    id: 'track-2',
    title: 'Afterglow Protocol',
    artist: 'Kuroshio Synth',
    album: 'Plasma Sessions',
    durationSec: 196,
    accentColor: '#B84DFF',
    coverGradient: 'linear-gradient(135deg, #B84DFF 0%, #24104A 50%, #00E5FF 100%)',
    bpm: 96,
    roots: [196, 146.83, 164.81, 130.81],
    lyrics: [
      { timeSec: 0, text: 'Secuencia inicial en modo nocturno' },
      { timeSec: 16, text: 'Ondas suaves cruzan el panel de control' },
      { timeSec: 34, text: 'Temperatura cálida, pantalla serena' },
      { timeSec: 52, text: 'Cada acorde despierta el cristal oscuro' },
      { timeSec: 76, text: 'Resonancia profunda en baja latencia' },
      { timeSec: 105, text: 'Protocolo de brillo tenue al final del día' },
    ],
  },
  {
    id: 'track-3',
    title: 'Midnight Pulse',
    artist: 'Aoi & The Circuits',
    album: 'Deep Glass',
    durationSec: 242,
    accentColor: '#E94FC9',
    coverGradient: 'linear-gradient(135deg, #E94FC9 0%, #4A1985 60%, #100826 100%)',
    bpm: 116,
    roots: [246.94, 196, 220, 185],
    lyrics: [
      { timeSec: 0, text: 'Latido de medianoche en magenta y cian' },
      { timeSec: 18, text: 'Arpegios lentos dibujando la órbita' },
      { timeSec: 38, text: 'Todo se alinea en tres escritorios vivos' },
      { timeSec: 60, text: 'Pulso constante, energía equilibrada' },
      { timeSec: 88, text: 'Sube la señal sobre la red de 5 GHz' },
      { timeSec: 120, text: 'Silencio limpio entre cada compás' },
    ],
  },
  {
    id: 'track-4',
    title: 'Suborbital Rain',
    artist: 'Sora Waves',
    album: 'Quiet Terminal',
    durationSec: 185,
    accentColor: '#5FB8FF',
    coverGradient: 'linear-gradient(135deg, #5FB8FF 0%, #1C2E6B 60%, #B84DFF 100%)',
    bpm: 84,
    roots: [174.61, 130.81, 146.83, 164.81],
    lyrics: [
      { timeSec: 0, text: 'Lluvia suborbital sobre Nobol al anochecer' },
      { timeSec: 15, text: 'Código limpio corriendo en la terminal' },
      { timeSec: 32, text: 'Gotas suaves contra el vidrio translúcido' },
      { timeSec: 54, text: 'Modo descanso activado en calma total' },
      { timeSec: 82, text: 'El sistema respira a veinticuatro grados' },
    ],
  },
];

export const KATE_FILES: { name: string; path: string; content: string }[] = [
  {
    name: 'shell.qml',
    path: 'MINATO-Shell/shell.qml',
    content: `import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root
    Bar { id: topBar }
    Dock { id: floatingDock }
    MainDashboard { id: controlCenter }
    CalendarPanel { id: calendarPopup }
}`,
  },
  {
    name: 'Bar.qml',
    path: 'MINATO-Shell/Bar.qml',
    content: `import QtQuick
import Quickshell

PanelWindow {
    anchors { top: true; left: true; right: true }
    height: 50
    color: "transparent"

    property int currentDesktop: 1
    property int desktopCount: 3
}`,
  },
  {
    name: 'apps.json',
    path: 'MINATO-Shell/apps.json',
    content: `[
  { "name": "Visual Studio Code", "icon": "vscode" },
  { "name": "Konsole", "icon": "utilities-terminal" },
  { "name": "Spotify", "icon": "spotify-client" },
  { "name": "Kate", "icon": "kate" },
  { "name": "Firefox", "icon": "firefox" }
]`,
  },
];
