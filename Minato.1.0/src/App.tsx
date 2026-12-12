import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Folder, Image as ImageIcon, Lock, Moon, Sliders, Terminal } from 'lucide-react';
import {
  INITIAL_BLUETOOTH_DEVICES,
  INITIAL_DOCK_APPS,
  INITIAL_TRACKS,
  INITIAL_WIFI_NETWORKS,
  WALLPAPERS,
} from './data/catalog';
import {
  AppEntry,
  AudioSinkId,
  BluetoothAudioProfile,
  BluetoothDevice,
  DashboardTab,
  DesktopWindow,
  DisplayPreset,
  DisplayTarget,
  DnsPresetId,
  EnergyProfile,
  EqPresetId,
  KbdBacklightLevel,
  MinatoNotification,
  MprisPlayerId,
  RefreshRateHz,
  VisualizerMode,
  WallpaperOption,
  WifiNetwork,
} from './types/minato';
import { Bar } from './components/Bar';
import { Dock } from './components/Dock';
import { MainDashboard } from './components/MainDashboard';
import { CalendarPanel } from './components/CalendarPanel';
import { KickoffPanel } from './components/KickoffPanel';
import { DesktopWindows } from './components/DesktopWindows';
import { NotificationsPanel } from './components/NotificationsPanel';
import { audioEngine, EQ_PRESETS } from './utils/audioEngine';

const DOCK_STORAGE_KEY = 'minato-dock-apps-v1';
const WALLPAPER_STORAGE_KEY = 'minato-wallpaper-v1';
const THEME_STORAGE_KEY = 'minato-dark-v1';

function loadSavedDockApps(): AppEntry[] {
  try {
    const raw = localStorage.getItem(DOCK_STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed) && parsed.length > 0) return parsed;
    }
  } catch {
    // ignore invalid localStorage
  }
  return INITIAL_DOCK_APPS;
}

function loadSavedWallpaper(): WallpaperOption {
  try {
    const savedId = localStorage.getItem(WALLPAPER_STORAGE_KEY);
    const found = WALLPAPERS.find((w) => w.id === savedId);
    if (found) return found;
  } catch {
    // ignore
  }
  return WALLPAPERS[0];
}

function loadSavedDarkMode(): boolean {
  try {
    const raw = localStorage.getItem(THEME_STORAGE_KEY);
    if (raw === 'false') return false;
  } catch {
    // ignore
  }
  return true;
}

