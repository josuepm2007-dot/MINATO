import React, { useEffect, useMemo, useState } from 'react';
import {
  Bluetooth,
  CalendarDays,
  Camera,
  ChevronLeft,
  ChevronRight,
  Cloud,
  Cpu,
  ExternalLink,
  HardDrive,
  MemoryStick,
  Moon,
  MoonStar,
  Music,
  Pause,
  Plane,
  Play,
  SkipBack,
  SkipForward,
  Sun,
  Thermometer,
  Volume2,
  Wifi,
  Zap,
} from 'lucide-react';
import { MusicTrack } from '../../types/minato';

interface OverviewTabProps {
  cpu: number;
  ram: number;
  temp: number;
  battery: number;
  batteryAc: boolean;
  storageUsedGb: number;
  storageFreeGb: number;
  volume: number;
  brightness: number;
  onVolumeChange: (val: number) => void;
  onBrightnessChange: (val: number) => void;
  track: MusicTrack;
  isPlaying: boolean;
  currentTime: number;
  onPlayPause: () => void;
  onPrevTrack: () => void;
  onNextTrack: () => void;
  onSeek: (sec: number) => void;
  wifiOn: boolean;
  btOn: boolean;
  airplaneOn: boolean;
  dndOn: boolean;
  connectedSsid: string | null;
  connectedBtName: string | null;
  onToggleWifi: () => void;
  onToggleBt: () => void;
  onToggleAirplane: () => void;
  onToggleDnd: () => void;
  onOpenSystemMonitor: () => void;
  onOpenStorage: () => void;
  onTakeScreenshot: () => void;
}

