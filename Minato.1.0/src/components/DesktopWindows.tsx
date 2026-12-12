import React, { useMemo, useRef, useState } from 'react';
import {
  Activity,
  Bomb,
  Camera,
  Check,
  FileCode2,
  Folder,
  Image as ImageIcon,
  Maximize2,
  Minimize2,
  Minus,
  Pause,
  Play,
  RotateCcw,
  SkipBack,
  SkipForward,
  Sliders,
  Sparkles,
  X,
} from 'lucide-react';
import { KATE_FILES, WALLPAPERS } from '../data/catalog';
import {
  AppEntry,
  DesktopWindow,
  EnergyProfile,
  MusicTrack,
  WallpaperOption,
} from '../types/minato';
import { AppIcon } from './AppIcon';

interface DesktopWindowsProps {
  windows: DesktopWindow[];
  currentDesktop: number;
  activeWindowId: string | null;
  onFocus: (id: string) => void;
  onMoveResize: (id: string, patch: Partial<Pick<DesktopWindow, 'x' | 'y' | 'width' | 'height'>>) => void;
  onToggleMaximize: (id: string) => void;
  onMinimize: (id: string) => void;
  onClose: (id: string) => void;
  // Shared desktop & shell controls for rich built-in apps
  cpu: number;
  ram: number;
  temp: number;
  downKbps: number;
  upKbps: number;
  wallpaper: WallpaperOption;
  onSelectWallpaper: (wp: WallpaperOption) => void;
  darkMode: boolean;
  onToggleTheme: () => void;
  energyProfile: EnergyProfile;
  onSetEnergy: (p: EnergyProfile) => void;
  dockAutoHide: boolean;
  onToggleDockAutoHide: () => void;
  tracks: MusicTrack[];
  currentTrack: MusicTrack;
  isPlaying: boolean;
  position: number;
  onSelectTrack: (id: string) => void;
  onPlayPause: () => void;
  onPrevTrack: () => void;
  onNextTrack: () => void;
  onLaunchApp: (app: AppEntry) => void;
  onNotify: (title: string, body: string, kind?: 'info' | 'system' | 'media') => void;
}

interface MineCell {
  mine: boolean;
  revealed: boolean;
  flagged: boolean;
  adj: number;
}

function createMineBoard(rows = 8, cols = 8, mines = 10): MineCell[][] {
  const board: MineCell[][] = Array.from({ length: rows }, () =>
    Array.from({ length: cols }, () => ({ mine: false, revealed: false, flagged: false, adj: 0 }))
  );
  let placed = 0;
  while (placed < mines) {
    const r = Math.floor(Math.random() * rows);
    const c = Math.floor(Math.random() * cols);
    if (!board[r][c].mine) {
      board[r][c].mine = true;
      placed++;
    }
  }
  for (let r = 0; r < rows; r++) {
    for (let c = 0; c < cols; c++) {
      if (board[r][c].mine) continue;
      let count = 0;
      for (let dr = -1; dr <= 1; dr++) {
        for (let dc = -1; dc <= 1; dc++) {
          const nr = r + dr;
          const nc = c + dc;
          if (nr >= 0 && nr < rows && nc >= 0 && nc < cols && board[nr][nc].mine) count++;
        }
      }
      board[r][c].adj = count;
    }
  }
  return board;
}

function fmtSec(s: number): string {
  const t = Math.max(0, Math.floor(s));
  return `${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}`;
}