export function App() {
  // Desktop & Panel state
  const [currentDesktop, setCurrentDesktop] = useState(1);
  const [dashboardOpen, setDashboardOpen] = useState(true);
  const [dashboardPinned, setDashboardPinned] = useState(true);
  const [currentTab, setCurrentTab] = useState<DashboardTab>(0);
  const [calendarOpen, setCalendarOpen] = useState(false);
  const [kickoffOpen, setKickoffOpen] = useState(false);
  const [notificationsOpen, setNotificationsOpen] = useState(false);
  const [locked, setLocked] = useState(false);
  const [lockClock, setLockClock] = useState(() =>
    new Date().toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' })
  );
  const [sessionToast, setSessionToast] = useState<string | null>(null);
  const [wallpaper, setWallpaper] = useState<WallpaperOption>(loadSavedWallpaper);
  const [dockAutoHide, setDockAutoHide] = useState(false);
  const [contextMenu, setContextMenu] = useState<{ x: number; y: number } | null>(null);

  const hoverTimerRef = useRef<number | null>(null);
  const hoveringTriggerRef = useRef(false);
  const hoveringPanelRef = useRef(false);

  // Dock apps persisted in localStorage
  const [dockApps, setDockApps] = useState<AppEntry[]>(loadSavedDockApps);
  useEffect(() => {
    try {
      localStorage.setItem(DOCK_STORAGE_KEY, JSON.stringify(dockApps));
    } catch {
      // ignore storage errors
    }
  }, [dockApps]);

  useEffect(() => {
    try {
      localStorage.setItem(WALLPAPER_STORAGE_KEY, wallpaper.id);
    } catch {
      // ignore
    }
  }, [wallpaper]);

  // Windows state
  const [windows, setWindows] = useState<DesktopWindow[]>([]);
  const [activeWindowId, setActiveWindowId] = useState<string | null>(null);

  // System telemetry state
  const [cpu, setCpu] = useState(24);
  const [ram, setRam] = useState(58);
  const [temp, setTemp] = useState(49);
  const [battery] = useState(86);
  const [batteryAc] = useState(true);
  const [storageUsedGb, setStorageUsedGb] = useState(24);
  const [storageFreeGb, setStorageFreeGb] = useState(32);
  const [volume, setVolume] = useState(68);
  const [muted, setMuted] = useState(false);

  // Brightness & Night Light state
  const [brightness, setBrightness] = useState(85);
  const [extBrightness, setExtBrightness] = useState(75);
  const [displayTarget, setDisplayTarget] = useState<DisplayTarget>('edp');
  const [savedBrightness, setSavedBrightness] = useState(85);
  const [restMode, setRestMode] = useState(false);
  const [nightOn, setNightOn] = useState(false);
  const [nightSchedule, setNightSchedule] = useState(false);
  const [savedNightOn, setSavedNightOn] = useState(false);
  const [kelvin, setKelvin] = useState(4200);
  const [savedKelvin, setSavedKelvin] = useState(4200);
  const [extraDim, setExtraDim] = useState(0);
  const [contrastPct, setContrastPct] = useState(100);
  const [displayPreset, setDisplayPreset] = useState<DisplayPreset>('custom');

  // Network & Connectivity state
  const [wifiOn, setWifiOn] = useState(true);
  const [airplaneOn, setAirplaneOn] = useState(false);
  const [autoConnect, setAutoConnect] = useState(true);
  const [networks, setNetworks] = useState<WifiNetwork[]>(INITIAL_WIFI_NETWORKS);
  const [downKbps, setDownKbps] = useState(2480);
  const [upKbps, setUpKbps] = useState(640);
  const [dnsPreset, setDnsPreset] = useState<DnsPresetId>('auto');
  const [hotspotOn, setHotspotOn] = useState(false);
  const [pingMs, setPingMs] = useState(14);

  // Bluetooth state
  const [btOn, setBtOn] = useState(true);
  const [btDiscoverable, setBtDiscoverable] = useState(false);
  const [btDevices, setBtDevices] = useState<BluetoothDevice[]>(INITIAL_BLUETOOTH_DEVICES);

  // Settings state
  const [dndOn, setDndOn] = useState(false);
  const [darkMode, setDarkMode] = useState<boolean>(loadSavedDarkMode);
  const [energyProfile, setEnergyProfile] = useState<EnergyProfile>('balanced');
  const [refreshRate, setRefreshRate] = useState<RefreshRateHz>(60);
  const [batteryLimit80, setBatteryLimit80] = useState(false);
  const [caffeineOn, setCaffeineOn] = useState(false);
  const [kbdBacklight, setKbdBacklight] = useState<KbdBacklightLevel>(1);
  const [touchpadEnabled, setTouchpadEnabled] = useState(true);
  const [touchpadTap, setTouchpadTap] = useState(true);
  const [suspended, setSuspended] = useState(false);

  // Notifications
  const [notifications, setNotifications] = useState<MinatoNotification[]>([
    {
      id: 'welcome-notif',
      title: 'Sesión MINATO activa',
      body: 'Control Center, gestor de ventanas KWin y audio synth listos.',
      time: 'Ahora',
      kind: 'system',
      read: false,
    },
  ]);

  const pushNotification = useCallback(
    (title: string, body: string, kind: MinatoNotification['kind'] = 'info') => {
      const time = new Date().toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' });
      const item: MinatoNotification = {
        id: `${Date.now()}-${Math.random()}`,
        title,
        body,
        time,
        kind,
        read: dndOn,
      };
      setNotifications((prev) => [item, ...prev.slice(0, 14)]);
      if (!dndOn) {
        setSessionToast(`${title} · ${body}`);
        window.setTimeout(() => setSessionToast(null), 2600);
      }
    },
    [dndOn]
  );

  // Sync dark mode class on <html>
  useEffect(() => {
    document.documentElement.classList.toggle('dark', darkMode);
    try {
      localStorage.setItem(THEME_STORAGE_KEY, String(darkMode));
    } catch {
      // ignore
    }
  }, [darkMode]);

  // Music state
  const [tracks] = useState(INITIAL_TRACKS);
  const [trackIdx, setTrackIdx] = useState(0);
  const [isPlaying, setIsPlaying] = useState(false);
  const [position, setPosition] = useState(42);
  const [shuffleOn, setShuffleOn] = useState(false);
  const [loopMode, setLoopMode] = useState<'None' | 'Playlist' | 'Track'>('Playlist');
  const [appVolume, setAppVolume] = useState(85);
  const [mprisPlayer, setMprisPlayer] = useState<MprisPlayerId>('spotify');
  const [audioSink, setAudioSink] = useState<AudioSinkId>('speakers');
  const [eqPreset, setEqPreset] = useState<EqPresetId>('flat');
  const [eqBands, setEqBands] = useState<number[]>([0, 0, 0, 0, 0]);
  const [likedTrackIds, setLikedTrackIds] = useState<string[]>(['track-1']);
  const [sleepTimerSec, setSleepTimerSec] = useState<number | null>(null);
  const [visualizerMode, setVisualizerMode] = useState<VisualizerMode>('bars');
  const [lyricsOnCover, setLyricsOnCover] = useState(false);

  const currentTrack = tracks[trackIdx] ?? tracks[0];
  const connectedBtName = btOn ? btDevices.find((d) => d.connected)?.name ?? null : null;
  const connectedSsid = wifiOn && !airplaneOn ? networks.find((n) => n.inuse)?.ssid ?? null : null;
  const sleepTimerActive = sleepTimerSec !== null;

  // Sync Web Audio synth volume, EQ & active track
  useEffect(() => {
    audioEngine.setVolumes(volume, appVolume, muted);
  }, [volume, appVolume, muted]);

  useEffect(() => {
    audioEngine.setEqBands(eqBands);
  }, [eqBands]);

  useEffect(() => {
    audioEngine.updateTrack(currentTrack, isPlaying);
  }, [currentTrack, isPlaying]);

  useEffect(() => {
    if (!sleepTimerActive) return;
    const id = window.setInterval(() => {
      setSleepTimerSec((prev) => {
        if (prev === null) return null;
        if (prev <= 1) {
          setIsPlaying(false);
          audioEngine.stopLoop();
          pushNotification('Temporizador finalizado', 'La reproducción se pausó automáticamente.', 'media');
          return null;
        }
        return prev - 1;
      });
    }, 1000);
    return () => window.clearInterval(id);
  }, [sleepTimerActive, pushNotification]);

  // Live lock clock ticker
  useEffect(() => {
    if (!locked) return;
    const id = setInterval(() => {
      setLockClock(new Date().toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' }));
    }, 1000);
    return () => clearInterval(id);
  }, [locked]);

  // Live telemetry simulation
  useEffect(() => {
    const id = setInterval(() => {
      setCpu((v) => Math.max(8, Math.min(92, v + Math.round((Math.random() - 0.5) * 8))));
      setRam((v) => Math.max(38, Math.min(84, v + Math.round((Math.random() - 0.5) * 3))));
      setTemp((v) => Math.max(39, Math.min(72, v + Math.round((Math.random() - 0.5) * 3))));
      setDownKbps(Math.max(120, Math.round(1400 + Math.random() * 2800)));
      setUpKbps(Math.max(40, Math.round(320 + Math.random() * 820)));
    }, 2500);
    return () => clearInterval(id);
  }, []);

  // Music playback progress ticker
  useEffect(() => {
    if (!isPlaying) return;
    const id = setInterval(() => {
      setPosition((pos) => {
        if (pos + 1 >= currentTrack.durationSec) {
          if (loopMode === 'Track') return 0;
          if (shuffleOn) {
            setTrackIdx((idx) => (idx + 1 + Math.floor(Math.random() * (tracks.length - 1))) % tracks.length);
          } else {
            setTrackIdx((idx) => (idx + 1) % tracks.length);
          }
          return 0;
        }
        return pos + 1;
      });
    }, 1000);
    return () => clearInterval(id);
  }, [isPlaying, currentTrack.durationSec, loopMode, shuffleOn, tracks.length]);

  // Global keyboard shortcuts (Alt+Space, Ctrl+K, Ctrl+1/2/3, Esc)
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.altKey && e.code === 'Space') || ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k')) {
        e.preventDefault();
        setDashboardOpen(false);
        setDashboardPinned(false);
        setCalendarOpen(false);
        setNotificationsOpen(false);
        setKickoffOpen((v) => !v);
      } else if (e.ctrlKey && ['1', '2', '3'].includes(e.key)) {
        e.preventDefault();
        setCurrentDesktop(Number(e.key));
      } else if (e.key === 'Escape') {
        setContextMenu(null);
        setCalendarOpen(false);
        setNotificationsOpen(false);
        setKickoffOpen(false);
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  // Dashboard hover-open & pinned control
  const scheduleHideDashboard = useCallback(() => {
    if (dashboardPinned) return;
    if (hoverTimerRef.current) window.clearTimeout(hoverTimerRef.current);
    hoverTimerRef.current = window.setTimeout(() => {
      if (!hoveringTriggerRef.current && !hoveringPanelRef.current && !dashboardPinned) {
        setDashboardOpen(false);
      }
    }, 240);
  }, [dashboardPinned]);

  const handleDashboardButtonEnter = () => {
    hoveringTriggerRef.current = true;
    if (hoverTimerRef.current) window.clearTimeout(hoverTimerRef.current);
    setCalendarOpen(false);
    setNotificationsOpen(false);
    setDashboardOpen(true);
  };

  const handleDashboardButtonLeave = () => {
    hoveringTriggerRef.current = false;
    scheduleHideDashboard();
  };

  const handleDashboardPanelEnter = () => {
    hoveringPanelRef.current = true;
    if (hoverTimerRef.current) window.clearTimeout(hoverTimerRef.current);
  };

  const handleDashboardPanelLeave = () => {
    hoveringPanelRef.current = false;
    scheduleHideDashboard();
  };

  // Launch or toggle app window
  const handleLaunchApp = useCallback(
    (app: AppEntry) => {
      const appKey = app.appKey ?? (app.command[0]?.split('/').pop() || app.name);
      setDashboardOpen(false);
      setDashboardPinned(false);
      setKickoffOpen(false);
      setContextMenu(null);

      setWindows((prev) => {
        const onDesk = prev.filter((w) => w.desktop === currentDesktop && w.appKey === appKey);
        if (onDesk.length > 0) {
          const top = onDesk[onDesk.length - 1];
          if (!top.minimized && activeWindowId === top.id) {
            return prev.map((w) => (w.id === top.id ? { ...w, minimized: true } : w));
          }
          setActiveWindowId(top.id);
          return prev.map((w) => (w.id === top.id ? { ...w, minimized: false } : w));
        }

        const offset = (prev.length % 5) * 26;
        const maxW = typeof window !== 'undefined' ? window.innerWidth : 1200;
        const defaultW = appKey.includes('kcalc')
          ? 320
          : appKey.includes('kmines')
          ? 340
          : Math.min(580, maxW - 40);
        const defaultH = appKey.includes('kcalc')
          ? 400
          : appKey.includes('kmines')
          ? 380
          : 390;

        const newWin: DesktopWindow = {
          id: `${appKey}-${Date.now()}`,
          appKey,
          title: app.name,
          icon: app.icon,
          desktop: currentDesktop,
          minimized: false,
          maximized: false,
          x: Math.max(16, Math.min(maxW - defaultW - 16, 84 + offset)),
          y: 28 + offset,
          width: defaultW,
          height: defaultH,
        };
        setActiveWindowId(newWin.id);
        return [...prev, newWin];
      });
    },
    [currentDesktop, activeWindowId]
  );

  // Music handlers with Web Audio unlock
  const handlePlayPause = () => {
    setIsPlaying((prev) => {
      const next = !prev;
      if (next) {
        audioEngine.unlockAndStart(currentTrack, volume, appVolume, muted, eqBands);
      } else {
        audioEngine.stopLoop();
      }
      return next;
    });
  };

  const handleSelectTrack = (id: string) => {
    const idx = tracks.findIndex((t) => t.id === id);
    if (idx >= 0) {
      setTrackIdx(idx);
      setPosition(0);
      setIsPlaying(true);
      audioEngine.unlockAndStart(tracks[idx], volume, appVolume, muted, eqBands);
    }
  };

  const handlePrevTrack = () => {
    const nextIdx = (trackIdx - 1 + tracks.length) % tracks.length;
    setTrackIdx(nextIdx);
    setPosition(0);
    if (isPlaying) audioEngine.unlockAndStart(tracks[nextIdx], volume, appVolume, muted, eqBands);
  };

  const handleNextTrack = () => {
    const nextIdx = (trackIdx + 1) % tracks.length;
    setTrackIdx(nextIdx);
    setPosition(0);
    if (isPlaying) audioEngine.unlockAndStart(tracks[nextIdx], volume, appVolume, muted, eqBands);
  };

  const handleSetEqPreset = (preset: EqPresetId) => {
    setEqPreset(preset);
    if (preset !== 'custom') {
      setEqBands(EQ_PRESETS[preset]);
    }
  };

  const handleSetEqBand = (bandIndex: number, gain: number) => {
    setEqPreset('custom');
    setEqBands((prev) => prev.map((v, idx) => (idx === bandIndex ? gain : v)));
  };

  const handleToggleLike = (id: string) => {
    setLikedTrackIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
  };

  const handleSetSleepTimer = (minutes: number | null) => {
    if (minutes === null) {
      setSleepTimerSec(null);
    } else {
      setSleepTimerSec(minutes * 60);
      pushNotification('Temporizador activo', `La música se pausará en ${minutes} min.`, 'media');
    }
  };

  const handleSetAudioSink = (sink: AudioSinkId) => {
    setAudioSink(sink);
    const label =
      sink === 'bluetooth'
        ? connectedBtName ?? 'Bluetooth'
        : sink === 'hdmi'
        ? 'Salida HDMI'
        : 'Altavoces';
    pushNotification('Salida de audio', `Audio dirigido a ${label}.`, 'media');
  };

  // Dock management
  const handleAddDockApp = (app: AppEntry) => {
    setDockApps((prev) => {
      if (prev.some((i) => i.name === app.name)) return prev;
      const list = prev.slice();
      const leftCount = Math.ceil(list.length / 2);
      const rightCount = list.length - leftCount;
      if (leftCount <= rightCount) list.splice(leftCount, 0, app);
      else list.push(app);
      return list;
    });
  };

  const handleRemoveDockApp = (index: number) => {
    setDockApps((prev) => prev.filter((_, i) => i !== index));
  };

  const handleMoveDockApp = (from: number, to: number) => {
    setDockApps((prev) => {
      if (from < 0 || to < 0 || from >= prev.length || to >= prev.length || from === to) return prev;
      const list = prev.slice();
      const [moved] = list.splice(from, 1);
      list.splice(to, 0, moved);
      return list;
    });
  };

  // Brightness & Night Light handlers
  const handleSetBrightness = (val: number) => {
    const clamped = Math.max(1, Math.min(100, Math.round(val)));
    setDisplayPreset('custom');
    if (displayTarget === 'edp') {
      setBrightness(clamped);
      if (!restMode) setSavedBrightness(clamped);
    } else if (displayTarget === 'hdmi') {
      setExtBrightness(clamped);
    } else {
      setBrightness(clamped);
      setExtBrightness(clamped);
      if (!restMode) setSavedBrightness(clamped);
    }
  };

  const handleToggleRestMode = () => {
    setRestMode((prev) => {
      const next = !prev;
      if (next) {
        setSavedBrightness(brightness);
        setSavedKelvin(kelvin);
        setSavedNightOn(nightOn);
        setKelvin(3500);
        setNightOn(true);
        setBrightness(20);
        setExtraDim(15);
        setDisplayPreset('night');
      } else {
        setKelvin(savedKelvin);
        setNightOn(savedNightOn);
        setBrightness(savedBrightness);
        setExtraDim(0);
        setDisplayPreset('custom');
      }
      return next;
    });
  };

  const handleApplyDisplayPreset = (preset: DisplayPreset) => {
    setDisplayPreset(preset);
    if (preset === 'study') {
      setRestMode(false);
      setNightOn(false);
      setBrightness(88);
      setExtBrightness(88);
      setKelvin(6000);
      setExtraDim(0);
      setContrastPct(102);
    } else if (preset === 'reading') {
      setRestMode(false);
      setNightOn(true);
      setBrightness(56);
      setExtBrightness(56);
      setKelvin(4100);
      setExtraDim(8);
      setContrastPct(95);
    } else if (preset === 'cinema') {
      setRestMode(false);
      setNightOn(false);
      setBrightness(42);
      setExtBrightness(48);
      setKelvin(5200);
      setExtraDim(14);
      setContrastPct(108);
    } else if (preset === 'night') {
      setSavedBrightness(brightness);
      setSavedKelvin(kelvin);
      setSavedNightOn(nightOn);
      setRestMode(true);
      setNightOn(true);
      setBrightness(20);
      setExtBrightness(20);
      setKelvin(3200);
      setExtraDim(22);
      setContrastPct(92);
    }
  };

  const handleToggleNightSchedule = () => {
    setNightSchedule((prev) => {
      const next = !prev;
      if (next) {
        const hr = new Date().getHours();
        if (hr >= 19 || hr < 7) {
          setNightOn(true);
        }
        pushNotification('Horario nocturno', 'Activado de 19:00 a 06:30', 'system');
      }
      return next;
    });
  };

  // Wifi handlers
  const handleToggleWifi = () => {
    if (airplaneOn) {
      setAirplaneOn(false);
      setWifiOn(true);
    } else {
      setWifiOn((v) => !v);
    }
  };

  const handleToggleAirplane = () => {
    setAirplaneOn((prev) => {
      const next = !prev;
      setWifiOn(!next);
      if (next) setHotspotOn(false);
      return next;
    });
  };

  const handleConnectNetwork = (ssid: string, password?: string): boolean => {
    if (password !== undefined && password.length < 4) return false;
    setNetworks((prev) =>
      prev.map((n, idx) =>
        n.ssid === ssid
          ? {
              ...n,
              inuse: true,
              saved: true,
              password: password !== undefined ? password : n.password,
              ip: n.ip ?? `192.168.1.${35 + idx * 7}`,
              gateway: n.gateway ?? '192.168.1.1',
            }
          : { ...n, inuse: false }
      )
    );
    pushNotification('Wi-Fi conectado', `Conectado a ${ssid}`, 'wifi');
    return true;
  };

  const handleConnectHiddenNetwork = (ssid: string, password: string, band: '5g' | '24g'): boolean => {
    const cleanSsid = ssid.trim();
    if (!cleanSsid) return false;
    if (password.length > 0 && password.length < 4) return false;
    setNetworks((prev) => {
      const exists = prev.some((n) => n.ssid === cleanSsid);
      const updated = prev.map((n) =>
        n.ssid === cleanSsid
          ? {
              ...n,
              inuse: true,
              saved: true,
              password: password || n.password,
              ip: n.ip ?? '192.168.1.58',
              gateway: n.gateway ?? '192.168.1.1',
            }
          : { ...n, inuse: false }
      );
      if (exists) return updated;
      return [
        {
          ssid: cleanSsid,
          signal: 86,
          freq: band === '5g' ? 5180 : 2437,
          secured: password.length > 0,
          saved: true,
          inuse: true,
          password: password || undefined,
          ip: '192.168.1.58',
          gateway: '192.168.1.1',
        },
        ...updated,
      ];
    });
    pushNotification('Red oculta conectada', `Conectado a ${cleanSsid}`, 'wifi');
    return true;
  };

  const handleSaveWifiPassword = (ssid: string, password: string) => {
    setNetworks((prev) =>
      prev.map((n) => (n.ssid === ssid ? { ...n, saved: true, password } : n))
    );
    pushNotification('Clave guardada', `Contraseña actualizada para ${ssid}`, 'wifi');
  };

  const handleForgetNetwork = (ssid: string) => {
    setNetworks((prev) =>
      prev.map((n) =>
        n.ssid === ssid
          ? { ...n, saved: false, inuse: false, password: undefined }
          : n
      )
    );
    pushNotification('Red olvidada', `Se eliminó la configuración guardada de ${ssid}`, 'wifi');
  };

  const handleDisconnectWifi = () => {
    setNetworks((prev) => prev.map((n) => ({ ...n, inuse: false })));
    pushNotification('Wi-Fi desconectado', 'Se cerró la conexión inalámbrica activa', 'wifi');
  };

  const handleRescanWifi = () => {
    setNetworks((prev) =>
      prev.map((n) => ({
        ...n,
        signal: n.inuse
          ? n.signal
          : Math.max(22, Math.min(96, n.signal + Math.round((Math.random() - 0.5) * 14))),
      }))
    );
  };

  const handleRunPingTest = () => {
    const base = dnsPreset === 'cloudflare' ? 11 : dnsPreset === 'google' ? 14 : 18;
    const jitter = Math.floor(Math.random() * 9);
    const nextPing = base + jitter;
    setPingMs(nextPing);
    pushNotification('Latencia medida', `Ping actual: ${nextPing} ms`, 'wifi');
  };

  const handleToggleHotspot = () => {
    setHotspotOn((prev) => {
      const next = !prev;
      pushNotification(
        next ? 'Zona Wi-Fi activada' : 'Zona Wi-Fi desactivada',
        next ? 'Compartiendo red como MINATO-Hotspot' : 'Punto de acceso detenido',
        'wifi'
      );
      return next;
    });
  };

  // Bluetooth handlers (multipoint supported)
  const handleConnectBtDevice = (mac: string) => {
    const dev = btDevices.find((d) => d.mac === mac);
    setBtDevices((prev) =>
      prev.map((d) =>
        d.mac === mac
          ? {
              ...d,
              paired: true,
              connected: true,
              trusted: d.trusted ?? true,
              battery: d.battery < 0 ? 78 : d.battery,
            }
          : d
      )
    );
    if (dev) {
      if (dev.kind === 'headphones' || dev.kind === 'speaker') {
        setAudioSink('bluetooth');
      }
      pushNotification('Bluetooth conectado', dev.name, 'bluetooth');
    }
  };

  const handleDisconnectBtDevice = (mac: string) => {
    setBtDevices((prev) =>
      prev.map((d) => (d.mac === mac ? { ...d, connected: false } : d))
    );
  };

  const handleForgetBtDevice = (mac: string) => {
    setBtDevices((prev) =>
      prev.map((d) =>
        d.mac === mac ? { ...d, paired: false, connected: false, trusted: false } : d
      )
    );
  };

  const handleToggleBtDiscoverable = () => {
    setBtDiscoverable((prev) => {
      const next = !prev;
      pushNotification(
        next ? 'Modo visible activo' : 'Modo visible desactivado',
        next ? 'Otros dispositivos pueden encontrar este equipo' : 'Visibilidad oculta',
        'bluetooth'
      );
      return next;
    });
  };

  const handleToggleBtTrust = (mac: string) => {
    setBtDevices((prev) =>
      prev.map((d) => (d.mac === mac ? { ...d, trusted: !d.trusted } : d))
    );
  };

  const handleSetBtProfile = (mac: string, profile: BluetoothAudioProfile) => {
    setBtDevices((prev) =>
      prev.map((d) =>
        d.mac === mac
          ? { ...d, profile, codec: profile === 'a2dp' ? 'LDAC' : 'mSBC' }
          : d
      )
    );
    pushNotification(
      'Perfil de audio Bluetooth',
      profile === 'a2dp' ? 'Modo Estéreo HD (A2DP)' : 'Modo Manos libres + Micrófono (HFP)',
      'bluetooth'
    );
  };

  const handleRenameBtDevice = (mac: string, newName: string) => {
    const clean = newName.trim();
    if (!clean) return;
    setBtDevices((prev) => prev.map((d) => (d.mac === mac ? { ...d, name: clean } : d)));
    pushNotification('Nombre actualizado', `Dispositivo renombrado a ${clean}`, 'bluetooth');
  };

  const handleUseBtAudioOutput = (mac: string) => {
    const dev = btDevices.find((d) => d.mac === mac);
    setAudioSink('bluetooth');
    if (dev) pushNotification('Salida de audio', `Audio enviado a ${dev.name}`, 'bluetooth');
  };

  // Session actions
  const handleSessionAction = (action: 'logout' | 'reboot' | 'lock') => {
    if (action === 'lock') {
      setDashboardOpen(false);
      setDashboardPinned(false);
      setLocked(true);
      return;
    }
    const msg =
      action === 'logout'
        ? 'Sesión de MINATO reiniciada'
        : 'Sistema reiniciado en sesión web';
    setSessionToast(msg);
    setTimeout(() => setSessionToast(null), 2600);
  };

  const currentDesktopWindows = useMemo(
    () => windows.filter((w) => w.desktop === currentDesktop),
    [windows, currentDesktop]
  );
  const openAppKeys = useMemo(
    () => currentDesktopWindows.map((w) => w.appKey),
    [currentDesktopWindows]
  );
  const activeAppKey = useMemo(() => {
    const active = currentDesktopWindows.find((w) => w.id === activeWindowId && !w.minimized);
    return active ? active.appKey : null;
  }, [currentDesktopWindows, activeWindowId]);

  const activeWifi = wifiOn && !airplaneOn ? networks.find((n) => n.inuse) : null;
  const warmthOpacity = nightOn ? ((6500 - kelvin) / 3800) * 0.3 + 0.08 : 0;
  const baseDim = Math.max(0, (100 - brightness) / 135);
  const dimOpacity = Math.min(0.84, baseDim + (extraDim / 100) * 0.45);
  const unreadCount = notifications.filter((n) => !n.read).length;

  return (
    <div
      onClick={() => setContextMenu(null)}
      onContextMenu={(e) => {
        if (e.target === e.currentTarget || (e.target as HTMLElement).dataset.desktopCanvas === 'true') {
          e.preventDefault();
          setContextMenu({
            x: Math.min(window.innerWidth - 220, e.clientX),
            y: Math.min(window.innerHeight - 210, e.clientY),
          });
        }
      }}
      className={`relative w-screen h-screen overflow-hidden ${
        darkMode ? 'bg-[#080514]' : 'bg-[#D6E4F7]'
      }`}
    >
      {/* Desktop Wallpaper */}
      <img
        src={wallpaper.src}
        alt={wallpaper.name}
        data-desktop-canvas="true"
        className="absolute inset-0 w-full h-full object-cover select-none transition-opacity duration-300"
      />
      <div
        data-desktop-canvas="true"
        className="absolute inset-0 pointer-events-none"
        style={{
          background: darkMode
            ? 'radial-gradient(circle at 50% 20%, rgba(0,229,255,0.12), rgba(8,5,20,0.52) 70%)'
            : 'radial-gradient(circle at 50% 20%, rgba(255,255,255,0.22), rgba(200,220,255,0.25) 70%)',
        }}
      />

      {/* Top Bar */}
      <Bar
        currentDesktop={currentDesktop}
        desktopCount={3}
        openAppKeys={openAppKeys}
        activeAppKey={activeAppKey}
        onSwitchDesktop={(idx) => setCurrentDesktop(idx)}
        onLaunchApp={handleLaunchApp}
        dashboardOpen={dashboardOpen}
        onDashboardToggle={() => {
          setCalendarOpen(false);
          setNotificationsOpen(false);
          setDashboardOpen((prev) => {
            const next = !prev;
            setDashboardPinned(next);
            return next;
          });
        }}
        onDashboardEnter={handleDashboardButtonEnter}
        onDashboardLeave={handleDashboardButtonLeave}
        onToggleKickoff={() => {
          setDashboardOpen(false);
          setDashboardPinned(false);
          setNotificationsOpen(false);
          setKickoffOpen((v) => !v);
        }}
        onToggleCalendar={() => {
          setDashboardOpen(false);
          setDashboardPinned(false);
          setNotificationsOpen(false);
          setCalendarOpen((v) => !v);
        }}
        onToggleNotifications={() => {
          setDashboardOpen(false);
          setDashboardPinned(false);
          setCalendarOpen(false);
          setNotificationsOpen((v) => !v);
        }}
        onOpenSettingsTab={() => {
          setCurrentTab(5);
          setCalendarOpen(false);
          setNotificationsOpen(false);
          setDashboardPinned(true);
          setDashboardOpen(true);
        }}
        onOpenWifiTab={() => {
          setCurrentTab(3);
          setCalendarOpen(false);
          setNotificationsOpen(false);
          setDashboardPinned(true);
          setDashboardOpen(true);
        }}
        wifiConnected={!!activeWifi}
        wifiSsid={activeWifi?.ssid ?? ''}
        airplaneOn={airplaneOn}
        volume={volume}
        muted={muted}
        battery={battery}
        batteryCharging={batteryAc}
        dndOn={dndOn}
        unreadNotifications={unreadCount}
      />

      {/* Active Desktop App Windows */}
      <DesktopWindows
        windows={windows}
        currentDesktop={currentDesktop}
        activeWindowId={activeWindowId}
        onFocus={(id) => setActiveWindowId(id)}
        onMoveResize={(id, patch) =>
          setWindows((prev) => prev.map((w) => (w.id === id ? { ...w, ...patch } : w)))
        }
        onToggleMaximize={(id) =>
          setWindows((prev) =>
            prev.map((w) => (w.id === id ? { ...w, maximized: !w.maximized } : w))
          )
        }
        onMinimize={(id) =>
          setWindows((prev) => prev.map((w) => (w.id === id ? { ...w, minimized: true } : w)))
        }
        onClose={(id) => setWindows((prev) => prev.filter((w) => w.id !== id))}
        cpu={cpu}
        ram={ram}
        temp={temp}
        downKbps={downKbps}
        upKbps={upKbps}
        wallpaper={wallpaper}
        onSelectWallpaper={setWallpaper}
        darkMode={darkMode}
        onToggleTheme={() => setDarkMode((m) => !m)}
        energyProfile={energyProfile}
        onSetEnergy={(p) => setEnergyProfile(p)}
        dockAutoHide={dockAutoHide}
        onToggleDockAutoHide={() => setDockAutoHide((a) => !a)}
        tracks={tracks}
        currentTrack={currentTrack}
        isPlaying={isPlaying}
        position={position}
        onSelectTrack={handleSelectTrack}
        onPlayPause={handlePlayPause}
        onPrevTrack={handlePrevTrack}
        onNextTrack={handleNextTrack}
        onLaunchApp={handleLaunchApp}
        onNotify={pushNotification}
      />

      {/* Desktop Right-Click Context Menu */}
      {contextMenu && (
        <div
          style={{ left: contextMenu.x, top: contextMenu.y }}
          onClick={(e) => e.stopPropagation()}
          className="fixed z-50 w-[210px] rounded-2xl bg-[#100C24]/95 backdrop-blur-2xl border border-[#00E5FF]/55 shadow-[0_18px_45px_rgba(0,0,0,0.75)] p-1.5 select-none"
        >
          <button
            type="button"
            onClick={() =>
              handleLaunchApp({ name: 'Konsole', icon: 'utilities-terminal', command: ['konsole'], appKey: 'konsole' })
            }
            className="w-full px-3 py-2 rounded-xl hover:bg-[#00E5FF]/15 text-left text-[12px] text-white flex items-center gap-2.5 cursor-pointer"
          >
            <Terminal className="w-3.5 h-3.5 text-[#00E5FF]" />
            <span>Abrir Konsole</span>
          </button>
          <button
            type="button"
            onClick={() =>
              handleLaunchApp({ name: 'Dolphin', icon: 'org.kde.dolphin', command: ['dolphin'], appKey: 'dolphin' })
            }
            className="w-full px-3 py-2 rounded-xl hover:bg-[#00E5FF]/15 text-left text-[12px] text-white flex items-center gap-2.5 cursor-pointer"
          >
            <Folder className="w-3.5 h-3.5 text-[#B84DFF]" />
            <span>Explorar archivos</span>
          </button>
          <button
            type="button"
            onClick={() =>
              handleLaunchApp({ name: 'Configuración del sistema', icon: 'preferences-system', command: ['systemsettings'], appKey: 'systemsettings' })
            }
            className="w-full px-3 py-2 rounded-xl hover:bg-[#00E5FF]/15 text-left text-[12px] text-white flex items-center gap-2.5 cursor-pointer"
          >
            <ImageIcon className="w-3.5 h-3.5 text-[#39FF9C]" />
            <span>Cambiar fondo</span>
          </button>
          <button
            type="button"
            onClick={() => {
              setContextMenu(null);
              setDashboardPinned(true);
              setDashboardOpen(true);
            }}
            className="w-full px-3 py-2 rounded-xl hover:bg-[#00E5FF]/15 text-left text-[12px] text-white flex items-center gap-2.5 cursor-pointer"
          >
            <Sliders className="w-3.5 h-3.5 text-[#00E5FF]" />
            <span>Centro de Control</span>
          </button>
          <div className="my-1 h-[1px] bg-white/10" />
          <button
            type="button"
            onClick={() => {
              setContextMenu(null);
              handleSessionAction('lock');
            }}
            className="w-full px-3 py-2 rounded-xl hover:bg-[#E94FC9]/20 text-left text-[12px] text-[#F7A6FF] flex items-center gap-2.5 cursor-pointer"
          >
            <Lock className="w-3.5 h-3.5" />
            <span>Bloquear sesión</span>
          </button>
        </div>
      )}

      {/* Calendar Popup */}
      <CalendarPanel open={calendarOpen} />

      {/* Notifications Drawer */}
      <NotificationsPanel
        open={notificationsOpen}
        notifications={notifications}
        dndOn={dndOn}
        onToggleDnd={() => setDndOn((d) => !d)}
        onMarkAllRead={() =>
          setNotifications((prev) => prev.map((n) => ({ ...n, read: true })))
        }
        onClearAll={() => setNotifications([])}
      />

      {/* Kickoff Launcher */}
      <KickoffPanel
        open={kickoffOpen}
        dockAppNames={dockApps.map((a) => a.name)}
        onClose={() => setKickoffOpen(false)}
        onLaunchApp={handleLaunchApp}
        onPinToDock={(app) => {
          handleAddDockApp(app);
          pushNotification('Dock actualizado', `${app.name} fijado al Dock`, 'system');
        }}
      />

      {/* Main Control Center Dashboard */}
      <MainDashboard
        open={dashboardOpen}
        currentTab={currentTab}
        onSelectTab={(tab) => setCurrentTab(tab)}
        onMouseEnter={handleDashboardPanelEnter}
        onMouseLeave={handleDashboardPanelLeave}
        onClose={() => {
          setDashboardPinned(false);
          setDashboardOpen(false);
        }}
        cpu={cpu}
        ram={ram}
        temp={temp}
        battery={battery}
        batteryAc={batteryAc}
        storageUsedGb={storageUsedGb}
        storageFreeGb={storageFreeGb}
        volume={volume}
        muted={muted}
        connectedSsid={connectedSsid}
        onVolumeChange={(v) => {
          setVolume(v);
          if (v > 0 && muted) setMuted(false);
        }}
        onToggleMute={() => setMuted((m) => !m)}
        onOpenSystemMonitor={() =>
          handleLaunchApp({ name: 'Monitor del sistema', icon: 'utilities-system-monitor', command: ['plasma-systemmonitor'], appKey: 'plasma-systemmonitor' })
        }
        onOpenStorage={() =>
          handleLaunchApp({ name: 'Dolphin', icon: 'org.kde.dolphin', command: ['dolphin'], appKey: 'dolphin' })
        }
        onTakeScreenshot={() =>
          handleLaunchApp({ name: 'Spectacle', icon: 'spectacle', command: ['/usr/bin/spectacle'], appKey: 'spectacle' })
        }
        tracks={tracks}
        currentTrack={currentTrack}
        isPlaying={isPlaying}
        position={position}
        appVolume={appVolume}
        mprisPlayer={mprisPlayer}
        audioSink={audioSink}
        connectedBtName={connectedBtName}
        eqPreset={eqPreset}
        eqBands={eqBands}
        likedTrackIds={likedTrackIds}
        sleepTimerSec={sleepTimerSec}
        visualizerMode={visualizerMode}
        lyricsOnCover={lyricsOnCover}
        shuffleOn={shuffleOn}
        loopMode={loopMode}
        onSelectTrack={handleSelectTrack}
        onPlayPause={handlePlayPause}
        onPrevTrack={handlePrevTrack}
        onNextTrack={handleNextTrack}
        onSeek={(sec) => setPosition(sec)}
        onAppVolumeChange={setAppVolume}
        onSetMprisPlayer={setMprisPlayer}
        onSetAudioSink={handleSetAudioSink}
        onSetEqPreset={handleSetEqPreset}
        onSetEqBand={handleSetEqBand}
        onToggleLike={handleToggleLike}
        onSetSleepTimer={handleSetSleepTimer}
        onSetVisualizerMode={setVisualizerMode}
        onToggleLyricsOnCover={() => setLyricsOnCover((v) => !v)}
        onToggleShuffle={() => setShuffleOn((s) => !s)}
        onCycleLoop={() =>
          setLoopMode((m) => (m === 'None' ? 'Playlist' : m === 'Playlist' ? 'Track' : 'None'))
        }
        onSetLoopMode={(m) => setLoopMode(m)}
        onOpenSpotifyApp={() => {
          const map: Record<MprisPlayerId, AppEntry> = {
            spotify: { name: 'Spotify', icon: 'spotify-client', command: ['spotify'], appKey: 'spotify' },
            firefox: { name: 'Firefox', icon: 'firefox', command: ['firefox'], appKey: 'firefox' },
            elisa: { name: 'Elisa', icon: 'elisa', command: ['elisa'], appKey: 'elisa' },
          };
          handleLaunchApp(map[mprisPlayer]);
        }}
        brightness={brightness}
        extBrightness={extBrightness}
        displayTarget={displayTarget}
        restMode={restMode}
        nightOn={nightOn}
        nightSchedule={nightSchedule}
        kelvin={kelvin}
        extraDim={extraDim}
        contrastPct={contrastPct}
        displayPreset={displayPreset}
        onSetDisplayTarget={setDisplayTarget}
        onSetBrightness={handleSetBrightness}
        onToggleRestMode={handleToggleRestMode}
        onToggleNight={() => {
          setDisplayPreset('custom');
          setNightOn((n) => !n);
        }}
        onToggleNightSchedule={handleToggleNightSchedule}
        onSetKelvin={(k) => {
          setDisplayPreset('custom');
          setKelvin(k);
          if (!restMode) setSavedKelvin(k);
        }}
        onSetExtraDim={(d) => {
          setDisplayPreset('custom');
          setExtraDim(d);
        }}
        onSetContrast={(c) => {
          setDisplayPreset('custom');
          setContrastPct(c);
        }}
        onApplyPreset={handleApplyDisplayPreset}
        onResetBrightness={() => {
          setRestMode(false);
          setNightOn(false);
          setNightSchedule(false);
          setDisplayPreset('custom');
          setExtraDim(0);
          setContrastPct(100);
          setKelvin(4200);
          setBrightness(75);
          setExtBrightness(75);
        }}
        wifiOn={wifiOn}
        airplaneOn={airplaneOn}
        networks={networks}
        autoConnect={autoConnect}
        downKbps={downKbps}
        upKbps={upKbps}
        dnsPreset={dnsPreset}
        hotspotOn={hotspotOn}
        pingMs={pingMs}
        onToggleWifi={handleToggleWifi}
        onToggleAirplane={handleToggleAirplane}
        onToggleAutoConnect={() => setAutoConnect((a) => !a)}
        onConnectNetwork={handleConnectNetwork}
        onConnectHiddenNetwork={handleConnectHiddenNetwork}
        onSaveWifiPassword={handleSaveWifiPassword}
        onForgetNetwork={handleForgetNetwork}
        onSetDnsPreset={setDnsPreset}
        onToggleHotspot={handleToggleHotspot}
        onRunPingTest={handleRunPingTest}
        onDisconnectWifi={handleDisconnectWifi}
        onRescanWifi={handleRescanWifi}
        btOn={btOn}
        btDiscoverable={btDiscoverable}
        btDevices={btDevices}
        onToggleBt={() => {
          setBtOn((b) => {
            if (b) setBtDiscoverable(false);
            return !b;
          });
        }}
        onToggleBtDiscoverable={handleToggleBtDiscoverable}
        onConnectBtDevice={handleConnectBtDevice}
        onDisconnectBtDevice={handleDisconnectBtDevice}
        onForgetBtDevice={handleForgetBtDevice}
        onToggleBtTrust={handleToggleBtTrust}
        onSetBtProfile={handleSetBtProfile}
        onRenameBtDevice={handleRenameBtDevice}
        onUseBtAudioOutput={handleUseBtAudioOutput}
        dndOn={dndOn}
        onToggleDnd={() => setDndOn((d) => !d)}
        darkMode={darkMode}
        energyProfile={energyProfile}
        refreshRate={refreshRate}
        batteryLimit80={batteryLimit80}
        caffeineOn={caffeineOn}
        kbdBacklight={kbdBacklight}
        touchpadEnabled={touchpadEnabled}
        touchpadTap={touchpadTap}
        dockAutoHide={dockAutoHide}
        dashboardPinned={dashboardPinned}
        wallpaper={wallpaper}
        wallpapers={WALLPAPERS}
        onToggleTheme={() => setDarkMode((m) => !m)}
        onSetEnergy={(p) => {
          setEnergyProfile(p);
          const label = p === 'performance' ? 'Rendimiento' : p === 'balanced' ? 'Equilibrado' : 'Ahorro';
          pushNotification('Perfil de energía', `Modo ${label} activado`, 'system');
        }}
        onSetRefreshRate={(hz) => {
          setRefreshRate(hz);
          pushNotification(
            'Frecuencia BOE 1080p',
            hz === 60 ? '60 Hz activado (fluidez normal)' : '48 Hz activado (ahorro de batería)',
            'system'
          );
        }}
        onToggleBatteryLimit80={() =>
          setBatteryLimit80((prev) => {
            const next = !prev;
            pushNotification(
              'Protección de batería',
              next ? 'Carga limitada al 80% para cuidar la batería' : 'Carga completa al 100% habilitada',
              'system'
            );
            return next;
          })
        }
        onToggleCaffeine={() =>
          setCaffeineOn((prev) => {
            const next = !prev;
            pushNotification(
              'Modo Cafeína',
              next ? 'La laptop no se suspenderá ni apagará la pantalla' : 'Suspensión automática restaurada',
              'system'
            );
            return next;
          })
        }
        onSetKbdBacklight={(lvl) => {
          setKbdBacklight(lvl);
          const txt = lvl === 0 ? 'Apagada' : lvl === 1 ? '50%' : '100%';
          pushNotification('Luz de teclado', `Nivel ajustado a ${txt}`, 'system');
        }}
        onToggleTouchpad={() =>
          setTouchpadEnabled((prev) => {
            const next = !prev;
            pushNotification('Touchpad', next ? 'Touchpad activado' : 'Touchpad desactivado', 'system');
            return next;
          })
        }
        onToggleTouchpadTap={() =>
          setTouchpadTap((prev) => {
            const next = !prev;
            pushNotification('Tocar para clic', next ? 'Tap-to-Click activado' : 'Tap-to-Click desactivado', 'system');
            return next;
          })
        }
        onToggleDockAutoHide={() => setDockAutoHide((a) => !a)}
        onToggleDashboardPinned={() => setDashboardPinned((p) => !p)}
        onSelectWallpaper={(wp) => {
          setWallpaper(wp);
          pushNotification('Fondo actualizado', wp.name, 'system');
        }}
        onSuspendLaptop={() => {
          setDashboardOpen(false);
          setDashboardPinned(false);
          setSuspended(true);
        }}
        onReloadShell={() => {
          setSessionToast('Reiniciando MINATO Shell...');
          window.setTimeout(() => setSessionToast(null), 2200);
          pushNotification('MINATO Shell', 'Panel recargado y sincronizado', 'system');
        }}
        onCleanCache={() => {
          setStorageUsedGb((u) => Math.max(20, u - 1));
          setStorageFreeGb((f) => Math.min(36, f + 1));
          pushNotification('Limpieza Kubuntu', 'Caché de miniaturas y papelera liberadas', 'system');
        }}
        onOpenInfoCenter={() =>
          handleLaunchApp({
            name: 'Monitor del sistema',
            icon: 'utilities-system-monitor',
            command: ['kinfocenter'],
            appKey: 'plasma-systemmonitor',
          })
        }
        onOpenFullSettings={() =>
          handleLaunchApp({
            name: 'Configuración del sistema',
            icon: 'preferences-system',
            command: ['systemsettings'],
            appKey: 'systemsettings',
          })
        }
        onSessionAction={handleSessionAction}
      />

      {/* Bottom Floating Dock */}
      <Dock
        apps={dockApps}
        openAppKeys={openAppKeys}
        activeAppKey={activeAppKey}
        autoHide={dockAutoHide}
        onAddApp={handleAddDockApp}
        onRemoveApp={handleRemoveDockApp}
        onMoveApp={handleMoveDockApp}
        onLaunchApp={handleLaunchApp}
        onToggleKickoff={() => {
          setDashboardOpen(false);
          setDashboardPinned(false);
          setNotificationsOpen(false);
          setKickoffOpen((v) => !v);
        }}
        kickoffOpen={kickoffOpen}
      />

      {/* Session / Notification Toast */}
      {sessionToast && (
        <div className="fixed top-[72px] left-1/2 -translate-x-1/2 z-50 px-4 py-2 rounded-xl bg-[#120E26]/92 backdrop-blur-xl border border-[#00E5FF] text-[#EAF3FF] text-[12px] shadow-xl">
          {sessionToast}
        </div>
      )}

      {/* Lock Screen Overlay */}
      {locked && (
        <div className="fixed inset-0 z-[90] bg-[#080514]/88 backdrop-blur-2xl flex flex-col items-center justify-center gap-4 select-none">
          <div className="font-display font-mono-tabular text-[56px] font-bold text-white tracking-tight">
            {lockClock}
          </div>
          <div className="text-[#00E5FF] text-[13px] tracking-[4px]">MINATO · SESIÓN BLOQUEADA</div>
          <button
            type="button"
            onClick={() => setLocked(false)}
            className="mt-3 px-6 py-2.5 rounded-full bg-gradient-to-r from-[#6D3BFF] to-[#00E5FF] text-white text-[13px] font-bold flex items-center gap-2 cursor-pointer shadow-[0_0_24px_rgba(0,229,255,0.4)] hover:brightness-110"
          >
            <Lock className="w-4 h-4" />
            <span>Desbloquear</span>
          </button>
        </div>
      )}

      {/* Suspend Screen Overlay */}
      {suspended && (
        <div
          onClick={() => {
            setSuspended(false);
            pushNotification('Equipo reanudado', 'La laptop volvió de suspensión.', 'system');
          }}
          className="fixed inset-0 z-[92] bg-[#03020A]/96 backdrop-blur-2xl flex flex-col items-center justify-center gap-3 select-none cursor-pointer"
        >
          <div className="w-16 h-16 rounded-full bg-[#00E5FF]/10 border border-[#00E5FF]/40 flex items-center justify-center animate-pulse">
            <Moon className="w-7 h-7 text-[#00E5FF]" />
          </div>
          <div className="text-[15px] font-bold text-[#F4F2FF] tracking-wide">Laptop suspendida</div>
          <div className="text-[12px] text-[#8F88B8]">Haz clic en cualquier lugar para reanudar</div>
        </div>
      )}

      {/* Live Brightness Dimming, Contrast & Night Light Warmth Overlay */}
      <div
        className="pointer-events-none fixed inset-0 z-[100] transition-opacity duration-200"
        style={{
          backgroundColor: `rgba(0, 0, 0, ${dimOpacity})`,
          backdropFilter: contrastPct !== 100 ? `contrast(${contrastPct}%)` : undefined,
        }}
      />
      <div
        className="pointer-events-none fixed inset-0 z-[101] transition-opacity duration-200"
        style={{ backgroundColor: `rgba(255, 162, 66, ${warmthOpacity})`, mixBlendMode: 'multiply' }}
      />
    </div>
  );
}

export default App;