const MONTH_NAMES = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];
const DAY_NAMES = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const FULL_DAYS = ['dom', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb'];
const SHORT_MONTHS = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

function fmtTime(s: number): string {
  const t = Math.max(0, Math.floor(s));
  return `${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}`;
}

export const OverviewTab: React.FC<OverviewTabProps> = ({
  cpu,
  ram,
  temp,
  battery,
  batteryAc,
  storageUsedGb,
  storageFreeGb,
  volume,
  brightness,
  onVolumeChange,
  onBrightnessChange,
  track,
  isPlaying,
  currentTime,
  onPlayPause,
  onPrevTrack,
  onNextTrack,
  onSeek,
  wifiOn,
  btOn,
  airplaneOn,
  dndOn,
  connectedSsid,
  connectedBtName,
  onToggleWifi,
  onToggleBt,
  onToggleAirplane,
  onToggleDnd,
  onOpenSystemMonitor,
  onOpenStorage,
  onTakeScreenshot,
}) => {
  const [now, setNow] = useState(() => new Date());
  const [viewYear, setViewYear] = useState(() => new Date().getFullYear());
  const [viewMonth, setViewMonth] = useState(() => new Date().getMonth());

  useEffect(() => {
    const id = setInterval(() => setNow(new Date()), 1000);
    return () => clearInterval(id);
  }, []);

  const h24 = now.getHours();
  const hh = String(h24 % 12 || 12).padStart(2, '0');
  const mi = String(now.getMinutes()).padStart(2, '0');
  const ap = h24 >= 12 ? 'PM' : 'AM';

  const dateLabel = `${FULL_DAYS[now.getDay()].charAt(0).toUpperCase() + FULL_DAYS[now.getDay()].slice(1)}, ${now.getDate()} de ${SHORT_MONTHS[now.getMonth()]} de ${now.getFullYear()}`;

  const cells = useMemo(() => {
    const offset = (new Date(viewYear, viewMonth, 1).getDay() + 6) % 7;
    const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
    const daysInPrev = new Date(viewYear, viewMonth, 0).getDate();
    const today = new Date();
    const isThisMonth = today.getFullYear() === viewYear && today.getMonth() === viewMonth;
    const out: { d: number; inMonth: boolean; today: boolean }[] = [];
    let nextDay = 1;
    for (let i = 0; i < 42; i++) {
      const d = i - offset + 1;
      if (d < 1) {
        out.push({ d: daysInPrev + d, inMonth: false, today: false });
      } else if (d > daysInMonth) {
        out.push({ d: nextDay++, inMonth: false, today: false });
      } else {
        out.push({ d, inMonth: true, today: isThisMonth && d === today.getDate() });
      }
    }
    return out;
  }, [viewYear, viewMonth]);

  const shiftMonth = (delta: number) => {
    const m = viewMonth + delta;
    if (m < 0) {
      setViewMonth(11);
      setViewYear((y) => y - 1);
    } else if (m > 11) {
      setViewMonth(0);
      setViewYear((y) => y + 1);
    } else {
      setViewMonth(m);
    }
  };

  const storageTotal = storageUsedGb + storageFreeGb;
  const storagePercent = storageTotal > 0 ? Math.round((storageUsedGb / storageTotal) * 100) : 0;

  const metrics = [
    { Icon: Cpu, label: 'CPU', val: `${cpu}%`, frac: cpu / 100, ring: '#00E5FF' },
    { Icon: MemoryStick, label: 'RAM', val: `${ram}%`, frac: ram / 100, ring: '#B84DFF' },
    { Icon: Thermometer, label: 'Temp.', val: `${temp}°`, frac: Math.min(1, temp / 100), ring: '#E94FC9' },
  ];

  const toggles = [
    {
      key: 'wifi',
      label: 'Wi-Fi',
      Icon: Wifi,
      tile: 'rgba(0, 229, 255, 0.2)',
      ink: '#00E5FF',
      active: wifiOn && !airplaneOn,
      sub: airplaneOn
        ? 'Modo avión'
        : wifiOn
        ? connectedSsid ?? 'Sin conexión'
        : 'Desactivado',
      onToggle: onToggleWifi,
    },
    {
      key: 'bt',
      label: 'Bluetooth',
      Icon: Bluetooth,
      tile: 'rgba(95, 184, 255, 0.2)',
      ink: '#5FB8FF',
      active: btOn,
      sub: btOn ? connectedBtName ?? 'Activado' : 'Desactivado',
      onToggle: onToggleBt,
    },
    {
      key: 'air',
      label: 'Modo avión',
      Icon: Plane,
      tile: 'rgba(184, 77, 255, 0.2)',
      ink: '#E0BEFF',
      active: airplaneOn,
      sub: airplaneOn ? 'Activado' : 'Desactivado',
      onToggle: onToggleAirplane,
    },
    {
      key: 'dnd',
      label: 'No molestar',
      Icon: Moon,
      tile: 'rgba(233, 79, 201, 0.2)',
      ink: '#F7A6FF',
      active: dndOn,
      sub: dndOn ? 'Silenciado' : 'Desactivado',
      onToggle: onToggleDnd,
    },
  ];

  return (
    <div className="relative w-full h-full rounded-[16px] overflow-y-auto md:overflow-hidden border border-[#00E5FF]/80 bg-[#0E0822]">
      <img
        src="/assets/fondo.jpg"
        alt=""
        className="absolute inset-0 w-full h-full object-cover"
      />
      <div
        className="absolute inset-0 opacity-50"
        style={{
          background:
            'linear-gradient(180deg, rgba(0,229,255,0.2) 0%, rgba(18,10,38,0.34) 50%, rgba(184,77,255,0.38) 100%)',
        }}
      />

      <div className="relative z-10 w-full h-full p-3 grid grid-cols-1 md:grid-cols-12 gap-3">
        {/* Column 1: Clock + Quick Sliders (Vol & Brightness) + Metrics + Battery */}
        <div className="md:col-span-4 flex flex-col gap-2 min-h-0">
          {/* Clock Card + Spectacle Quick Shot */}
          <div className="relative flex-1 min-h-[104px] rounded-[18px] bg-[#120A26]/65 backdrop-blur-md border border-[#00E5FF] flex flex-col items-center justify-center p-2.5">
            <div className="pointer-events-none absolute inset-0 rounded-[18px] border border-[#B84DFF]/35" />
            <button
              type="button"
              onClick={onTakeScreenshot}
              title="Captura de pantalla (Spectacle)"
              className="absolute top-2.5 right-2.5 w-7 h-7 rounded-lg bg-white/5 hover:bg-[#00E5FF]/20 border border-[#00E5FF]/40 text-[#00E5FF] flex items-center justify-center cursor-pointer transition-colors"
            >
              <Camera className="w-3.5 h-3.5" />
            </button>
            <div className="font-display font-mono-tabular flex items-baseline gap-1 font-bold leading-none">
              <span className="text-[38px] text-[#F6F4FF]">{hh}</span>
              <span className="text-[38px] text-[#00E5FF]">:{mi}</span>
              <span className="text-[12px] text-[#D6A8FF] ml-1">{ap}</span>
            </div>
            <div className="text-[11.5px] text-[#C6D2FF] mt-1">{dateLabel}</div>
            <div className="text-[9.5px] text-[#00E5FF] tracking-[3px] mt-0.5 font-semibold">
              MINATO NEON
            </div>
          </div>

          {/* Dual Quick Controls: Volume + Brightness */}
          <div className="rounded-[18px] bg-[#120A26]/65 backdrop-blur-md border border-[#B84DFF]/85 px-3 py-2 space-y-1.5 shrink-0">
            {/* Volume */}
            <div>
              <div className="flex items-center justify-between text-[11px] mb-0.5">
                <div className="flex items-center gap-1.5 font-bold text-[#F6F4FF]">
                  <Volume2 className="w-3.5 h-3.5 text-[#00E5FF]" />
                  <span>Volumen</span>
                </div>
                <span className="font-mono-tabular text-[#00E5FF] font-bold">{volume}%</span>
              </div>
              <div className="relative h-3.5 flex items-center">
                <div className="w-full h-1.5 rounded-full bg-[#2B244A] overflow-hidden">
                  <div
                    className="h-full rounded-full"
                    style={{
                      width: `${volume}%`,
                      background: 'linear-gradient(90deg, #00E5FF 0%, #B84DFF 55%, #E94FC9 100%)',
                    }}
                  />
                </div>
                <input
                  type="range"
                  min={0}
                  max={100}
                  value={volume}
                  onChange={(e) => onVolumeChange(Number(e.target.value))}
                  className="absolute inset-0 w-full opacity-0 cursor-pointer"
                />
                <div
                  style={{ left: `calc(${volume}% - 6px)` }}
                  className="pointer-events-none absolute w-3 h-3 rounded-full bg-white border-2 border-[#00E5FF]"
                />
              </div>
            </div>

            {/* Brightness */}
            <div>
              <div className="flex items-center justify-between text-[11px] mb-0.5">
                <div className="flex items-center gap-1.5 font-bold text-[#F6F4FF]">
                  <Sun className="w-3.5 h-3.5 text-[#FFD166]" />
                  <span>Brillo</span>
                </div>
                <span className="font-mono-tabular text-[#FFD166] font-bold">{brightness}%</span>
              </div>
              <div className="relative h-3.5 flex items-center">
                <div className="w-full h-1.5 rounded-full bg-[#2B244A] overflow-hidden">
                  <div
                    className="h-full rounded-full"
                    style={{
                      width: `${brightness}%`,
                      background: 'linear-gradient(90deg, #B84DFF 0%, #FFD166 100%)',
                    }}
                  />
                </div>
                <input
                  type="range"
                  min={1}
                  max={100}
                  value={brightness}
                  onChange={(e) => onBrightnessChange(Number(e.target.value))}
                  className="absolute inset-0 w-full opacity-0 cursor-pointer"
                />
                <div
                  style={{ left: `calc(${brightness}% - 6px)` }}
                  className="pointer-events-none absolute w-3 h-3 rounded-full bg-white border-2 border-[#FFD166]"
                />
              </div>
            </div>
          </div>

          {/* Clickable System Metrics Rings -> opens System Monitor */}
          <button
            type="button"
            onClick={onOpenSystemMonitor}
            title="Abrir Monitor del sistema"
            className="h-[88px] rounded-[18px] bg-[#120A26]/65 hover:bg-[#190F34]/80 backdrop-blur-md border border-[#00E5FF]/85 p-2 grid grid-cols-3 gap-1 cursor-pointer transition-colors text-left shrink-0"
          >
            {metrics.map((m) => {
              const r = 24;
              const c = 2 * Math.PI * r;
              const dashOffset = c * (1 - Math.max(0, Math.min(1, m.frac)));
              const Icon = m.Icon;
              return (
                <div key={m.label} className="flex flex-col items-center justify-center relative">
                  <div className="relative w-[52px] h-[52px] flex items-center justify-center">
                    <svg className="w-full h-full -rotate-90" viewBox="0 0 60 60">
                      <circle cx="30" cy="30" r={r} fill="none" stroke="#2E2A4D" strokeWidth="4.5" />
                      <circle
                        cx="30"
                        cy="30"
                        r={r}
                        fill="none"
                        stroke={m.ring}
                        strokeWidth="4.5"
                        strokeLinecap="round"
                        strokeDasharray={c}
                        strokeDashoffset={dashOffset}
                      />
                    </svg>
                    <div className="absolute inset-0 flex flex-col items-center justify-center leading-tight">
                      <Icon style={{ color: m.ring }} className="w-2.5 h-2.5 mb-0.5" />
                      <span className="font-mono-tabular text-[10.5px] font-bold text-[#F6F4FF]">
                        {m.val}
                      </span>
                    </div>
                  </div>
                  <span className="text-[9.5px] text-[#C6D2FF] -mt-0.5">{m.label}</span>
                </div>
              );
            })}
          </button>

          {/* Battery Card */}
          <div className="rounded-[18px] bg-[#120A26]/65 backdrop-blur-md border border-[#E94FC9]/80 px-3 py-2 shrink-0">
            <div className="flex items-center justify-between text-[11.5px] mb-1">
              <div className="flex items-center gap-1.5 font-bold text-[#F6F4FF]">
                <Zap className="w-3.5 h-3.5 text-[#E94FC9]" />
                <span>Batería</span>
              </div>
              <span className="font-mono-tabular text-[#00E5FF] font-bold text-[12.5px]">{battery}%</span>
            </div>
            <div className="flex items-center gap-2">
              <div className="flex-1 h-[6px] rounded-full bg-[#2B244A] overflow-hidden">
                <div
                  className="h-full rounded-full"
                  style={{
                    width: `${battery}%`,
                    background: 'linear-gradient(90deg, #E94FC9 0%, #00E5FF 100%)',
                  }}
                />
              </div>
              {batteryAc && <Zap className="w-3 h-3 text-[#00E5FF] shrink-0" />}
            </div>
            <div className="text-[10px] text-[#C6D2FF] mt-0.5">
              {batteryAc ? 'Conectada a corriente' : 'En uso'}
            </div>
          </div>
        </div>

        {/* Column 2: Weather + Storage + Calendar */}
        <div className="md:col-span-4 flex flex-col gap-2.5 min-h-0">
          {/* Weather Card */}
          <div
            className="h-[104px] rounded-[18px] border border-[#00E5FF]/85 px-3.5 flex items-center justify-between shrink-0"
            style={{
              background: 'linear-gradient(180deg, rgba(42,31,94,0.72) 0%, rgba(21,16,46,0.78) 100%)',
            }}
          >
            <div className="flex items-center gap-2.5">
              <MoonStar className="w-7 h-7 text-[#00E5FF] shrink-0" />
              <div>
                <div className="font-mono-tabular text-[22px] font-bold text-[#F6F4FF] leading-none">
                  24°C
                </div>
                <div className="text-[12px] text-[#00E5FF] mt-0.5">Despejado</div>
                <div className="text-[10px] text-[#B8C4FF]">Nobol, EC</div>
              </div>
            </div>
            <div className="h-14 w-[1px] bg-[#00E5FF]/30" />
            <div className="flex items-center gap-2.5 text-center">
              {[
                { d: 'Vie', Icon: Sun, t: '26°' },
                { d: 'Sáb', Icon: Sun, t: '27°' },
                { d: 'Dom', Icon: Cloud, t: '28°' },
              ].map((f) => {
                const WIcon = f.Icon;
                return (
                  <div key={f.d} className="flex flex-col items-center gap-0.5">
                    <span className="text-[10px] text-[#C6D2FF]">{f.d}</span>
                    <WIcon className="w-4 h-4 text-[#FFD166]" />
                    <span className="font-mono-tabular text-[10px] text-[#F6F4FF]">{f.t}</span>
                  </div>
                );
              })}
            </div>
          </div>

          {/* Clickable Storage Card -> opens Dolphin */}
          <button
            type="button"
            onClick={onOpenStorage}
            title="Abrir explorador Dolphin"
            className="rounded-[18px] bg-[#120A26]/65 hover:bg-[#190F34]/80 backdrop-blur-md border border-[#B84DFF]/85 px-3 py-2 shrink-0 text-left cursor-pointer transition-colors"
          >
            <div className="flex items-center justify-between text-[12px] mb-1">
              <div className="flex items-center gap-1.5 font-bold text-[#F6F4FF]">
                <HardDrive className="w-3.5 h-3.5 text-[#B84DFF]" />
                <span>Almacenamiento</span>
              </div>
              <div className="flex items-center gap-1.5">
                <span className="font-mono-tabular text-[#00E5FF] font-bold">{storagePercent}%</span>
                <ExternalLink className="w-3 h-3 text-[#C6D2FF]/70" />
              </div>
            </div>
            <div className="h-[7px] rounded-full bg-[#2B244A] overflow-hidden">
              <div
                className="h-full rounded-full"
                style={{
                  width: `${storagePercent}%`,
                  background: 'linear-gradient(90deg, #00E5FF 0%, #B84DFF 100%)',
                }}
              />
            </div>
            <div className="font-mono-tabular text-[10px] text-[#C6D2FF] mt-1">
              {storageUsedGb} GB usados · {storageFreeGb} GB libres
            </div>
          </button>

          {/* Calendar Card */}
          <div className="flex-1 rounded-[18px] bg-[#120A26]/65 backdrop-blur-md border border-[#B84DFF] px-3.5 py-2.5 flex flex-col min-h-[210px]">
            <div className="flex items-center justify-between mb-1.5">
              <button
                type="button"
                onClick={() => shiftMonth(-1)}
                className="w-6 h-6 rounded-lg hover:bg-[#00E5FF]/20 text-[#00E5FF] flex items-center justify-center cursor-pointer"
              >
                <ChevronLeft className="w-4 h-4" />
              </button>
              <div className="flex items-center gap-1.5 text-[13px] font-bold text-[#F6F4FF]">
                <CalendarDays className="w-3.5 h-3.5 text-[#00E5FF]" />
                <span>
                  {MONTH_NAMES[viewMonth]} {viewYear}
                </span>
              </div>
              <button
                type="button"
                onClick={() => shiftMonth(1)}
                className="w-6 h-6 rounded-lg hover:bg-[#00E5FF]/20 text-[#00E5FF] flex items-center justify-center cursor-pointer"
              >
                <ChevronRight className="w-4 h-4" />
              </button>
            </div>
            <div className="grid grid-cols-7 text-center text-[11px] font-bold text-[#00E5FF] mb-1">
              {DAY_NAMES.map((dn) => (
                <div key={dn}>{dn}</div>
              ))}
            </div>
            <div className="flex-1 grid grid-cols-7 grid-rows-6 gap-0.5 font-mono-tabular text-[12px]">
              {cells.map((cell, idx) => (
                <div key={idx} className="flex items-center justify-center">
                  <span
                    style={
                      cell.today
                        ? { background: 'linear-gradient(180deg, #B84DFF 0%, #00E5FF 100%)' }
                        : undefined
                    }
                    className={`w-6 h-6 rounded-full flex items-center justify-center ${
                      cell.today
                        ? 'text-white font-bold border border-white'
                        : cell.inMonth
                        ? 'text-[#F6F4FF]'
                        : 'text-[#7A73A6]/75'
                    }`}
                  >
                    {cell.d}
                  </span>
                </div>
              ))}
            </div>
          </div>
        </div>

        {/* Column 3: Mini Player + Smart Toggles */}
        <div className="md:col-span-4 flex flex-col gap-2.5 min-h-0">
          {/* Mini Music Player */}
          <div className="h-[158px] rounded-[18px] bg-[#120A26]/65 backdrop-blur-md border border-[#B84DFF]/85 p-3 flex flex-col justify-between shrink-0">
            <div className="flex items-center gap-2.5">
              <div
                style={{ background: track.coverGradient }}
                className="w-12 h-12 rounded-[10px] border border-[#00E5FF]/80 flex items-center justify-center shrink-0 shadow-md"
              >
                <Music className="w-5 h-5 text-white" />
              </div>
              <div className="min-w-0 flex-1">
                <div className="text-[13px] font-bold text-[#F6F4FF] truncate">{track.title}</div>
                <div className="text-[11px] text-[#C6D2FF] truncate">{track.artist || 'Sin artista'}</div>
              </div>
            </div>

            <div>
              <div
                onClick={(e) => {
                  const rect = e.currentTarget.getBoundingClientRect();
                  const pct = Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width));
                  onSeek(pct * track.durationSec);
                }}
                className="relative h-3 flex items-center cursor-pointer"
              >
                <div className="w-full h-1 rounded-full bg-[#2B244A] overflow-hidden">
                  <div
                    className="h-full rounded-full"
                    style={{
                      width: `${Math.min(100, (currentTime / track.durationSec) * 100)}%`,
                      background: 'linear-gradient(90deg, #00E5FF 0%, #B84DFF 100%)',
                    }}
                  />
                </div>
              </div>
              <div className="flex justify-between font-mono-tabular text-[10px] text-[#968EC4] mt-0.5">
                <span>{fmtTime(currentTime)}</span>
                <span>{fmtTime(track.durationSec)}</span>
              </div>
            </div>

            <div className="flex items-center justify-center gap-5">
              <button
                type="button"
                onClick={onPrevTrack}
                className="text-[#00E5FF] hover:text-white cursor-pointer"
              >
                <SkipBack className="w-4 h-4" />
              </button>
              <button
                type="button"
                onClick={onPlayPause}
                style={{ background: 'linear-gradient(180deg, #B84DFF 0%, #00E5FF 100%)' }}
                className="w-9 h-9 rounded-full flex items-center justify-center text-white shadow-md cursor-pointer hover:scale-105 transition-transform"
              >
                {isPlaying ? <Pause className="w-4 h-4" /> : <Play className="w-4 h-4 ml-0.5" />}
              </button>
              <button
                type="button"
                onClick={onNextTrack}
                className="text-[#00E5FF] hover:text-white cursor-pointer"
              >
                <SkipForward className="w-4 h-4" />
              </button>
            </div>
          </div>

          {/* Smart Toggles Card */}
          <div className="flex-1 rounded-[18px] bg-[#120A26]/65 backdrop-blur-md border border-[#00E5FF]/85 p-3 flex flex-col justify-between gap-2 min-h-[190px]">
            {toggles.map((t) => {
              const TIcon = t.Icon;
              return (
                <div key={t.key} className="flex items-center gap-2.5">
                  <div
                    style={{
                      backgroundColor: t.tile,
                      borderColor: t.active ? t.ink : '#4C3B7A',
                      color: t.ink,
                    }}
                    className="w-[34px] h-[34px] rounded-[9px] border flex items-center justify-center shrink-0"
                  >
                    <TIcon className="w-4 h-4" />
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="text-[13px] font-bold text-[#F6F4FF] truncate">{t.label}</div>
                    <div className={`text-[11px] truncate ${t.active ? 'text-[#00E5FF]' : 'text-[#968EC4]'}`}>
                      {t.sub}
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={t.onToggle}
                    className={`relative w-[40px] h-[22px] rounded-full border transition-colors cursor-pointer shrink-0 ${
                      t.active
                        ? 'bg-[#B84DFF] border-[#00E5FF]'
                        : 'bg-[#2B244A] border-[#554D7A]'
                    }`}
                  >
                    <span
                      className={`absolute top-[1.5px] w-[17px] h-[17px] rounded-full bg-white transition-all ${
                        t.active ? 'left-[19px]' : 'left-[2px]'
                      }`}
                    />
                  </button>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </div>
  );
};