export const DesktopWindows: React.FC<DesktopWindowsProps> = ({
  windows,
  currentDesktop,
  activeWindowId,
  onFocus,
  onMoveResize,
  onToggleMaximize,
  onMinimize,
  onClose,
  cpu,
  ram,
  temp,
  downKbps,
  upKbps,
  wallpaper,
  onSelectWallpaper,
  darkMode,
  onToggleTheme,
  energyProfile,
  onSetEnergy,
  dockAutoHide,
  onToggleDockAutoHide,
  tracks,
  currentTrack,
  isPlaying,
  position,
  onSelectTrack,
  onPlayPause,
  onPrevTrack,
  onNextTrack,
  onLaunchApp,
  onNotify,
}) => {
  const containerRef = useRef<HTMLDivElement>(null);

  // Konsole state
  const [konsoleHistory, setKonsoleHistory] = useState<string[]>([
    'MINATO Wayland Session • KWin Bridge listo',
    'jos_prrls@minato:~$ uname -sr',
    'Linux 6.11-minato-wayland x86_64',
    'Escribe "help" para ver comandos disponibles.',
  ]);
  const [konsoleCmdStack, setKonsoleCmdStack] = useState<string[]>([]);
  const [konsoleCmdIdx, setKonsoleCmdIdx] = useState<number>(-1);
  const [konsoleInput, setKonsoleInput] = useState('');

  // Kate state
  const [kateTabIdx, setKateTabIdx] = useState(0);
  const [kateBuffers, setKateBuffers] = useState<string[]>(() => KATE_FILES.map((f) => f.content));

  // Dolphin state
  const [dolphinFolder, setDolphinFolder] = useState<'root' | 'imagenes' | 'shell'>('root');

  // KCalc state
  const [calcExpr, setCalcExpr] = useState('0');
  const [calcLog, setCalcLog] = useState<string[]>([]);

  // Gwenview state
  const [gwenviewIdx, setGwenviewIdx] = useState(0);

  // KMines state
  const [mineBoard, setMineBoard] = useState<MineCell[][]>(() => createMineBoard());
  const [mineStatus, setMineStatus] = useState<'playing' | 'won' | 'lost'>('playing');

  // Spectacle state
  const [flashVisible, setFlashVisible] = useState(false);
  const [lastSnapTime, setLastSnapTime] = useState<string | null>(null);

  const dragStateRef = useRef<{
    mode: 'drag' | 'resize';
    winId: string;
    startX: number;
    startY: number;
    origX: number;
    origY: number;
    origW: number;
    origH: number;
  } | null>(null);

  const visibleWindows = useMemo(
    () => windows.filter((w) => w.desktop === currentDesktop && !w.minimized),
    [windows, currentDesktop]
  );

  const startPointerOp = (
    e: React.PointerEvent,
    mode: 'drag' | 'resize',
    win: DesktopWindow
  ) => {
    if (win.maximized) return;
    e.stopPropagation();
    onFocus(win.id);
    dragStateRef.current = {
      mode,
      winId: win.id,
      startX: e.clientX,
      startY: e.clientY,
      origX: win.x,
      origY: win.y,
      origW: win.width,
      origH: win.height,
    };

    const onMove = (ev: PointerEvent) => {
      const st = dragStateRef.current;
      if (!st) return;
      const dx = ev.clientX - st.startX;
      const dy = ev.clientY - st.startY;
      const bounds = containerRef.current?.getBoundingClientRect();
      const maxW = bounds ? bounds.width : 1280;
      const maxH = bounds ? bounds.height : 720;

      if (st.mode === 'drag') {
        const nx = Math.max(0, Math.min(maxW - 140, st.origX + dx));
        const ny = Math.max(0, Math.min(maxH - 48, st.origY + dy));
        onMoveResize(st.winId, { x: nx, y: ny });
      } else {
        const nw = Math.max(300, Math.min(maxW - st.origX, st.origW + dx));
        const nh = Math.max(240, Math.min(maxH - st.origY, st.origH + dy));
        onMoveResize(st.winId, { width: nw, height: nh });
      }
    };

    const onUp = () => {
      dragStateRef.current = null;
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('pointerup', onUp);
    };

    window.addEventListener('pointermove', onMove);
    window.addEventListener('pointerup', onUp);
  };

  const handleKonsoleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const cmd = konsoleInput.trim();
    if (!cmd) return;
    setKonsoleCmdStack((prev) => [cmd, ...prev]);
    setKonsoleCmdIdx(-1);

    const lower = cmd.toLowerCase();
    let out: string[] = [`zsh: ejecutado '${cmd}'`];
    if (lower === 'help') {
      out = [
        'Comandos: help, neofetch, ls, cat shell.qml, date, whoami, free, open konsole|kate|dolphin|kcalc|kmines|spotify, clear',
      ];
    } else if (lower === 'whoami') {
      out = ['jos_prrls'];
    } else if (lower === 'date') {
      out = [new Date().toLocaleString('es-ES')];
    } else if (lower === 'ls') {
      out = ['Bar.qml  Dock.qml  MainDashboard.qml  OverviewTab.qml  MusicTab.qml  WifiTab.qml  BluetoothTab.qml  apps.json'];
    } else if (lower === 'free' || lower === 'free -h') {
      out = [`Mem: 16.0 GiB total  ·  ${Math.round((ram / 100) * 16 * 10) / 10} GiB en uso (${ram}%)`];
    } else if (lower === 'cat shell.qml') {
      out = KATE_FILES[0].content.split('\n');
    } else if (lower === 'neofetch') {
      out = [
        '  __  __ ___ _   _    _  _____ ___   ',
        ' |  \\/  |_ _| \\ | |  / \\|_   _/ _ \\  jos_prrls@minato',
        ' | |\\/| || ||  \\| | / _ \\ | || | | | OS: KDE Plasma 6 / Wayland',
        ` | |  | || || |\\  |/ ___ \\| || |_| | CPU: ${cpu}% · RAM: ${ram}% · Temp: ${temp}°C`,
        ` |_|  |_|___|_| \\_/_/   \\_\\_| \\___/  Fondo: ${wallpaper.name}`,
      ];
    } else if (lower.startsWith('open ')) {
      const target = lower.replace('open ', '').trim();
      onLaunchApp({ name: target, icon: target, command: [target], appKey: target });
      out = [`Abriendo ${target} en Escritorio ${currentDesktop}...`];
    } else if (lower === 'clear') {
      setKonsoleHistory([]);
      setKonsoleInput('');
      return;
    }

    setKonsoleHistory((prev) => [...prev, `jos_prrls@minato:~$ ${cmd}`, ...out]);
    setKonsoleInput('');
  };

  const revealMineCell = (r: number, c: number) => {
    if (mineStatus !== 'playing') return;
    const cell = mineBoard[r][c];
    if (cell.revealed || cell.flagged) return;

    const next = mineBoard.map((row) => row.map((item) => ({ ...item })));
    if (next[r][c].mine) {
      next.forEach((row) =>
        row.forEach((item) => {
          if (item.mine) item.revealed = true;
        })
      );
      setMineBoard(next);
      setMineStatus('lost');
      return;
    }

    const flood = (rr: number, cc: number) => {
      if (rr < 0 || rr >= 8 || cc < 0 || cc >= 8) return;
      if (next[rr][cc].revealed || next[rr][cc].flagged || next[rr][cc].mine) return;
      next[rr][cc].revealed = true;
      if (next[rr][cc].adj === 0) {
        for (let dr = -1; dr <= 1; dr++) {
          for (let dc = -1; dc <= 1; dc++) {
            if (dr !== 0 || dc !== 0) flood(rr + dr, cc + dc);
          }
        }
      }
    };
    flood(r, c);

    const safeRemaining = next.flat().some((item) => !item.mine && !item.revealed);
    setMineBoard(next);
    if (!safeRemaining) setMineStatus('won');
  };

  const toggleMineFlag = (e: React.MouseEvent, r: number, c: number) => {
    e.preventDefault();
    if (mineStatus !== 'playing' || mineBoard[r][c].revealed) return;
    setMineBoard((prev) =>
      prev.map((row, ri) =>
        row.map((item, ci) => (ri === r && ci === c ? { ...item, flagged: !item.flagged } : item))
      )
    );
  };

  const renderBody = (win: DesktopWindow) => {
    const k = win.appKey.toLowerCase();

    // 1. Konsole / Terminal
    if (k.includes('konsole') || k.includes('xterm')) {
      return (
        <div className="h-full bg-[#090714]/95 p-3 font-mono-tabular text-[12px] text-[#EAF3FF] flex flex-col">
          <div className="flex-1 overflow-y-auto space-y-1 pr-1">
            {konsoleHistory.map((line, i) => (
              <div
                key={i}
                className={
                  line.startsWith('jos_prrls')
                    ? 'text-[#00E5FF] font-medium'
                    : line.includes('|') || line.includes('__')
                    ? 'text-[#B84DFF] whitespace-pre'
                    : 'text-[#C6D2FF] whitespace-pre-wrap'
                }
              >
                {line}
              </div>
            ))}
          </div>
          <form onSubmit={handleKonsoleSubmit} className="mt-2 flex items-center gap-2 border-t border-[#5B4BFF]/30 pt-2">
            <span className="text-[#39FF9C] font-bold">❯</span>
            <input
              type="text"
              value={konsoleInput}
              onChange={(e) => setKonsoleInput(e.target.value)}
              onKeyDown={(e) => {
                if (e.key === 'ArrowUp' && konsoleCmdStack.length > 0) {
                  e.preventDefault();
                  const nextIdx = Math.min(konsoleCmdStack.length - 1, konsoleCmdIdx + 1);
                  setKonsoleCmdIdx(nextIdx);
                  setKonsoleInput(konsoleCmdStack[nextIdx]);
                } else if (e.key === 'ArrowDown') {
                  e.preventDefault();
                  if (konsoleCmdIdx <= 0) {
                    setKonsoleCmdIdx(-1);
                    setKonsoleInput('');
                  } else {
                    const nextIdx = konsoleCmdIdx - 1;
                    setKonsoleCmdIdx(nextIdx);
                    setKonsoleInput(konsoleCmdStack[nextIdx]);
                  }
                }
              }}
              placeholder="help, neofetch, ls, free, open spotify..."
              className="flex-1 bg-transparent outline-none text-white placeholder-[#7188A8]"
            />
          </form>
        </div>
      );
    }

    // 2. Kate / VS Code / KWrite
    if (k.includes('kate') || k.includes('kwrite') || k.includes('code')) {
      const currentCode = kateBuffers[kateTabIdx] ?? '';
      const lines = currentCode.split('\n');
      return (
        <div className="h-full bg-[#0D0A1E]/95 flex flex-col">
          <div className="px-2 pt-1.5 bg-[#161030] border-b border-[#5B4BFF]/30 flex items-center gap-1 overflow-x-auto">
            {KATE_FILES.map((file, idx) => (
              <button
                key={file.name}
                type="button"
                onClick={() => setKateTabIdx(idx)}
                className={`px-3 py-1.5 rounded-t-lg text-[11px] flex items-center gap-1.5 cursor-pointer whitespace-nowrap shrink-0 transition-colors ${
                  kateTabIdx === idx
                    ? 'bg-[#0D0A1E] text-[#00E5FF] border-t border-x border-[#00E5FF]/40 font-semibold'
                    : 'text-[#9BA8C7] hover:text-white'
                }`}
              >
                <FileCode2 className="w-3.5 h-3.5" />
                <span>{file.name}</span>
              </button>
            ))}
          </div>
          <div className="flex-1 min-h-0 flex overflow-hidden">
            <div className="w-10 py-3 bg-[#0A0718] border-r border-[#5B4BFF]/20 text-right pr-2 font-mono-tabular text-[11px] text-[#647194] select-none overflow-hidden">
              {lines.map((_, i) => (
                <div key={i} className="leading-[1.55]">
                  {i + 1}
                </div>
              ))}
            </div>
            <textarea
              value={currentCode}
              onChange={(e) => {
                const val = e.target.value;
                setKateBuffers((prev) => prev.map((b, i) => (i === kateTabIdx ? val : b)));
              }}
              spellCheck={false}
              className="flex-1 w-full bg-transparent p-3 font-mono-tabular text-[12px] leading-[1.55] text-[#EAF3FF] outline-none resize-none"
            />
          </div>
        </div>
      );
    }

    // 3. KCalc
    if (k.includes('kcalc') || k.includes('calculator')) {
      const buttons = ['7', '8', '9', '/', '4', '5', '6', '*', '1', '2', '3', '-', '0', '.', '=', '+'];
      const pressBtn = (b: string) => {
        if (b === '=') {
          try {
            const sanitized = calcExpr.replace(/[^0-9+\-*/.()]/g, '');
            // eslint-disable-next-line no-new-func
            const res = Function(`"use strict"; return (${sanitized || 0})`)();
            const resultStr = Number.isFinite(res) ? String(Math.round(res * 100000) / 100000) : 'Error';
            setCalcLog((prev) => [`${calcExpr} = ${resultStr}`, ...prev.slice(0, 3)]);
            setCalcExpr(resultStr);
          } catch {
            setCalcExpr('Error');
          }
        } else {
          setCalcExpr((prev) => (prev === '0' || prev === 'Error' ? b : prev + b));
        }
      };
      return (
        <div className="h-full bg-[#0E0922]/95 p-3 flex flex-col gap-2.5">
          {calcLog.length > 0 && (
            <div className="text-right font-mono-tabular text-[11px] text-[#8F88B8] truncate">
              {calcLog[0]}
            </div>
          )}
          <div className="h-12 rounded-xl bg-[#181036] border border-[#00E5FF]/40 px-3 flex items-center justify-between gap-2">
            <div className="flex items-center gap-2">
              <button
                type="button"
                onClick={() => setCalcExpr('0')}
                className="text-[11px] font-semibold text-[#E94FC9] hover:underline cursor-pointer"
              >
                AC
              </button>
              <button
                type="button"
                onClick={() => setCalcExpr((p) => (p.length > 1 ? p.slice(0, -1) : '0'))}
                className="text-[11px] font-semibold text-[#8EA4D2] hover:text-white cursor-pointer"
              >
                ⌫
              </button>
            </div>
            <span className="font-mono-tabular text-xl text-white font-bold truncate">{calcExpr}</span>
          </div>
          <div className="grid grid-cols-4 gap-1.5 flex-1">
            {buttons.map((b) => (
              <button
                key={b}
                type="button"
                onClick={() => pressBtn(b)}
                className={`rounded-lg font-mono-tabular font-semibold text-sm transition-colors cursor-pointer ${
                  b === '='
                    ? 'bg-[#00E5FF]/25 border border-[#00E5FF] text-[#00E5FF] hover:bg-[#00E5FF]/35'
                    : ['/', '*', '-', '+'].includes(b)
                    ? 'bg-[#B84DFF]/20 border border-[#B84DFF]/50 text-[#E0BEFF] hover:bg-[#B84DFF]/30'
                    : 'bg-[#22163F] hover:bg-[#33225E] border border-[#5B4BFF]/40 text-white'
                }`}
              >
                {b}
              </button>
            ))}
          </div>
        </div>
      );
    }

    // 4. Dolphin File Manager
    if (k.includes('dolphin')) {
      const pathText =
        dolphinFolder === 'root'
          ? '/home/jos_prrls'
          : dolphinFolder === 'shell'
          ? '/home/jos_prrls/MINATO-Shell'
          : '/home/jos_prrls/Imágenes';

      return (
        <div className="h-full bg-[#0E0922]/95 p-3.5 flex flex-col gap-3">
          <div className="flex items-center gap-2">
            {dolphinFolder !== 'root' && (
              <button
                type="button"
                onClick={() => setDolphinFolder('root')}
                className="px-2.5 py-1 rounded-lg bg-[#1C123B] border border-[#5B4BFF]/50 text-[11px] text-[#C6D2FF] hover:text-white cursor-pointer"
              >
                ← Atrás
              </button>
            )}
            <div className="flex-1 text-[11px] font-mono-tabular text-[#00E5FF] bg-[#191138] px-3 py-1.5 rounded-lg border border-[#00E5FF]/30 truncate">
              {pathText}
            </div>
          </div>

          {dolphinFolder === 'root' && (
            <div className="grid grid-cols-2 sm:grid-cols-3 gap-2.5">
              <button
                type="button"
                onClick={() => setDolphinFolder('shell')}
                className="p-3 rounded-xl bg-[#1C123B]/80 border border-[#5B4BFF]/35 hover:border-[#00E5FF] flex items-center gap-2.5 text-[12px] text-[#F4F2FF] cursor-pointer text-left"
              >
                <Folder className="w-5 h-5 text-[#00E5FF] shrink-0" />
                <span className="truncate">MINATO-Shell</span>
              </button>
              <button
                type="button"
                onClick={() => setDolphinFolder('imagenes')}
                className="p-3 rounded-xl bg-[#1C123B]/80 border border-[#5B4BFF]/35 hover:border-[#00E5FF] flex items-center gap-2.5 text-[12px] text-[#F4F2FF] cursor-pointer text-left"
              >
                <Folder className="w-5 h-5 text-[#B84DFF] shrink-0" />
                <span className="truncate">Imágenes</span>
              </button>
              <button
                type="button"
                onClick={() =>
                  onLaunchApp({ name: 'Spotify', icon: 'spotify-client', command: ['spotify'], appKey: 'spotify' })
                }
                className="p-3 rounded-xl bg-[#1C123B]/80 border border-[#5B4BFF]/35 hover:border-[#00E5FF] flex items-center gap-2.5 text-[12px] text-[#F4F2FF] cursor-pointer text-left"
              >
                <Folder className="w-5 h-5 text-[#E94FC9] shrink-0" />
                <span className="truncate">Música</span>
              </button>
            </div>
          )}

          {dolphinFolder === 'shell' && (
            <div className="grid grid-cols-2 gap-2">
              {KATE_FILES.map((file, idx) => (
                <button
                  key={file.name}
                  type="button"
                  onClick={() => {
                    setKateTabIdx(idx);
                    onLaunchApp({ name: 'Kate', icon: 'kate', command: ['kate'], appKey: 'kate' });
                  }}
                  className="p-2.5 rounded-xl bg-[#1C123B]/80 border border-[#5B4BFF]/35 hover:border-[#00E5FF] flex items-center gap-2 text-[12px] text-[#F4F2FF] cursor-pointer"
                >
                  <FileCode2 className="w-4 h-4 text-[#00E5FF] shrink-0" />
                  <span className="truncate">{file.name}</span>
                </button>
              ))}
            </div>
          )}

          {dolphinFolder === 'imagenes' && (
            <div className="grid grid-cols-3 gap-2 overflow-y-auto">
              {WALLPAPERS.map((wp, idx) => (
                <button
                  key={wp.id}
                  type="button"
                  onClick={() => {
                    setGwenviewIdx(idx);
                    onLaunchApp({ name: 'Gwenview', icon: 'gwenview', command: ['gwenview'], appKey: 'gwenview' });
                  }}
                  className="rounded-xl overflow-hidden border border-[#5B4BFF]/40 hover:border-[#00E5FF] bg-[#161030] text-left cursor-pointer"
                >
                  <img src={wp.src} alt={wp.name} className="w-full h-16 object-cover" />
                  <div className="px-2 py-1 text-[10px] text-[#EAF3FF] truncate">{wp.name}</div>
                </button>
              ))}
            </div>
          )}
        </div>
      );
    }

    // 5. System Monitor
    if (k.includes('systemmonitor') || k.includes('hwinfo') || k.includes('ksystemlog')) {
      const processes = [
        { name: 'quickshell (MINATO)', cpu: Math.max(2, Math.round(cpu * 0.28)), mem: '184 MB' },
        { name: 'kwin_wayland', cpu: Math.max(1, Math.round(cpu * 0.22)), mem: '240 MB' },
        { name: 'spotify-client', cpu: isPlaying ? 6 : 1, mem: '312 MB' },
        { name: 'pipewire-pulse', cpu: 2, mem: '42 MB' },
        { name: 'firefox-bin', cpu: Math.max(3, Math.round(cpu * 0.35)), mem: '690 MB' },
      ];
      return (
        <div className="h-full bg-[#0D0920]/95 p-3.5 flex flex-col gap-3 overflow-y-auto">
          <div className="grid grid-cols-3 gap-2.5">
            <div className="p-2.5 rounded-xl bg-[#161032] border border-[#00E5FF]/40">
              <div className="flex items-center justify-between text-[11px] text-[#9BA8C7]">
                <span>CPU</span>
                <Activity className="w-3.5 h-3.5 text-[#00E5FF]" />
              </div>
              <div className="font-mono-tabular text-xl font-bold text-white mt-1">{cpu}%</div>
            </div>
            <div className="p-2.5 rounded-xl bg-[#161032] border border-[#B84DFF]/40">
              <div className="text-[11px] text-[#9BA8C7]">Memoria RAM</div>
              <div className="font-mono-tabular text-xl font-bold text-white mt-1">{ram}%</div>
            </div>
            <div className="p-2.5 rounded-xl bg-[#161032] border border-[#E94FC9]/40">
              <div className="text-[11px] text-[#9BA8C7]">Red activa</div>
              <div className="font-mono-tabular text-sm font-bold text-[#00E5FF] mt-1.5">
                ↓ {Math.round(downKbps / 102.4) / 10} MB/s
              </div>
              <div className="font-mono-tabular text-[11px] text-[#C6D2FF]">
                ↑ {upKbps} KB/s
              </div>
            </div>
          </div>

          <div className="flex-1 rounded-xl bg-[#140E2D] border border-[#5B4BFF]/35 overflow-hidden flex flex-col">
            <div className="px-3 py-2 border-b border-[#5B4BFF]/30 text-[11px] font-semibold text-[#C6D2FF] flex justify-between">
              <span>Proceso</span>
              <span>CPU · Memoria</span>
            </div>
            <div className="divide-y divide-white/5 overflow-y-auto">
              {processes.map((p) => (
                <div key={p.name} className="px-3 py-2 flex items-center justify-between text-[12px]">
                  <span className="text-[#F4F2FF] font-medium truncate">{p.name}</span>
                  <span className="font-mono-tabular text-[#00E5FF] shrink-0">
                    {p.cpu}% · <span className="text-[#9BA8C7]">{p.mem}</span>
                  </span>
                </div>
              ))}
            </div>
          </div>
        </div>
      );
    }

    // 6. System Settings (Personalization & Wallpapers)
    if (k.includes('systemsettings') || k.includes('kvantum') || k.includes('kmenuedit')) {
      return (
        <div className="h-full bg-[#0D0920]/95 p-3.5 flex flex-col gap-3 overflow-y-auto">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-[13px] font-bold text-white">
              <Sliders className="w-4 h-4 text-[#00E5FF]" />
              <span>Personalización de MINATO</span>
            </div>
            <span className="text-[11px] text-[#9BA8C7]">Perfil · {energyProfile}</span>
          </div>

          <div>
            <div className="text-[11px] font-semibold text-[#C6D2FF] mb-1.5">Fondo de escritorio</div>
            <div className="grid grid-cols-3 gap-2">
              {WALLPAPERS.map((wp) => {
                const active = wp.id === wallpaper.id;
                return (
                  <button
                    key={wp.id}
                    type="button"
                    onClick={() => {
                      onSelectWallpaper(wp);
                      onNotify('Fondo actualizado', `Aplicado "${wp.name}"`, 'system');
                    }}
                    className={`relative rounded-xl overflow-hidden border text-left cursor-pointer transition-all ${
                      active
                        ? 'border-[#00E5FF] ring-2 ring-[#00E5FF]/40'
                        : 'border-[#5B4BFF]/40 hover:border-white/50'
                    }`}
                  >
                    <img src={wp.src} alt={wp.name} className="w-full h-14 object-cover" />
                    <div className="px-2 py-1 bg-[#120D28] text-[10px] text-white flex items-center justify-between">
                      <span className="truncate">{wp.name}</span>
                      {active && <Check className="w-3 h-3 text-[#00E5FF] shrink-0" />}
                    </div>
                  </button>
                );
              })}
            </div>
          </div>

          <div className="grid grid-cols-2 gap-2.5">
            <button
              type="button"
              onClick={onToggleTheme}
              className="p-2.5 rounded-xl bg-[#181136] border border-[#5B4BFF]/40 hover:border-[#00E5FF] text-left cursor-pointer"
            >
              <div className="text-[11px] text-[#9BA8C7]">Tema visual</div>
              <div className="text-[12px] font-bold text-white mt-0.5">
                {darkMode ? 'Neon Nocturno (Oscuro)' : 'Cristal Glacial (Claro)'}
              </div>
            </button>
            <button
              type="button"
              onClick={onToggleDockAutoHide}
              className="p-2.5 rounded-xl bg-[#181136] border border-[#5B4BFF]/40 hover:border-[#00E5FF] text-left cursor-pointer"
            >
              <div className="text-[11px] text-[#9BA8C7]">Comportamiento del Dock</div>
              <div className="text-[12px] font-bold text-white mt-0.5">
                {dockAutoHide ? 'Ocultar automáticamente' : 'Siempre visible'}
              </div>
            </button>
          </div>

          <div className="grid grid-cols-3 gap-2">
            {(['performance', 'balanced', 'power-saver'] as EnergyProfile[]).map((p) => (
              <button
                key={p}
                type="button"
                onClick={() => onSetEnergy(p)}
                className={`py-2 px-2 rounded-lg border text-[11px] font-semibold cursor-pointer ${
                  energyProfile === p
                    ? 'bg-[#B84DFF]/25 border-[#B84DFF] text-white'
                    : 'bg-[#181136] border-[#5B4BFF]/35 text-[#B8C4FF] hover:text-white'
                }`}
              >
                {p === 'performance' ? 'Rendimiento' : p === 'balanced' ? 'Equilibrado' : 'Ahorro'}
              </button>
            ))}
          </div>
        </div>
      );
    }

    // 7. Spotify Desktop Client
    if (k.includes('spotify') || k.includes('elisa')) {
      return (
        <div className="h-full bg-[#0C091B]/95 p-3.5 flex flex-col gap-3">
          <div className="flex items-center gap-3 p-3 rounded-xl bg-[#161032] border border-[#00E5FF]/40">
            <div
              style={{ background: currentTrack.coverGradient }}
              className="w-16 h-16 rounded-xl flex items-center justify-center shrink-0 border border-white/25"
            >
              <Sparkles className="w-6 h-6 text-white" />
            </div>
            <div className="flex-1 min-w-0">
              <div className="text-[14px] font-bold text-white truncate">{currentTrack.title}</div>
              <div className="text-[12px] text-[#B8C4FF] truncate">{currentTrack.artist} · {currentTrack.album}</div>
              <div className="text-[11px] font-mono-tabular text-[#00E5FF] mt-1">
                {fmtSec(position)} / {fmtSec(currentTrack.durationSec)}
              </div>
            </div>
            <div className="flex items-center gap-1.5">
              <button
                type="button"
                onClick={onPrevTrack}
                className="w-8 h-8 rounded-full bg-white/10 hover:bg-white/20 text-white flex items-center justify-center cursor-pointer"
              >
                <SkipBack className="w-4 h-4" />
              </button>
              <button
                type="button"
                onClick={onPlayPause}
                className="w-9 h-9 rounded-full bg-[#00E5FF] text-[#080514] flex items-center justify-center cursor-pointer"
              >
                {isPlaying ? <Pause className="w-4 h-4" /> : <Play className="w-4 h-4 ml-0.5" />}
              </button>
              <button
                type="button"
                onClick={onNextTrack}
                className="w-8 h-8 rounded-full bg-white/10 hover:bg-white/20 text-white flex items-center justify-center cursor-pointer"
              >
                <SkipForward className="w-4 h-4" />
              </button>
            </div>
          </div>

          <div className="flex-1 overflow-y-auto space-y-1">
            {tracks.map((tr) => (
              <button
                key={tr.id}
                type="button"
                onClick={() => onSelectTrack(tr.id)}
                className={`w-full px-3 py-2 rounded-lg flex items-center justify-between text-left cursor-pointer border ${
                  tr.id === currentTrack.id
                    ? 'bg-[#261B50] border-[#00E5FF]/70 text-white'
                    : 'bg-transparent border-transparent hover:bg-white/5 text-[#C6D2FF]'
                }`}
              >
                <div className="min-w-0">
                  <div className="text-[12px] font-semibold truncate">{tr.title}</div>
                  <div className="text-[10px] text-[#9BA8C7] truncate">{tr.artist}</div>
                </div>
                <span className="font-mono-tabular text-[11px] text-[#9BA8C7] shrink-0">
                  {fmtSec(tr.durationSec)}
                </span>
              </button>
            ))}
          </div>
        </div>
      );
    }

    // 8. Gwenview Image Gallery
    if (k.includes('gwenview') || k.includes('display-im7')) {
      const wp = WALLPAPERS[gwenviewIdx] ?? WALLPAPERS[0];
      return (
        <div className="h-full bg-[#0A0716]/95 p-3 flex flex-col gap-2.5">
          <div className="relative flex-1 rounded-xl overflow-hidden border border-[#5B4BFF]/40 bg-black">
            <img src={wp.src} alt={wp.name} className="w-full h-full object-cover" />
          </div>
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-2 min-w-0">
              <ImageIcon className="w-4 h-4 text-[#00E5FF] shrink-0" />
              <span className="text-[12px] font-semibold text-white truncate">{wp.name}</span>
            </div>
            <div className="flex items-center gap-2">
              <button
                type="button"
                onClick={() => setGwenviewIdx((i) => (i - 1 + WALLPAPERS.length) % WALLPAPERS.length)}
                className="px-2.5 py-1 rounded-lg bg-white/10 hover:bg-white/20 text-white text-[11px] cursor-pointer"
              >
                Anterior
              </button>
              <button
                type="button"
                onClick={() => setGwenviewIdx((i) => (i + 1) % WALLPAPERS.length)}
                className="px-2.5 py-1 rounded-lg bg-white/10 hover:bg-white/20 text-white text-[11px] cursor-pointer"
              >
                Siguiente
              </button>
              <button
                type="button"
                onClick={() => {
                  onSelectWallpaper(wp);
                  onNotify('Fondo aplicado', `"${wp.name}" fijado como escritorio`, 'system');
                }}
                className="px-2.5 py-1 rounded-lg bg-[#00E5FF]/20 border border-[#00E5FF] text-[#00E5FF] text-[11px] font-semibold cursor-pointer"
              >
                Usar como fondo
              </button>
            </div>
          </div>
        </div>
      );
    }

    // 9. KMines Game
    if (k.includes('kmines')) {
      return (
        <div className="h-full bg-[#0E0922]/95 p-3 flex flex-col items-center justify-between gap-2">
          <div className="w-full flex items-center justify-between text-[12px]">
            <span className="font-semibold text-white flex items-center gap-1.5">
              <Bomb className="w-4 h-4 text-[#E94FC9]" />
              {mineStatus === 'playing'
                ? 'Clic izq: abrir · Clic der: bandera'
                : mineStatus === 'won'
                ? '¡Victoria limpia!'
                : 'Mina activada'}
            </span>
            <button
              type="button"
              onClick={() => {
                setMineBoard(createMineBoard());
                setMineStatus('playing');
              }}
              className="px-2.5 py-1 rounded-lg bg-[#22163F] border border-[#00E5FF]/50 text-[#00E5FF] text-[11px] flex items-center gap-1 cursor-pointer"
            >
              <RotateCcw className="w-3 h-3" />
              <span>Nuevo</span>
            </button>
          </div>
          <div className="grid grid-cols-8 gap-1">
            {mineBoard.map((row, r) =>
              row.map((cell, c) => (
                <button
                  key={`${r}-${c}`}
                  type="button"
                  onClick={() => revealMineCell(r, c)}
                  onContextMenu={(e) => toggleMineFlag(e, r, c)}
                  className={`w-7 h-7 rounded-md font-mono-tabular text-[11px] font-bold flex items-center justify-center cursor-pointer border ${
                    cell.revealed
                      ? cell.mine
                        ? 'bg-[#FF315A]/30 border-[#FF315A] text-[#FF6B8A]'
                        : 'bg-[#171133] border-white/10 text-[#00E5FF]'
                      : 'bg-[#281C52] hover:bg-[#35266C] border-[#5B4BFF]/50 text-[#E94FC9]'
                  }`}
                >
                  {cell.revealed
                    ? cell.mine
                      ? '✕'
                      : cell.adj > 0
                      ? cell.adj
                      : ''
                    : cell.flagged
                    ? '⚑'
                    : ''}
                </button>
              ))
            )}
          </div>
        </div>
      );
    }

    // 10. Spectacle Screenshot
    if (k.includes('spectacle')) {
      return (
        <div className="h-full bg-[#0E0922]/95 p-4 flex flex-col justify-between gap-3">
          <div className="relative flex-1 rounded-xl overflow-hidden border border-[#00E5FF]/40">
            <img src={wallpaper.src} alt="Vista previa" className="w-full h-full object-cover" />
            {flashVisible && <div className="absolute inset-0 bg-white/80 transition-opacity" />}
            <div className="absolute bottom-2 left-2 px-2.5 py-1 rounded-lg bg-black/70 text-[11px] text-white">
              {lastSnapTime ? `Captura guardada · ${lastSnapTime}` : `Escritorio ${currentDesktop} listo`}
            </div>
          </div>
          <button
            type="button"
            onClick={() => {
              setFlashVisible(true);
              const t = new Date().toLocaleTimeString('es-ES');
              setLastSnapTime(t);
              setTimeout(() => setFlashVisible(false), 180);
              onNotify('Captura realizada', `Escritorio ${currentDesktop} guardado (${t})`, 'system');
            }}
            className="h-9 rounded-xl bg-gradient-to-r from-[#B84DFF] to-[#00E5FF] text-white text-[12px] font-bold flex items-center justify-center gap-2 cursor-pointer"
          >
            <Camera className="w-4 h-4" />
            <span>Tomar captura del escritorio</span>
          </button>
        </div>
      );
    }

    // Default clean KDE app window
    return (
      <div className="h-full bg-[#0E0922]/95 p-5 flex flex-col items-center justify-center text-center gap-3">
        <AppIcon icon={win.icon} size={46} />
        <div>
          <h3 className="text-[15px] font-bold text-white">{win.title}</h3>
          <p className="text-[12px] text-[#B8C4FF] mt-1">
            Ventana activa en Escritorio {win.desktop}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={() => onLaunchApp({ name: 'Konsole', icon: 'utilities-terminal', command: ['konsole'], appKey: 'konsole' })}
            className="px-3 py-1.5 rounded-lg bg-[#00E5FF]/15 hover:bg-[#00E5FF]/25 border border-[#00E5FF]/45 text-[11px] text-[#00E5FF] font-semibold cursor-pointer"
          >
            Abrir en Konsole
          </button>
          <button
            type="button"
            onClick={() => onClose(win.id)}
            className="px-3 py-1.5 rounded-lg bg-white/10 hover:bg-white/15 text-[11px] text-white cursor-pointer"
          >
            Cerrar
          </button>
        </div>
      </div>
    );
  };

  return (
    <div ref={containerRef} className="pointer-events-none fixed inset-0 top-[64px] bottom-[98px] z-20">
      {visibleWindows.map((win) => {
        const isActive = activeWindowId === win.id;
        return (
          <div
            key={win.id}
            onMouseDown={() => onFocus(win.id)}
            style={
              win.maximized
                ? { left: 12, top: 8, right: 12, bottom: 8, zIndex: isActive ? 25 : 20 }
                : {
                    left: win.x,
                    top: win.y,
                    width: win.width,
                    height: win.height,
                    zIndex: isActive ? 25 : 20,
                  }
            }
            className={`pointer-events-auto absolute rounded-2xl overflow-hidden backdrop-blur-2xl flex flex-col transition-shadow ${
              isActive
                ? 'border border-[#00E5FF]/85 shadow-[0_22px_55px_rgba(0,0,0,0.8),0_0_24px_rgba(0,229,255,0.18)]'
                : 'border border-[#5B4BFF]/45 shadow-[0_14px_40px_rgba(0,0,0,0.55)] opacity-95'
            }`}
          >
            {/* Draggable Window Titlebar */}
            <div
              onPointerDown={(e) => startPointerOp(e, 'drag', win)}
              onDoubleClick={() => onToggleMaximize(win.id)}
              className="h-9 px-3 bg-[#120C28]/95 border-b border-[#5B4BFF]/40 flex items-center justify-between select-none cursor-grab active:cursor-grabbing shrink-0"
            >
              <div className="flex items-center gap-2 min-w-0">
                <AppIcon icon={win.icon} size={18} />
                <span className="text-[12px] font-semibold text-[#F4F2FF] truncate">{win.title}</span>
              </div>
              <div className="flex items-center gap-1" onPointerDown={(e) => e.stopPropagation()}>
                <button
                  type="button"
                  onClick={(e) => {
                    e.stopPropagation();
                    onMinimize(win.id);
                  }}
                  title="Minimizar"
                  className="w-6 h-6 rounded-md hover:bg-white/10 text-[#C6D2FF] flex items-center justify-center cursor-pointer"
                >
                  <Minus className="w-3.5 h-3.5" />
                </button>
                <button
                  type="button"
                  onClick={(e) => {
                    e.stopPropagation();
                    onToggleMaximize(win.id);
                  }}
                  title={win.maximized ? 'Restaurar' : 'Maximizar'}
                  className="w-6 h-6 rounded-md hover:bg-white/10 text-[#C6D2FF] flex items-center justify-center cursor-pointer"
                >
                  {win.maximized ? <Minimize2 className="w-3 h-3" /> : <Maximize2 className="w-3 h-3" />}
                </button>
                <button
                  type="button"
                  onClick={(e) => {
                    e.stopPropagation();
                    onClose(win.id);
                  }}
                  title="Cerrar"
                  className="w-6 h-6 rounded-md hover:bg-[#FF315A]/25 text-[#FF6B8A] flex items-center justify-center cursor-pointer"
                >
                  <X className="w-3.5 h-3.5" />
                </button>
              </div>
            </div>

            <div className="relative flex-1 min-h-0">
              {renderBody(win)}
              {!win.maximized && (
                <div
                  onPointerDown={(e) => startPointerOp(e, 'resize', win)}
                  title="Redimensionar"
                  className="absolute right-0 bottom-0 w-4 h-4 cursor-nwse-resize flex items-end justify-end p-1 text-[#7188A8] hover:text-[#00E5FF]"
                >
                  <span className="w-2 h-2 border-r-2 border-b-2 border-current rounded-br-xs" />
                </div>
              )}
            </div>
          </div>
        );
      })}
    </div>
  );
};
