import React, { useRef, useState } from 'react';
import {
  BookOpen,
  Clock,
  Contrast,
  EyeOff,
  Film,
  GraduationCap,
  Link2,
  Monitor,
  Moon,
  RotateCcw,
  Sofa,
  Sparkles,
  Sun,
  Thermometer,
} from 'lucide-react';
import { DisplayPreset, DisplayTarget } from '../../types/minato';

interface BrightnessTabProps {
  brightness: number;
  extBrightness: number;
  displayTarget: DisplayTarget;
  restMode: boolean;
  nightOn: boolean;
  nightSchedule: boolean;
  kelvin: number;
  extraDim: number;
  contrastPct: number;
  displayPreset: DisplayPreset;
  onSetDisplayTarget: (t: DisplayTarget) => void;
  onSetBrightness: (val: number) => void;
  onToggleRestMode: () => void;
  onToggleNight: () => void;
  onToggleNightSchedule: () => void;
  onSetKelvin: (k: number) => void;
  onSetExtraDim: (d: number) => void;
  onSetContrast: (c: number) => void;
  onApplyPreset: (p: DisplayPreset) => void;
  onReset: () => void;
}

export const BrightnessTab: React.FC<BrightnessTabProps> = ({
  brightness,
  extBrightness,
  displayTarget,
  restMode,
  nightOn,
  nightSchedule,
  kelvin,
  extraDim,
  contrastPct,
  displayPreset,
  onSetDisplayTarget,
  onSetBrightness,
  onToggleRestMode,
  onToggleNight,
  onToggleNightSchedule,
  onSetKelvin,
  onSetExtraDim,
  onSetContrast,
  onApplyPreset,
  onReset,
}) => {
  const ringRef = useRef<HTMLDivElement>(null);
  const [dragging, setDragging] = useState(false);

  const shownBrightness = displayTarget === 'hdmi' ? extBrightness : brightness;

  const updateFromPointer = (clientX: number, clientY: number) => {
    if (!ringRef.current) return;
    const rect = ringRef.current.getBoundingClientRect();
    const dx = clientX - (rect.left + rect.width / 2);
    const dy = clientY - (rect.top + rect.height / 2);
    let angle = Math.atan2(dy, dx) + Math.PI / 2;
    if (angle < 0) angle += 2 * Math.PI;
    const pct = Math.max(1, Math.min(100, Math.round((angle / (2 * Math.PI)) * 100)));
    onSetBrightness(pct);
  };

  const size = 152;
  const cx = size / 2;
  const cy = size / 2;
  const r = size / 2 - 14;
  const circ = 2 * Math.PI * r;
  const frac = shownBrightness / 100;
  const endAngle = -Math.PI / 2 + 2 * Math.PI * frac;
  const knobX = cx + r * Math.cos(endAngle);
  const knobY = cy + r * Math.sin(endAngle);

  const kelvinPct = Math.max(0, Math.min(100, ((kelvin - 2700) / 3800) * 100));
  const blueFilterPct = nightOn ? Math.max(0, Math.round(((6500 - kelvin) / 3800) * 78)) : 0;
  const estWatts = (1.1 + (shownBrightness / 100) * 4.2).toFixed(1);

  const monitors: { id: DisplayTarget; label: string; Icon: React.ComponentType<{ className?: string }> }[] = [
    { id: 'edp', label: 'Integrada eDP-1', Icon: Monitor },
    { id: 'hdmi', label: 'Externa HDMI-1', Icon: Monitor },
    { id: 'sync', label: 'Sincronizar', Icon: Link2 },
  ];

  const presets: {
    id: Exclude<DisplayPreset, 'custom'>;
    label: string;
    Icon: React.ComponentType<{ className?: string }>;
  }[] = [
    { id: 'study', label: 'Estudio', Icon: GraduationCap },
    { id: 'reading', label: 'Lectura', Icon: BookOpen },
    { id: 'cinema', label: 'Cine', Icon: Film },
    { id: 'night', label: 'Noche', Icon: Sparkles },
  ];

  return (
    <div className="relative w-full h-full rounded-[16px] overflow-y-auto md:overflow-hidden border border-[#6E4BFF] bg-[#0B0617] p-3 flex flex-col gap-2.5">
      <img
        src="/assets/brillo.png"
        alt=""
        className="absolute inset-0 w-full h-full object-cover"
      />
      <div
        className="absolute inset-0"
        style={{
          background: 'linear-gradient(180deg, rgba(17,10,33,0.28) 0%, rgba(11,6,23,0.48) 100%)',
        }}
      />

      {/* Top Bar: Monitor Selector & Quick Presets */}
      <div className="relative z-10 flex flex-wrap items-center justify-between gap-2 shrink-0">
        <div className="flex items-center gap-1 p-1 rounded-[12px] bg-[#120A26]/75 backdrop-blur-md border border-[#5B4BFF]/60">
          {monitors.map(({ id, label, Icon }) => {
            const active = displayTarget === id;
            return (
              <button
                key={id}
                type="button"
                onClick={() => onSetDisplayTarget(id)}
                className={`px-2.5 py-1 rounded-[8px] text-[11px] font-semibold flex items-center gap-1.5 cursor-pointer transition-colors whitespace-nowrap shrink-0 ${
                  active
                    ? 'bg-[#00E5FF]/20 border border-[#00E5FF]/70 text-[#00E5FF]'
                    : 'border border-transparent text-[#C6D2FF] hover:text-white'
                }`}
              >
                <Icon className="w-3.5 h-3.5" />
                <span>{label}</span>
              </button>
            );
          })}
        </div>

        <div className="flex items-center gap-1 p-1 rounded-[12px] bg-[#120A26]/75 backdrop-blur-md border border-[#B84DFF]/60">
          {presets.map(({ id, label, Icon }) => {
            const active = displayPreset === id;
            return (
              <button
                key={id}
                type="button"
                onClick={() => onApplyPreset(id)}
                className={`px-2.5 py-1 rounded-[8px] text-[11px] font-semibold flex items-center gap-1.5 cursor-pointer transition-colors whitespace-nowrap shrink-0 ${
                  active
                    ? 'bg-[#B84DFF]/30 border border-[#E0BEFF] text-white'
                    : 'border border-transparent text-[#C6D2FF] hover:text-white'
                }`}
              >
                <Icon className="w-3.5 h-3.5 text-[#00E5FF]" />
                <span>{label}</span>
              </button>
            );
          })}
        </div>
      </div>

      {/* Main Content Grid */}
      <div className="relative z-10 flex-1 min-h-0 grid grid-cols-1 md:grid-cols-12 gap-2.5">
        {/* Left Column: Ring + Quick Steps + Extra Dim / Contrast */}
        <div className="md:col-span-6 flex flex-col gap-2.5 min-h-0">
          {/* Brightness Ring Card */}
          <div
            onWheel={(e) => {
              onSetBrightness(Math.max(1, Math.min(100, shownBrightness + (e.deltaY < 0 ? 5 : -5))));
            }}
            className={`flex-1 rounded-[18px] bg-[#120A26]/65 backdrop-blur-md border-[1.5px] p-3.5 flex flex-col justify-between relative overflow-hidden ${
              restMode ? 'border-[#B84DFF]' : 'border-[#00E5FF]'
            }`}
          >
            <div
              className="pointer-events-none absolute right-2 top-2 w-[190px] h-[190px] rounded-full opacity-25 blur-xl"
              style={{
                background: restMode
                  ? 'radial-gradient(circle, #B84DFF 0%, transparent 70%)'
                  : 'radial-gradient(circle, #00E5FF 0%, transparent 70%)',
              }}
            />

            <div className="flex items-center justify-between gap-3">
              <div className="space-y-1 z-10 min-w-0">
                <div className="flex items-center gap-2">
                  <Sun className="w-5 h-5 text-[#00E5FF]" />
                  <h3 className="font-display text-[17px] font-bold text-white leading-tight">
                    Brillo de pantalla
                  </h3>
                </div>
                <p className="text-[11.5px] text-[#D6CCFF]">
                  {displayTarget === 'hdmi'
                    ? 'Controlando Monitor HDMI-1'
                    : displayTarget === 'sync'
                    ? 'Sincronizando eDP-1 y HDMI-1'
                    : 'Panel integrado eDP-1'}
                </p>
                <div className="font-mono-tabular text-[11px] text-[#00E5FF] pt-1">
                  Consumo panel: ~{estWatts} W
                </div>
              </div>

              <div
                ref={ringRef}
                onPointerDown={(e) => {
                  setDragging(true);
                  e.currentTarget.setPointerCapture(e.pointerId);
                  updateFromPointer(e.clientX, e.clientY);
                }}
                onPointerMove={(e) => {
                  if (dragging) updateFromPointer(e.clientX, e.clientY);
                }}
                onPointerUp={() => setDragging(false)}
                className="relative w-[144px] h-[144px] cursor-pointer shrink-0 select-none z-10"
              >
                <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} className="w-full h-full">
                  <defs>
                    <linearGradient id="minatoBrightGrad" x1="0%" y1="0%" x2="100%" y2="100%">
                      <stop offset="0%" stopColor="#B84DFF" />
                      <stop offset="100%" stopColor="#00E5FF" />
                    </linearGradient>
                  </defs>
                  <circle
                    cx={cx}
                    cy={cy}
                    r={r}
                    fill="none"
                    stroke="rgba(46, 32, 74, 0.55)"
                    strokeWidth="12"
                    strokeLinecap="round"
                  />
                  <circle
                    cx={cx}
                    cy={cy}
                    r={r}
                    fill="none"
                    stroke="url(#minatoBrightGrad)"
                    strokeWidth="12"
                    strokeLinecap="round"
                    strokeDasharray={circ}
                    strokeDashoffset={circ * (1 - frac)}
                    transform={`rotate(-90 ${cx} ${cy})`}
                  />
                  <circle
                    cx={knobX}
                    cy={knobY}
                    r="8"
                    fill="#FFFFFF"
                    stroke="#00E5FF"
                    strokeWidth="2.5"
                  />
                </svg>
                <div className="pointer-events-none absolute inset-0 flex flex-col items-center justify-center">
                  <span className="font-mono-tabular text-[24px] font-bold text-white leading-none">
                    {shownBrightness}%
                  </span>
                </div>
              </div>
            </div>

            {/* Quick Step Controls */}
            <div className="grid grid-cols-5 gap-1.5 pt-2 z-10">
              <button
                type="button"
                onClick={() => onSetBrightness(shownBrightness - 10)}
                className="h-7 rounded-lg bg-[#20163E]/80 hover:bg-[#2F2159] border border-[#5B4BFF]/50 font-mono-tabular text-[11px] font-bold text-[#00E5FF] cursor-pointer"
              >
                -10%
              </button>
              {[25, 50, 75].map((pct) => (
                <button
                  key={pct}
                  type="button"
                  onClick={() => onSetBrightness(pct)}
                  className={`h-7 rounded-lg border font-mono-tabular text-[11px] font-semibold cursor-pointer transition-colors ${
                    shownBrightness === pct
                      ? 'bg-[#00E5FF]/25 border-[#00E5FF] text-white'
                      : 'bg-[#20163E]/60 hover:bg-[#2F2159] border-[#5B4BFF]/35 text-[#D6CCFF]'
                  }`}
                >
                  {pct}%
                </button>
              ))}
              <button
                type="button"
                onClick={() => onSetBrightness(shownBrightness + 10)}
                className="h-7 rounded-lg bg-[#20163E]/80 hover:bg-[#2F2159] border border-[#5B4BFF]/50 font-mono-tabular text-[11px] font-bold text-[#00E5FF] cursor-pointer"
              >
                +10%
              </button>
            </div>
          </div>

          {/* Extra Dim & Contrast Fine-Tuning Card */}
          <div className="rounded-[16px] bg-[#120A26]/65 backdrop-blur-md border border-[#6E4BFF] px-3.5 py-2.5 grid grid-cols-2 gap-3 shrink-0">
            <div>
              <div className="flex items-center justify-between text-[11px] mb-1">
                <span className="flex items-center gap-1 font-semibold text-white">
                  <EyeOff className="w-3.5 h-3.5 text-[#B84DFF]" />
                  Atenuación
                </span>
                <span className="font-mono-tabular text-[#00E5FF] font-bold">{extraDim}%</span>
              </div>
              <input
                type="range"
                min={0}
                max={50}
                value={extraDim}
                onChange={(e) => onSetExtraDim(Number(e.target.value))}
                className="w-full accent-[#B84DFF] cursor-pointer h-1.5"
              />
            </div>

            <div>
              <div className="flex items-center justify-between text-[11px] mb-1">
                <span className="flex items-center gap-1 font-semibold text-white">
                  <Contrast className="w-3.5 h-3.5 text-[#00E5FF]" />
                  Contraste
                </span>
                <span className="font-mono-tabular text-[#00E5FF] font-bold">{contrastPct}%</span>
              </div>
              <input
                type="range"
                min={85}
                max={115}
                value={contrastPct}
                onChange={(e) => onSetContrast(Number(e.target.value))}
                className="w-full accent-[#00E5FF] cursor-pointer h-1.5"
              />
            </div>
          </div>
        </div>

        {/* Right Column: Rest Mode + Night Light + Schedule + Color Spectrum */}
        <div className="md:col-span-6 flex flex-col gap-2.5 min-h-0">
          {/* Rest Mode */}
          <div
            className={`rounded-[16px] bg-[#120A26]/65 backdrop-blur-md px-3.5 py-2.5 flex items-center gap-3 border ${
              restMode ? 'border-[#B84DFF] border-[1.5px]' : 'border-[#6E4BFF]'
            }`}
          >
            <Sofa className="w-5 h-5 text-[#B84DFF] shrink-0" />
            <div className="flex-1 min-w-0">
              <div className="text-[14px] font-bold text-white">Modo descanso</div>
              <div className="text-[11px] text-[#D6CCFF] truncate">
                Baja a 20%, activa tono cálido y atenuación extra
              </div>
            </div>
            <button
              type="button"
              onClick={onToggleRestMode}
              className={`relative w-[46px] h-[24px] rounded-full border transition-colors cursor-pointer shrink-0 ${
                restMode ? 'bg-[#B84DFF] border-white' : 'bg-[#271F42]/60 border-[#B84DFF]'
              }`}
            >
              <span
                className={`absolute top-[2px] w-[18px] h-[18px] rounded-full bg-white transition-all ${
                  restMode ? 'left-[24px]' : 'left-[2px]'
                }`}
              />
            </button>
          </div>

          {/* Night Light + Auto Schedule */}
          <div
            className={`rounded-[16px] bg-[#120A26]/65 backdrop-blur-md px-3.5 py-2.5 flex flex-col gap-2 border ${
              nightOn ? 'border-[#00E5FF] border-[1.5px]' : 'border-[#6E4BFF]'
            }`}
          >
            <div className="flex items-center gap-3">
              <Moon className="w-5 h-5 text-[#00E5FF] shrink-0" />
              <div className="flex-1 min-w-0">
                <div className="text-[14px] font-bold text-white">Luz nocturna</div>
                <div className="text-[11px] text-[#D6CCFF] truncate">
                  {nightOn ? `Filtro de luz azul al ${blueFilterPct}%` : 'Reduce la fatiga visual de noche'}
                </div>
              </div>
              <button
                type="button"
                onClick={onToggleNight}
                className={`relative w-[46px] h-[24px] rounded-full border transition-colors cursor-pointer shrink-0 ${
                  nightOn ? 'bg-[#00E5FF] border-white' : 'bg-[#271F42]/60 border-[#B84DFF]'
                }`}
              >
                <span
                  className={`absolute top-[2px] w-[18px] h-[18px] rounded-full bg-white transition-all ${
                    nightOn ? 'left-[24px]' : 'left-[2px]'
                  }`}
                />
              </button>
            </div>

            <div className="pt-1.5 border-t border-white/10 flex items-center justify-between text-[11px]">
              <span className="flex items-center gap-1.5 text-[#C6D2FF]">
                <Clock className="w-3.5 h-3.5 text-[#00E5FF]" />
                <span>Horario automático (19:00 – 06:30)</span>
              </span>
              <button
                type="button"
                onClick={onToggleNightSchedule}
                className={`px-2.5 py-0.5 rounded-md font-semibold border cursor-pointer transition-colors ${
                  nightSchedule
                    ? 'bg-[#00E5FF]/20 border-[#00E5FF] text-[#00E5FF]'
                    : 'bg-white/5 border-white/15 text-[#9BA8C7] hover:text-white'
                }`}
              >
                {nightSchedule ? 'Programado' : 'Manual'}
              </button>
            </div>
          </div>

          {/* Color Temperature Spectrum */}
          <div className="flex-1 rounded-[16px] bg-[#120A26]/65 backdrop-blur-md border border-[#6E4BFF] px-3.5 py-2.5 flex flex-col justify-between min-h-[96px]">
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2 text-[14px] font-bold text-white">
                <Thermometer className="w-4 h-4 text-[#00E5FF]" />
                <span>Temperatura de color</span>
              </div>
              <span className="font-mono-tabular text-[13px] font-bold text-[#00E5FF]">
                {kelvin}K
              </span>
            </div>

            <div className="relative h-6 flex items-center my-1">
              <div
                className="w-full h-2.5 rounded-full border border-white/20"
                style={{
                  background:
                    'linear-gradient(90deg, #FF9436 0%, #FFD59E 42%, #F6F4FF 72%, #8CE8FF 100%)',
                }}
              />
              <input
                type="range"
                min={2700}
                max={6500}
                step={50}
                value={kelvin}
                onChange={(e) => onSetKelvin(Number(e.target.value))}
                className="absolute inset-0 w-full opacity-0 cursor-pointer"
              />
              <div
                style={{ left: `calc(${kelvinPct}% - 9px)` }}
                className="pointer-events-none absolute w-[18px] h-[18px] rounded-full bg-white border-2 border-[#080514] shadow-[0_0_8px_rgba(0,229,255,0.8)]"
              />
            </div>

            <div className="flex justify-between font-mono-tabular text-[10px] text-[#B8C4FF]">
              <span>2700K Cálida</span>
              <span>4500K Neutra</span>
              <span>6500K Fría</span>
            </div>
          </div>
        </div>
      </div>

      {/* Bottom Summary & Reset */}
      <div className="relative z-10 h-[56px] rounded-[16px] bg-[#120A26]/65 backdrop-blur-md border-[1.5px] border-[#00E5FF] px-4 flex items-center justify-between gap-3 overflow-hidden shrink-0">
        <div className="flex items-center gap-3 min-w-0">
          <Monitor className="w-5 h-5 text-[#00E5FF] shrink-0" />
          <div className="min-w-0">
            <div className="text-[13px] font-bold text-white truncate">
              eDP-1 ({brightness}%) · HDMI-1 ({extBrightness}%)
            </div>
            <div className="font-mono-tabular text-[11px] text-[#D6CCFF] truncate">
              1920×1080 · 144Hz · {nightOn ? `${kelvin}K activo` : 'Tono estándar'}
            </div>
          </div>
        </div>

        <button
          type="button"
          onClick={onReset}
          className="h-8 px-3.5 rounded-[10px] bg-[#251A40]/75 hover:bg-[#3D2B63] border border-[#00E5FF] text-white text-[12px] font-bold flex items-center gap-1.5 cursor-pointer transition-colors shrink-0 whitespace-nowrap"
        >
          <RotateCcw className="w-3.5 h-3.5 text-[#00E5FF]" />
          <span>Restablecer</span>
        </button>
      </div>
    </div>
  );
};
